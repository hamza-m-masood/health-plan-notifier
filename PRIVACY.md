# Privacy Policy — Health Plan Exporter

**Last updated: 27 December 2026**

Health Plan Exporter is a read-only Apple Health exporter for iPhone. It turns the Apple Health data you authorise into Markdown files in a folder you choose. It is not a medical device and does not provide medical advice.

## What the app reads

With your permission, the app reads the HealthKit data types listed in `MetricCatalog.swift` in the app source. These cover activity and fitness, heart and circulation, sleep, body measurements, nutrition, respiratory, mobility, hearing, cycling and workout metrics, mindfulness, symptoms, reproductive health, and workout summaries. HealthKit shows a permission sheet for these types; you choose what to allow.

The app does not request ECG waveforms, clinical records, medications, State of Mind, GPX workout routes, or raw sample-level HealthKit records.

## What the app does with it

The app converts the data into daily Markdown notes, named `YYYY-MM-DD.md`, and writes them to the local folder you select in the Files picker. It is read-only with respect to HealthKit.

The app is designed to keep data on your iPhone:

- No account or sign-in
- No server, cloud service, API, or relay
- No analytics, advertising, tracking, or third-party SDKs
- No network code
- No iCloud Drive folder support; choose a folder on this iPhone

## What is stored on your device

- **Markdown notes** in the folder you choose, containing the health data you exported. You control that folder and its files.
- **A security-scoped bookmark** for that folder, plus the folder name, a flag recording that Health access was requested, and an auto-export preference. These are stored in the app's `UserDefaults` on this iPhone.

The app does not keep a separate copy of your health data and has no developer-side database. If you delete the app, the bookmark and preferences are removed. Markdown notes remain in your folder until you delete them.

## Sharing and disclosure

The app does not transmit, sell, rent, or share your health data. Because the app has no network code, it cannot send your data to the developer or anyone else. If you choose a folder that another app synchronises (for example, a Git client or a third-party sync tool), that app's privacy policy applies to its own processing.

## Your choices and deletion

- **Revoke Health access:** Settings → Health → Data Access & Devices → Health Plan Exporter → turn off access.
- **Change the folder:** choose a different folder in the app.
- **Delete exported notes:** delete the `YYYY-MM-DD.md` files in Files or your vault.
- **Delete local app state:** delete the app from your iPhone.
- **Developer-side deletion:** there is nothing for the developer to delete because the app does not send data to the developer.

## Children

The app is not directed at children under 13 and does not knowingly collect information from children.

## Changes

If this policy changes, the updated version will be posted at this URL with a new "Last updated" date. Material changes will be reflected in the app or its App Store listing.

## Contact

Questions or issues: open an issue at
https://github.com/hamza-m-masood/health-plan-notifier/issues
