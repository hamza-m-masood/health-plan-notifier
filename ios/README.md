<p align="center">
  <img src="HealthPlanExporter/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="Health Plan Exporter app icon" width="140" />
</p>

# Health Plan Exporter (iOS)

A small SwiftUI app that reads Apple Health and writes a daily Markdown note into an Obsidian vault folder that is visible in the Files app. It is the native alternative to a Shortcut when you want more than the subset of health metrics Shortcuts can read.

It is not a byte-for-byte clone of Health.md. It writes the fields used by the training-plan notifier: sleep, resting heart rate, HRV, blood oxygen, respiratory rate, steps, active energy, exercise minutes, walking/running distance and VO₂ max.

Read-only. No account, no server, no analytics.

## What it writes

One file per day, named `YYYY-MM-DD.md`, in the folder you choose:

```markdown
---
schema: healthmd.health_data
schema_version: 8
date: 2026-12-26
type: health-data
sleep_total_hours: 5.35
sleep_deep_hours: 1.10
sleep_rem_hours: 1.42
sleep_core_hours: 2.65
sleep_awake_hours: 0.18
resting_heart_rate: 84
hrv_ms: 26.2
blood_oxygen: 95
respiratory_rate: 15.3
steps: 6327
active_calories: 410
exercise_minutes: 25
walking_running_km: 3.41
vo2_max: 29.1
---
```

Activity is the full local calendar day. Sleep is the night leading into that day (18:00 previous day to 12:00), with sleepless stages merged so overlapping sources are not counted twice.

The app has no network code. The note stays on the iPhone in the folder you choose.

## Build it on your Mac

You need **Xcode** (not only Command Line Tools), an iPhone on iOS 17+, and a free or paid Apple ID.

1. Open `ios/HealthPlanExporter.xcodeproj` in Xcode. If you change `project.yml`, regenerate with `xcodegen generate` from `ios/`.
2. Select the **HealthPlanExporter** target → **Signing & Capabilities** → choose your Personal Team. If Xcode complains about the bundle ID, change `PRODUCT_BUNDLE_IDENTIFIER` to something unique, for example `dev.yourname.healthplanexporter`.
3. Connect your iPhone, trust the Mac on the phone, select the iPhone as the run destination, and press **Run**.
4. On the iPhone, if prompted, trust the developer certificate: **Settings → General → VPN & Device Management**.
5. Open the app:
   - **Choose health-data folder** → pick the vault's `health-data` folder in Files. This is the folder the app will write into.
   - **Request Health access** → allow the Health categories.
   - Tap **Export Yesterday Now** and check that `health-data/YYYY-MM-DD.md` appears in Obsidian.

The free Personal Team profile expires after 7 days. Re-run from Xcode to reinstall, or use a paid Apple Developer account ($99/year) for a one-year profile.

If Xcode's free Personal Team rejects the `com.apple.developer.healthkit.background-delivery` entitlement, remove that one key from `HealthPlanExporter.entitlements` and rebuild. HealthKit reads and the Shortcut action still work; only the best-effort background refresh is lost.

## Scheduling

iOS does not let an app run at an exact time in the background. The app uses two mechanisms:

1. **Best-effort background refresh** — it asks iOS to run around 07:00 and exports yesterday's data when it can. iOS decides the actual time, and the phone must be unlocked for HealthKit reads.
2. **Shortcut automation (reliable)** — the app exposes an **Export Health Data** App Intent. Create a Shortcuts automation at 07:00 → **Run Immediately** → add **Export Health Data** from this app.

The app also exports on open if **Export when I open the app** is on. Run the app once first to grant Health access and choose the folder; the App Intent cannot show the Health permission sheet on its own.

## Permissions

- HealthKit read access for sleep, resting heart rate, HRV, blood oxygen, respiratory rate, steps, active energy, exercise minutes, walking/running distance and VO₂ max.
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
    AppModel.swift                  # UI state and export flow
    ContentView.swift               # one-screen SwiftUI UI
    HealthExporter.swift            # HealthKit queries + Markdown renderer
    ExportFolderStore.swift         # security-scoped folder bookmark
    ExportHealthIntent.swift        # Shortcuts / App Intents action
    HealthPlanExporter.entitlements # HealthKit
    Assets.xcassets                 # icon + accent colour
```

## Privacy

This repository contains no health data, no Apple ID, no team ID, and no tokens. The app has no networking. The `config.json` used by the Python notifier is local and gitignored.
