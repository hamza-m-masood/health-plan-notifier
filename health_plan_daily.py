#!/usr/bin/env python3
"""Build a daily training-plan and readiness JSON from health-data notes.

Reads daily Markdown files with YAML frontmatter (schema: healthmd.health_data)
from a GitHub repository, finds the most recent complete day, and returns the
day's planned session plus a simple readiness adjustment.

No third-party dependencies. Configuration lives in config.json next to this
file (or at $HEALTH_PLAN_CONFIG). Example:

    {
      "repo": "owner/private-health-repo",
      "data_paths": ["health-data", ""],
      "timezone": "UTC",
      "week0_start": "2027-01-04"
    }
"""

from __future__ import annotations

import base64
import json
import os
import re
import statistics
import urllib.error
import urllib.request
from datetime import date, datetime, timedelta
from pathlib import Path
from zoneinfo import ZoneInfo

API = "https://api.github.com"
DEFAULT_CONFIG = {
    "repo": "",
    "data_paths": ["health-data", ""],
    "timezone": "UTC",
    "week0_start": "2027-01-04",
}

# Conservative 12-week run/walk plan (main set after a 5-minute walk warm-up).
RUN_PLAN = {
    1: "6 × 45 sec jog / 90 sec walk",
    2: "7 × 60 sec jog / 90 sec walk",
    3: "6 × 90 sec jog / 2 min walk",
    4: "5 × 2 min jog / 2 min walk",
    5: "4 × 3 min jog / 2 min walk",
    6: "3 × 5 min jog / 2 min walk",
    7: "2 × 8 min jog / 3 min walk",
    8: "10 min jog / 3 min walk / 10 min jog",
    9: "20 min continuous jog",
    10: "25 min continuous jog",
    11: "28 min continuous jog",
    12: "30 min continuous jog",
}
BRIDGE_LONG = {
    13: "33 min easy jog",
    14: "36 min easy jog",
    15: "40 min easy jog",
    16: "5K (run/walk allowed) or 45 min — completion, not a race",
}


def load_config() -> tuple[dict, str | None]:
    default_path = Path(__file__).with_name("config.json")
    path = Path(os.environ.get("HEALTH_PLAN_CONFIG", default_path))
    config = dict(DEFAULT_CONFIG)
    error = None
    if not path.exists():
        error = f"Config file not found: {path.name}. Copy config.example.json to config.json."
    else:
        try:
            loaded = json.loads(path.read_text(encoding="utf-8"))
            if not isinstance(loaded, dict):
                raise ValueError("config must be a JSON object")
            config.update(loaded)
        except Exception as exc:  # don't leak secrets in the message
            error = f"Could not read {path.name}: {type(exc).__name__}"
    for env_key, key in (
        ("HEALTH_REPO", "repo"),
        ("HEALTH_PLAN_TIMEZONE", "timezone"),
        ("HEALTH_PLAN_WEEK0_START", "week0_start"),
    ):
        value = os.environ.get(env_key, "").strip()
        if value:
            config[key] = value
    if not str(config.get("repo", "")).strip():
        error = error or "Config is missing the GitHub repo (owner/name)."
    try:
        config["_week0_start"] = date.fromisoformat(str(config["week0_start"]))
    except ValueError:
        error = error or "Config week0_start must be YYYY-MM-DD."
        config["_week0_start"] = date(2027, 1, 4)
    try:
        config["_tz"] = ZoneInfo(str(config.get("timezone") or "UTC"))
    except Exception:
        error = error or "Config timezone must be an IANA zone, e.g. Europe/London."
        config["_tz"] = ZoneInfo("UTC")
    config["_error"] = error
    return config, error


CONFIG, CONFIG_ERROR = load_config()
REPO = str(CONFIG.get("repo", "")).strip()
TOKEN = (os.environ.get("GITHUB_PERSONAL_ACCESS_TOKEN") or os.environ.get("GITHUB_TOKEN") or "").strip()
DATA_PATHS = tuple(CONFIG.get("data_paths") or ["health-data", ""])
TZ = CONFIG["_tz"]
TODAY = (
    date.fromisoformat(os.environ["HEALTH_PLAN_TODAY"])
    if os.environ.get("HEALTH_PLAN_TODAY")
    else datetime.now(TZ).date()
)
WEEK0_START = CONFIG["_week0_start"]
W1_START = WEEK0_START + timedelta(days=7)
BRIDGE_START = W1_START + timedelta(weeks=12)
PLAN_END = BRIDGE_START + timedelta(weeks=4) - timedelta(days=1)
HEADERS = {
    "Accept": "application/vnd.github+json",
    "X-GitHub-Api-Version": "2022-11-28",
    "User-Agent": "health-plan-notifier/1.0",
}
if TOKEN:
    HEADERS["Authorization"] = f"Bearer {TOKEN}"


