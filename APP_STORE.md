# App Store submission notes

Use this as the copy/paste checklist for App Store Connect. The app is **free**, with **no in-app purchases**.

## App Store Connect record

- **Platform:** iOS
- **Name:** Health Plan Exporter (check availability; fallback: Health Markdown Exporter)
- **Subtitle:** Apple Health to Markdown
- **Bundle ID:** `dev.hamzamasood.healthplanexporter`
- **SKU:** `health-plan-exporter`
- **Primary category:** Health & Fitness
- **Secondary category:** Utilities
- **Price:** Free
- **Age rating:** Complete the questionnaire; answer health/wellness topics honestly. Apple may assign 9+ if the Health or Wellness Topics category applies.
- **Support URL:** https://github.com/hamza-m-masood/health-plan-notifier/issues
- **Marketing URL:** https://github.com/hamza-m-masood/health-plan-notifier
- **Privacy Policy URL:** https://hamza-m-masood.github.io/health-plan-notifier/privacy.html

## Promotional text

Turn Apple Health into daily Markdown notes in a local Obsidian folder. All metrics, full history, no account, no subscription, no network.

## Description

Health Plan Exporter turns Apple Health into plain Markdown notes in a local folder you choose — for example, your Obsidian vault.

Read the Apple Health categories you approve and write one `YYYY-MM-DD.md` note per day, with daily summaries for 131 quantity fields and 57 category fields, plus workout summaries. Export yesterday in one tap or backfill every day with data since Apple Health's 2014 launch.

PRIVACY

- No account, no server, no analytics, no ads, no tracking
- No network code
- Read-only HealthKit access
- Local folder only; iCloud Drive folders are rejected
- Open source (MIT): https://github.com/hamza-m-masood/health-plan-notifier

NOTES

- Requires an iPhone on iOS 17 or later.
- Your iPhone must be unlocked when HealthKit data is read.
- Apple Health is the data source. If no metrics appear, check Settings → Health → Data Access & Devices → Health Plan Exporter.
- This app is not a medical device and does not provide medical advice.

## Keywords

`apple health, healthkit, obsidian, markdown, health export, sleep, hrv, steps, workout, journal`

## App Privacy answers

- **Data collection:** Data Not Collected
- **Tracking:** No
- **Third-party SDKs:** None
- **Health & Fitness data:** Read on-device to create local Markdown files; not transmitted off the device to the developer.
- **UserDefaults:** Stored on-device for folder bookmark/preferences. Covered by `PrivacyInfo.xcprivacy` (`NSPrivacyAccessedAPICategoryUserDefaults`, reason `CA92.1`).
- **Analytics/advertising:** None.

## App Review notes

Copy this into **App Review Information → Notes**:

> No account or demo login is required. The app reads HealthKit only with the user's permission and writes Markdown files to a folder the user selects.
>
> To test:
> 1. Tap **Choose health-data folder** and pick a local folder under **On My iPhone** (iCloud Drive folders are intentionally rejected).
> 2. Tap **Request Health access** and allow the Health categories.
> 3. Tap **Export Yesterday Now**; a `YYYY-MM-DD.md` file is written to the selected folder.
> 4. Tap **Export Full History** to backfill from 2014 to yesterday.
>
> The app requests the standard HealthKit quantity/category types in `MetricCatalog.swift` and workouts because its core feature is a user-initiated full export of Apple Health data. The user chooses which types to grant. All processing is on-device; there is no network code, no account, no analytics, no advertising, and no data is sent to the developer.
>
> Health data is read-only from the app's perspective. The app is not a medical device and does not provide medical advice.
>
> The privacy policy is also linked in the app. No review account is needed.

## Before submitting

- [ ] Enrol in the paid Apple Developer Program.
- [ ] Create the App Store Connect record with the bundle ID above.
- [ ] Build an Archive with the paid team and upload it to App Store Connect.
- [ ] Test the uploaded build with TestFlight.
- [ ] Add at least one iPhone with Dynamic Island screenshot. Current candidate: [`docs/screenshot.png`](screenshot.png). Add 3–5 screenshots showing setup, export, full history and a sample note if available.
- [ ] Fill in App Privacy as **Data Not Collected**.
- [ ] Paste the review notes above.
- [ ] Confirm the privacy policy URL is live.
- [ ] Submit for review.

## What changed for App Store compliance

- Added `ios/HealthPlanExporter/PrivacyInfo.xcprivacy` with the UserDefaults required-reason entry (`CA92.1`); no tracking, no collected data.
- Added an in-app **Privacy policy** link and the hosted policy at `docs/privacy.html`.
- Removed the unused `com.apple.developer.healthkit.background-delivery` entitlement.
- Updated the HealthKit usage string to describe full local export.
- Added `ITSAppUsesNonExemptEncryption = NO`.
- Updated `ExportFolderStore` to reject iCloud Drive folders; existing iCloud bookmarks are also rejected. Users must pick a local folder under **On My iPhone**.
