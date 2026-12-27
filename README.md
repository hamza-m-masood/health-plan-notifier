<p align="center">
  <img src="ios/HealthPlanExporter/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Health Plan Exporter app icon" width="140" />
</p>

# health-plan-notifier

Turn daily Apple Health notes into a short, adjusted morning training brief.

This is the small piece of code behind a scheduled notification: a pre-run script reads the latest daily health note from a private GitHub repo, works out today's session in a conservative Couch-to-5K plan, and emits structured JSON that an agent or a simple template can turn into a push notification, email, or note.

## iOS app

The `ios/` folder contains a native SwiftUI app, **Health Plan Exporter**. It reads Apple Health and writes daily Markdown notes in the same schema into an Obsidian folder visible in the Files app — all 131 quantity and 57 category metrics from the Health.md dictionary, plus workout summaries, with a **Full History** backfill from Apple Health's 2014 launch to yesterday. It can run from a Shortcuts automation through its **Export Health Data** App Intent. See [`ios/README.md`](ios/README.md) for build and setup instructions. A GitHub Actions workflow builds the app for the iOS Simulator on every push that touches `ios/`.

## What it reads

Daily Markdown notes named `YYYY-MM-DD.md` with YAML frontmatter such as:

```yaml
---
schema: healthmd.health_data
date: 2027-01-03
sleep_total_hours: 7.2
resting_heart_rate: 58
hrv_ms: 42
blood_oxygen: 98
steps: 8421
---
```

It checks both `health-data/` and the repository root, so it works whether an exporter writes into a folder or drops files at the top level. The Health.md export format is a convenient source; any exporter that produces the same frontmatter works.

Fields used: `sleep_total_hours`, `resting_heart_rate`, `hrv_ms`, `blood_oxygen`, `steps`, `exercise_minutes`, `walking_running_km`, `vo2_max`.

It reads through the GitHub Contents API, so the health repo stays private. A token with read access is required.

## The plan

The calendar is anchored by `week0_start` in `config.json`:

- **Week 0** — three 20–30 minute easy walks (Mon/Wed/Sat), plus a GP review reminder.
- **Weeks 1–12** — conservative run/walk progression: 6 × 45 sec jog in week 1, building to 30 minutes continuous in week 12.
- **Weeks 13–16** — four-week bridge: two 20–25 minute easy runs plus a longer Saturday run (33, 36, 40, 45 minutes or 5K).
- **After week 16** — maintenance: two or three easy 20–30 minute runs a week.

Run days are Mon/Wed/Sat; Tue/Thu are optional walks/strength; Fri/Sun are rest.

## Readiness adjustments

The script compares the latest note with the previous seven days:

| Signal | Result |
|---|---|
| Sleep under 6h | `caution` — keep it very easy; walk if groggy |
| Sleep under 5h | `downgrade` — walk or rest instead of the run |
| Resting HR ≥ 100 bpm, or > 7-day average + 10 bpm | `downgrade` |
| SpO2 < 92% | `downgrade` |
| HRV < 75% of the 7-day average | `caution` |
| Latest note more than 2 days old | `caution` with a stale-data note |
| No data / API error | `unknown`; the output says the data is unavailable |

These are conservative heuristics, not a medical device; the code makes no diagnosis. The prompt template adds a short safety line, and the user should keep their clinician's guidance ahead of the readiness score.

## Setup

Requires Python 3.10+; there are no third-party dependencies.

```bash
cp config.example.json config.json
# edit repo, timezone and week0_start

export GITHUB_TOKEN=github_pat_...
python3 health_plan_daily.py
```

Create a fine-grained token limited to **Contents: Read** on the one private health-data repo. Do not commit `config.json`, `.env`, or generated output.

## Output

```json
{
  "today": "2027-01-04",
  "weekday": "Mon",
  "plan": {
    "week": "Week 1",
    "type": "run",
    "session": "6 × 45 sec jog / 90 sec walk — 5-min walk warm-up and cool-down"
  },
  "health": {
    "date": "2027-01-03",
    "sleep_text": "7h 12m",
    "resting_hr": 58.0,
    "hrv_ms": 42.0
  },
  "readiness": "ok",
  "adjustment": "Readiness OK — keep it conversational."
}
```

## Scheduled notification

Run the script from a scheduler at the desired morning time, feed its stdout to an agent or template, and deliver the result. `prompts/daily-brief.md` contains a compact five-line prompt for that final formatting step.

If your scheduler cannot pass environment variables, point `HEALTH_PLAN_CONFIG` at a config file outside the repo. The scheduler only needs three things: Python, the script, and `GITHUB_TOKEN` in the environment.

## Privacy

- Health data stays in your private repo; this public repo contains no health data, names or tokens.
- `config.json`, `.env`, `__pycache__/` and generated output are gitignored.
- Use a fine-grained token scoped to a single repo.
- This is not medical advice; keep your clinician's guidance ahead of the readiness heuristics.