def gh_get(url: str):
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=20) as resp:
        return json.loads(resp.read().decode("utf-8"))


def list_contents(path: str) -> list[dict]:
    suffix = f"/{path}" if path else ""
    url = f"{API}/repos/{REPO}/contents{suffix}?ref=main"
    try:
        data = gh_get(url)
    except urllib.error.HTTPError as exc:
        if exc.code == 404:
            return []
        raise
    return data if isinstance(data, list) else []


def fetch_text(path: str) -> str:
    data = gh_get(f"{API}/repos/{REPO}/contents/{path}?ref=main")
    return base64.b64decode(data["content"]).decode("utf-8", "replace")


def parse_frontmatter(text: str) -> dict[str, str]:
    if not text.startswith("---"):
        return {}
    parts = text.split("---", 2)
    if len(parts) < 3:
        return {}
    out: dict[str, str] = {}
    for line in parts[1].splitlines():
        if line.startswith(" ") or ": " not in line:
            continue
        key, value = line.split(": ", 1)
        out[key.strip()] = value.strip()
    return out


def as_float(record: dict[str, str], key: str) -> float | None:
    value = record.get(key)
    if value in (None, "", "-"):
        return None
    try:
        return float(value)
    except (TypeError, ValueError):
        return None


def mean(values: list[float]) -> float | None:
    return round(statistics.mean(values), 1) if values else None


def load_health() -> tuple[dict[str, dict[str, str]], str | None, str | None]:
    """Return records keyed by ISO date, latest complete date, and any error."""
    if CONFIG_ERROR:
        return {}, None, CONFIG_ERROR
    if not TOKEN:
        return {}, None, "GITHUB_TOKEN / GITHUB_PERSONAL_ACCESS_TOKEN is not set"
    candidates: dict[str, str] = {}
    try:
        for folder in DATA_PATHS:
            for entry in list_contents(str(folder)):
                name = entry.get("name", "")
                if re.fullmatch(r"\d{4}-\d{2}-\d{2}\.md", name) and name[:-3] <= TODAY.isoformat():
                    candidates[name[:-3]] = entry.get("path", name)
        records: dict[str, dict[str, str]] = {}
        for iso_date in sorted(candidates)[-8:]:
            text = fetch_text(candidates[iso_date])
            if "schema: healthmd.health_data" not in text:
                continue
            fm = parse_frontmatter(text)
            if fm:
                records[iso_date] = fm
        complete_dates = [d for d in records if d < TODAY.isoformat()]
        latest = max(complete_dates) if complete_dates else (max(records) if records else None)
        return records, latest, None
    except Exception as exc:  # network/API failure should still yield a usable JSON object
        return {}, None, f"{type(exc).__name__}: {exc}"


