<p align="center">
  <img src="HealthPlanExporter/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Health Plan Exporter app icon" width="140" />
</p>

# Health Plan Exporter (iOS)

A small SwiftUI app that reads Apple Health and writes daily Markdown notes into an Obsidian vault folder that is visible in the Files app. It covers the full set of standard HealthKit quantity and category metrics in the Health.md data dictionary, plus workout summaries.

Read-only. No account, no server, no analytics.

<p align="center">
  <img src="../docs/screenshot.png" alt="Health Plan Exporter setup screen" width="260" />
</p>

## What it writes

One file per day, named `YYYY-MM-DD.md`, in the folder you choose. The note uses the `healthmd.health_data` schema and includes:

- **131 quantity fields** — activity, heart, sleep-adjacent metrics, body measurements, nutrition, vitamins, minerals, respiratory, mobility, hearing, cycling, and more
- **57 category fields** — sleep stages, stand hours, mindfulness, symptoms, menstrual/reproductive categories
- **Workout summaries** — count, minutes, calories, distance, heart rate, power, cadence and running form metrics when HealthKit has them

The fields the training-plan notifier uses keep their original keys: `sleep_total_hours`, `resting_heart_rate`, `hrv_ms`, `blood_oxygen`, `steps`, `exercise_minutes`, `walking_running_km`, `vo2_max`.

The body of each note is grouped by category, so the file is readable in Obsidian without opening the frontmatter.

It is not a byte-for-byte clone of Health.md. It does not export ECG waveforms, clinical records, medications, State of Mind, GPX workout routes, or raw sample-level data. Those need separate HealthKit APIs/entitlements or Apple's [Export All Health Data](https://support.apple.com/en-us/108980) archive.

## Full history

Tap **Export Full History** to backfill from **1 September 2014** (Apple Health's launch) to yesterday. It asks for the full Health permission set first, then:

1. Queries every supported metric type over the entire date range
2. Writes one note per day that has data
3. Skips empty days
4. Overwrites existing daily notes for days with data

This can take several minutes and show progress in the app. Keep the app open until it finishes. A type you have not granted or that is unavailable is skipped rather than aborting the export.

Notes are grouped by the sleep date: sleep is assigned to the morning it ends, and overlapping sleep stages are merged before summing.

## Build it on your Mac

You need **Xcode** (not only Command Line Tools), an iPhone on iOS 17+, and a free or paid Apple ID.

1. Open `ios/HealthPlanExporter.xcodeproj` in Xcode. If you change `project.yml`, regenerate with `xcodegen generate` from `ios/`.
2. Select the **HealthPlanExporter** target → **Signing & Capabilities** → choose your Personal Team. If Xcode complains about the bundle ID, change `PRODUCT_BUNDLE_IDENTIFIER` to something unique, for example `dev.yourname.healthplanexporter`.
3. Connect your iPhone, trust the Mac on the phone, select the iPhone as the run destination, and press **Run**.
4. On the iPhone, if prompted, trust the developer certificate: **Settings → General → VPN & Device Management**.
5. Open the app:
   - **Choose health-data folder** → pick the vault's `health-data` folder in Files.
   - **Request Health access** → allow the Health categories (the sheet is large; use **Turn On All** if offered).
   - Tap **Export Yesterday Now** for one day, or **Export Full History** for the backfill.

The free Personal Team profile expires after 7 days. Re-run from Xcode to reinstall, or use a paid Apple Developer account ($99/year) for a one-year profile.

HealthKit reads and the Shortcut action work without the background-refresh entitlement; the app uses `BGAppRefreshTask` only as a best-effort fallback.

## Scheduling

iOS does not let an app run at an exact time in the background. The app uses two mechanisms:

1. **Best-effort background refresh** — it asks iOS to run around 07:00 and exports yesterday's data when it can. iOS decides the actual time, and the phone must be unlocked for HealthKit reads.
2. **Shortcut automation (reliable)** — the app exposes an **Export Health Data** App Intent. Create a Shortcuts automation at 07:00 → **Run Immediately** → add **Export Health Data** from this app.

The app also exports on open if **Export when I open the app** is on. Run the app once first to grant Health access and choose the folder; the App Intent cannot show the Health permission sheet on its own.

## Permissions

- HealthKit read access for all quantity and category types listed in `MetricCatalog.swift`, plus workouts.
- The folder bookmark is stored in `UserDefaults`; the folder is accessed through a security-scoped bookmark from the Files picker.

HealthKit does not reveal whether read access was denied. If a metric is missing, check **Settings → Health → Data Access & Devices → Health Plan Exporter**.

## Project layout

```
ios/
  project.yml                       # XcodeGen specification
  HealthPlanExporter.xcodeproj      # generated project, committed for convenience
  HealthPlanExporter/
    HealthPlanExporterApp.swift     # @main + AppDelegate
    AppDelegate.swift               # BGAppRefreshTask registration
    AppModel.swift                  # UI state, daily export and full-history backfill
    ContentView.swift               # one-screen SwiftUI UI
    FullHealthExporter.swift        # all-metric HealthKit queries + history loader
    MetricCatalog.swift             # 131 quantity + 57 category + 14 workout fields
    HealthUnits.swift               # HealthKit unit mapping
    ExportFolderStore.swift         # security-scoped folder bookmark
    ExportHealthIntent.swift        # Shortcuts / App Intents action
    PrivacyInfo.xcprivacy           # required-reason API privacy manifest
    HealthPlanExporter.entitlements # HealthKit
    Assets.xcassets                 # icon + accent colour
```

## Privacy

This repository contains no health data, no Apple ID, no team ID, and no tokens. The app has no networking, rejects iCloud Drive folders, and writes only to a local “On My iPhone” folder. See [`PRIVACY.md`](../PRIVACY.md) and the [hosted privacy policy](https://hamza-m-masood.github.io/health-plan-notifier/privacy.html). The `config.json` used by the Python notifier is local and gitignored.
