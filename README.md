<p align="center">
  <img src="ios/HealthPlanExporter/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Health Plan Exporter app icon" width="140" />
</p>

<h1 align="center">Health Plan Exporter</h1>

<p align="center"><strong>Apple Health → Obsidian, in plain Markdown. On-device.</strong></p>

<p align="center">
  <a href="https://github.com/hamza-m-masood/health-plan-notifier/actions/workflows/ios.yml"><img src="https://github.com/hamza-m-masood/health-plan-notifier/actions/workflows/ios.yml/badge.svg?branch=main" alt="iOS build status" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT license" /></a>
</p>

A native SwiftUI app that exports Apple Health into daily Markdown notes in an Obsidian folder you choose. It reads **131 quantity metrics and 57 category metrics** from the Health.md dictionary, plus workout summaries, and can backfill every day with data from Apple Health's 2014 launch to yesterday.

It started as the data source for a daily 5K training brief; the repo still contains that Python notifier. The **iOS exporter** is the main project.

<p align="center">
  <img src="docs/screenshot.png" alt="Health Plan Exporter setup screen" width="280" />
</p>

## Why it exists

Apple Health is a good store and a poor notebook. I wanted my own data in plain Markdown beside everything else — searchable, queryable, and not locked inside another app or a subscription.

The app is read-only. It has no account, no server, no analytics, and no network code. The note stays on the iPhone in a folder you pick from Files.

## What it exports

- **Quantity metrics** — activity, heart, sleep-adjacent metrics, body measurements, nutrition, vitamins, minerals, respiratory, mobility, hearing, cycling, and more
- **Category metrics** — sleep stages, stand hours, mindfulness, symptoms, and reproductive-health categories
- **Workouts** — count, minutes, calories, distance, heart rate, power, cadence and running-form metrics when HealthKit has them

Every note uses the `healthmd.health_data` schema and keeps the plan notifier's original keys: `sleep_total_hours`, `resting_heart_rate`, `hrv_ms`, `blood_oxygen`, `steps`, `exercise_minutes`, `walking_running_km`, `vo2_max`.

It does not export ECG waveforms, clinical records, medications, State of Mind, GPX routes, or raw sample-level data. Those need separate HealthKit APIs, entitlements, or Apple's full Health export.

## Full history

**Export Full History** backfills from **1 September 2014** to yesterday:

1. It asks for the full Health permission set.
2. Queries each metric type over the whole range.
3. Writes one `YYYY-MM-DD.md` per day that has data.
4. Skips empty days and overwrites existing notes for days with data.

It can take several minutes, shows progress in the app, and must stay in the foreground. A metric type you have not granted, or that is unavailable, is skipped rather than aborting the export.

## How it is put together

- **SwiftUI** app with a security-scoped folder bookmark for a Files-visible Obsidian vault
- **HealthKit** queries through `HKStatisticsCollectionQueryDescriptor` for daily sums/averages/min/max and raw sample queries for latest-value metrics
- **Sleep** stages merged across sources so overlapping iPhone/Watch samples are not counted twice
- **Workouts** queried through `HKWorkout.statistics(for:)`
- **App Intent** (`Export Health Data`) for a 07:00 Shortcuts automation; `BGAppRefreshTask` is best-effort fallback
- **Build** with XcodeGen (`ios/project.yml`); GitHub Actions builds the simulator target and captures the screenshot above

The full iOS build and setup notes are in [`ios/README.md`](ios/README.md).

## Quick start

```bash
git clone https://github.com/hamza-m-masood/health-plan-notifier.git
cd health-plan-notifier/ios
open HealthPlanExporter.xcodeproj
```

Select the **HealthPlanExporter** target, choose your Personal Team under **Signing & Capabilities**, connect your iPhone, and press **Run**. On the iPhone:

1. **Choose health-data folder** → pick `health-data` in your Obsidian vault
2. **Request Health access** → allow the categories
3. **Export Yesterday Now** for one day, or **Export Full History** for the backfill
4. Optional: Shortcuts automation at 07:00 → **Export Health Data**

Free Personal Team builds expire after 7 days. A paid Apple Developer account gives a one-year profile.

App Store submission copy, review notes and checklist: [`APP_STORE.md`](APP_STORE.md).

## Companion: daily plan notifier

`health_plan_daily.py` reads the latest daily note from a private GitHub repo, produces today's session in a conservative Couch-to-5K progression, and emits JSON for a morning brief. It has no third-party dependencies.

```bash
cp config.example.json config.json
# edit repo, timezone and week0_start
export GITHUB_TOKEN=github_pat_...
python3 health_plan_daily.py
```

`prompts/daily-brief.md` is the five-line formatting prompt used for the notification. The script reads `health-data/` and falls back to the repo root, so it works with the app's output.

On every run it first syncs a shallow git mirror of the vault repo to `origin/main` (default `~/.cache/health-plan-vault`; override with `vault_cache` or `HEALTH_PLAN_VAULT_DIR`) and reads the notes from that mirror, so any vault commit that has reached GitHub is picked up before the notification is built. The JSON `vault` block reports the vault's HEAD commit and whether it is `stale` (no commit for more than 2 days) — health notes only refresh when the iPhone/Mac Obsidian vault pushes new autocommits.

## Privacy

- No health data, Apple ID, team ID, or tokens are in this repository.
- `config.json`, `.env`, generated output and Xcode user data are gitignored.
- The app has no networking; the Python notifier reads one private repo with a fine-grained read-only token.
- The app only writes to a local “On My iPhone” folder; iCloud Drive folders are rejected.
- [Privacy policy](https://hamza-m-masood.github.io/health-plan-notifier/privacy.html) · [PRIVACY.md](PRIVACY.md)
- This is not medical advice.

## License

MIT — see [`LICENSE`](LICENSE).