def plan_for(day: date) -> dict[str, object]:
    weekday = day.weekday()  # Mon=0
    if day < WEEK0_START:
        return {"week": "Pre-plan", "type": "walk", "session": "20–30 min easy walk"}
    if day < W1_START:
        if weekday in (0, 2, 5):
            session = "20–30 min easy walk"
            if weekday == 0:
                session += " — book GP review this week"
            return {"week": "Week 0", "type": "walk", "session": session}
        if weekday in (1, 3):
            return {"week": "Week 0", "type": "optional", "session": "Optional 10–15 min easy walk or mobility"}
        return {"week": "Week 0", "type": "rest", "session": "Rest or optional easy walk"}
    if day < BRIDGE_START:
        week = ((day - W1_START).days // 7) + 1
        if 1 <= week <= 12:
            if weekday in (0, 2, 5):
                return {
                    "week": f"Week {week}",
                    "type": "run",
                    "session": f"{RUN_PLAN[week]} — 5-min walk warm-up and cool-down",
                }
            if weekday in (1, 3):
                strength = " + optional 10-min strength" if week >= 3 else ""
                return {"week": f"Week {week}", "type": "optional", "session": f"Optional 20–30 min walk{strength}"}
            return {"week": f"Week {week}", "type": "rest", "session": "Rest day — optional easy walk"}
    if day <= PLAN_END:
        week = 13 + ((day - BRIDGE_START).days // 7)
        if day.weekday() in (0, 2):
            return {"week": f"Bridge week {week}", "type": "run", "session": "20–25 min easy jog"}
        if day.weekday() == 5:
            return {"week": f"Bridge week {week}", "type": "run", "session": BRIDGE_LONG[week]}
        if day.weekday() in (1, 3):
            return {
                "week": f"Bridge week {week}",
                "type": "optional",
                "session": "Optional 20–30 min walk + optional 10-min strength",
            }
        return {"week": f"Bridge week {week}", "type": "rest", "session": "Rest day — optional easy walk"}
    if weekday in (0, 2):
        return {"week": "Maintenance", "type": "run", "session": "20–30 min easy run"}
    if weekday == 5:
        return {"week": "Maintenance", "type": "run", "session": "30 min easy run or 5K"}
    if weekday in (1, 3):
        return {"week": "Maintenance", "type": "optional", "session": "Optional 20–30 min walk + optional strength"}
    return {"week": "Maintenance", "type": "rest", "session": "Rest day — optional easy walk"}


def adjustment_for(plan_type: str, readiness: str) -> str:
    if plan_type == "rest":
        return "Recovery day — keep it easy."
    if readiness == "downgrade":
        if plan_type == "run":
            return "Adjusted: 20–30 min easy walk or rest instead of the run."
        return "Keep it to a short easy walk or rest."
    if readiness == "caution":
        return "Keep it very easy; make it a walk if you feel groggy."
    if readiness == "ok":
        return "Readiness OK — keep it conversational."
    return "No fresh health data — follow the plan only if you feel well."


def main() -> None:
    records, latest_date, error = load_health()
    plan = plan_for(TODAY)
    payload: dict[str, object] = {
        "today": TODAY.isoformat(),
        "weekday": TODAY.strftime("%a"),
        "plan": plan,
        "health": None,
        "baseline": None,
        "readiness": "unknown",
        "flags": [],
        "data_note": None,
        "error": error,
        "adjustment": adjustment_for(str(plan.get("type")), "unknown"),
    }
    if error:
        payload["data_note"] = f"Health data unavailable: {error}"
        print(json.dumps(payload, ensure_ascii=False, indent=2))
        return
    if not latest_date or latest_date not in records:
        payload["flags"] = ["no_health_data"]
        payload["data_note"] = "No health-data notes found."
        print(json.dumps(payload, ensure_ascii=False, indent=2))
        return

    rec = records[latest_date]
    health = {
        "date": latest_date,
        "age_days": (TODAY - date.fromisoformat(latest_date)).days,
        "sleep_h": as_float(rec, "sleep_total_hours"),
        "steps": as_float(rec, "steps"),
        "exercise_min": as_float(rec, "exercise_minutes"),
        "resting_hr": as_float(rec, "resting_heart_rate"),
        "hrv_ms": as_float(rec, "hrv_ms"),
        "spo2": as_float(rec, "blood_oxygen"),
        "resp_rate": as_float(rec, "respiratory_rate"),
        "walking_running_km": as_float(rec, "walking_running_km"),
        "vo2_max": as_float(rec, "vo2_max"),
    }
    health["sleep_text"] = None
    if health["sleep_h"] is not None:
        total_min = int(round(health["sleep_h"] * 60))
        health["sleep_text"] = f"{total_min // 60}h {total_min % 60:02d}m"
    window = sorted(records)[-7:]
    baseline = {
        "sleep_h": mean([v for d in window if (v := as_float(records[d], "sleep_total_hours")) is not None]),
        "resting_hr": mean([v for d in window if (v := as_float(records[d], "resting_heart_rate")) is not None]),
        "hrv_ms": mean([v for d in window if (v := as_float(records[d], "hrv_ms")) is not None]),
        "spo2": mean([v for d in window if (v := as_float(records[d], "blood_oxygen")) is not None]),
    }
    flags: list[str] = []
    readiness = "ok"
    sleep = health["sleep_h"]
    rhr = health["resting_hr"]
    hrv = health["hrv_ms"]
    spo2 = health["spo2"]
    if sleep is not None:
        if sleep < 5.0:
            flags.append("sleep_low")
            readiness = "downgrade"
        elif sleep < 6.0:
            flags.append("sleep_short")
            readiness = "caution" if readiness == "ok" else readiness
    if rhr is not None and (rhr >= 100 or (baseline["resting_hr"] is not None and rhr > baseline["resting_hr"] + 10)):
        flags.append("resting_hr_high")
        readiness = "downgrade"
    if spo2 is not None and spo2 < 92:
        flags.append("spo2_low")
        readiness = "downgrade"
    if hrv is not None and baseline["hrv_ms"] is not None and hrv < 0.75 * baseline["hrv_ms"]:
        flags.append("hrv_low")
        readiness = "caution" if readiness == "ok" else readiness
    if health["age_days"] > 2:
        flags.append("stale_data")
        readiness = "caution" if readiness == "ok" else readiness
        payload["data_note"] = f"Latest health note is {health['age_days']} days old."
    elif health["age_days"] == 1:
        payload["data_note"] = "Latest health note is from yesterday."
    elif health["age_days"] == 0:
        payload["data_note"] = "Latest health note is from today (may be partial)."
    payload["health"] = health
    payload["baseline"] = baseline
    payload["readiness"] = readiness
    payload["flags"] = flags
    payload["adjustment"] = adjustment_for(str(plan.get("type")), readiness)
    print(json.dumps(payload, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
