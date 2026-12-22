# Changelog

## Unreleased

First release of the Tealium Prism Firebase dispatcher for React Native. The package wraps the native Prism Firebase dispatchers for iOS and Android and ships no JavaScript.

### Native dependencies

| Platform | Native dispatcher | Firebase SDK |
| --- | --- | --- |
| iOS | `TealiumPrismFirebase` ~> 0.2.0 | Firebase/Analytics 12.x |
| Android | `com.tealium.prism:firebase:0.3.0` | `firebase-analytics` 21.4.0 to 24.x, 23.2.0 by default |

### Added

- **Firebase dispatcher:** installing the package links the native Prism Firebase dispatcher, which registers itself with every Tealium instance. A `FirebaseDispatcher` entry in your Tealium settings enables it, and its mappings route events to Firebase commands: `logevent`, `setuserid`, `setuserproperty`, `resetdata`, `setdefaultparameters`, `setconsent`, `setsessiontimeout`, `setanalyticscollectionenabled`, and `initiateconversionmeasurement`.
- **Configuration:** the `session_timeout_seconds`, `analytics_collection_enabled`, and `log_level` options.
- **Platform differences:** `initiateconversionmeasurement` and the `log_level` option are iOS only.

### Requirements

- `@tealium/prism-react-native` 0.2.0 or later.
- React Native 0.85 or later.
- Kotlin 2.2 or later in the Android app. React Native 0.85 uses 2.1.20 by default. See the README for the Gradle change.
- `GoogleService-Info.plist` (iOS) and `google-services.json` with the Google Services Gradle plugin (Android), provided by the app. On iOS, enabling the dispatcher without `GoogleService-Info.plist` crashes the app.
- Enable the dispatcher in only one Tealium instance, because Firebase Analytics has a single shared instance.
