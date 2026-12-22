# @tealium/prism-react-native-firebase

Optional [Tealium Prism](https://github.com/Tealium/tealium-prism-react-native) Firebase dispatcher for React Native. Sends Tealium events to Firebase Analytics.

This package ships no JavaScript. Installing it links the native Prism Firebase dispatcher, which registers itself automatically — no app-side wiring is required. The dispatcher is configured entirely through your Tealium settings (remote or local JSON) via a `FirebaseDispatcher` module entry, mirroring the native SDKs.

> [!IMPORTANT]
> Enable `FirebaseDispatcher` in only one Tealium instance. Firebase Analytics has a single shared instance, so every Tealium instance that enables it writes to the same Firebase instance.

## Native dependencies

| Platform | Native dispatcher | Firebase SDK |
| --- | --- | --- |
| iOS | `TealiumPrismFirebase` ~> 0.2.0 (CocoaPods) | Firebase/Analytics 12.x |
| Android | `com.tealium.prism:firebase:0.3.0` | `firebase-analytics` 21.4.0 to 24.x, 23.2.0 by default |

The iOS dispatcher stays on 0.2.x because later versions require Firebase 13, which is available only through Swift Package Manager, and React Native installs native iOS dependencies with CocoaPods.

## Installation

```sh
yarn add @tealium/prism-react-native @tealium/prism-react-native-firebase
```

### iOS

1. With React Native's default static libraries, add `GoogleUtilities` with modular headers to your app's `Podfile`, inside the app target. It isn't needed with `use_frameworks! :linkage => :static`.

   ```ruby
   pod 'GoogleUtilities', :modular_headers => true
   ```

2. With Xcode 27, raise the deployment target of the pods' resource bundles at the end of the `post_install` block in your `Podfile`. Xcode 27 rejects targets below iOS 15, and React Native 0.85 doesn't raise them for resource bundles.

   ```ruby
   installer.target_installation_results.pod_target_installation_results.each_value do |result|
     result.resource_bundle_targets.each do |bundle|
       bundle.build_configurations.each do |c|
         current = c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'].to_f
         c.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = [current, min_ios_version_supported.to_f].max.to_s
       end
     end
   end
   ```

3. Run `pod install` in your app's `ios` directory. It pulls the `TealiumPrismFirebase` pod.
4. Add `GoogleService-Info.plist` from the Firebase console to your app target.

> [!WARNING]
> On iOS, enabling `FirebaseDispatcher` without `GoogleService-Info.plist` crashes the app: Firebase raises an exception when the dispatcher configures it.

### Android

Autolinking adds the `com.tealium.prism:firebase` dependency, whose factory self-registers via manifest merge.

1. In `android/build.gradle`, set Kotlin 2.2 or later and add the Google Services Gradle plugin:

   ```groovy
   buildscript {
       ext {
           kotlinVersion = "2.2.21"
       }
       dependencies {
           classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
           classpath("com.google.gms:google-services:4.4.4")
       }
   }
   ```

   Keep the version on the `kotlin-gradle-plugin` line. Without it, React Native 0.85 uses Kotlin 2.1.20 whatever `kotlinVersion` says, and the build fails with `Module was compiled with an incompatible version of Kotlin`.

2. Apply the Google Services plugin in `android/app/build.gradle`:

   ```groovy
   apply plugin: "com.google.gms.google-services"
   ```

3. Add `google-services.json` from the Firebase console to `android/app/`. Without it, Firebase Analytics stays disabled (logs `Missing google_app_id`).

To choose the Firebase version yourself, for example to match other Firebase libraries in your app, add the Firebase BoM or `firebase-analytics` to your app's dependencies. The build fails with `firebase-analytics` 25.0.0 or later.

### Firebase credentials

`GoogleService-Info.plist` and `google-services.json` belong to your app and your Firebase project. This package doesn't ship or generate them. Never commit them to a public repository: add both file names to your `.gitignore`. If they were ever pushed, rotate the keys in the Firebase console, because the repository history still exposes them.

## Configuration

Enable the dispatcher with a `FirebaseDispatcher` module entry in your Tealium settings. Its `mappings` decide which Firebase command runs for which event and with which data. This example logs `test_event`, logs `purchase` with its value and currency, and sets the Firebase user ID to the Tealium visitor ID on `launch`:

```json
{
  "modules": {
    "FirebaseDispatcher": {
      "module_type": "FirebaseDispatcher",
      "configuration": {
        "session_timeout_seconds": 1800
      },
      "mappings": [
        {
          "destination": { "key": "command_name" },
          "parameters": {
            "reference": { "key": "tealium_event" },
            "filter": { "value": "test_event" },
            "map_to": { "value": "logevent" }
          }
        },
        {
          "destination": { "path": "event_name" },
          "parameters": {
            "reference": { "key": "tealium_event" },
            "filter": { "value": "test_event" },
            "map_to": { "value": "test_event" }
          }
        },
        {
          "destination": { "key": "command_name" },
          "parameters": {
            "reference": { "key": "tealium_event" },
            "filter": { "value": "purchase" },
            "map_to": { "value": "logevent" }
          }
        },
        {
          "destination": { "path": "event_name" },
          "parameters": {
            "reference": { "key": "tealium_event" },
            "filter": { "value": "purchase" },
            "map_to": { "value": "purchase" }
          }
        },
        {
          "destination": { "path": "parameters.value" },
          "parameters": { "reference": { "key": "total" } }
        },
        {
          "destination": { "path": "parameters.currency" },
          "parameters": { "reference": { "key": "currency" } }
        },
        {
          "destination": { "key": "command_name" },
          "parameters": {
            "reference": { "key": "tealium_event" },
            "filter": { "value": "launch" },
            "map_to": { "value": "setuserid" }
          }
        },
        {
          "destination": { "path": "user_id" },
          "parameters": { "reference": { "key": "tealium_visitor_id" } }
        }
      ]
    }
  }
}
```

With these mappings, `tealium.track("purchase", "event", { total: 19.99, currency: "USD" })` logs a Firebase `purchase` event with `value` 19.99 and `currency` `"USD"`. The `launch` event comes from the Lifecycle module (`@tealium/prism-react-native-lifecycle`).

The `configuration` object accepts the following options. An omitted option keeps the Firebase default.

| Option | Type | iOS | Android |
| --- | --- | --- | --- |
| `session_timeout_seconds` | Number (seconds) | ✅ | ✅ |
| `analytics_collection_enabled` | Boolean | ✅ | ✅ |
| `log_level` | `"min"`, `"error"`, `"warning"`, `"notice"`, `"info"`, `"debug"`, `"max"` | ✅ | ❌ Not supported. Use `adb shell setprop log.tag.FA VERBOSE` instead. |

## Commands

| Command | Firebase call | iOS | Android |
| --- | --- | --- | --- |
| `logevent` | Logs an event with parameters and items | ✅ | ✅ |
| `setuserid` | Sets or clears the user ID | ✅ | ✅ |
| `setuserproperty` | Sets one or more user properties | ✅ | ✅ |
| `resetdata` | Resets all Analytics data for this app instance | ✅ | ✅ |
| `setdefaultparameters` | Sets parameters added to every event | ✅ | ✅ |
| `setconsent` | Sets `ad_storage`, `analytics_storage`, `ad_user_data`, and `ad_personalization` consent | ✅ | ✅ |
| `setsessiontimeout` | Sets the session timeout | ✅ | ✅ |
| `setanalyticscollectionenabled` | Enables or disables Analytics collection | ✅ | ✅ |
| `initiateconversionmeasurement` | Starts on-device conversion measurement with an email address or phone number | ✅ | ❌ Not available. The dispatcher logs a "Command not found" warning and sends nothing to Firebase. |

For each command's payload keys, item formats, and error behavior, see the native dispatcher docs for [iOS](https://github.com/Tealium/tealium-prism-ios-firebase-dispatcher/tree/0.2.0#commands) and [Android](https://github.com/Tealium/tealium-prism-android-firebase-dispatcher/tree/0.3.0#commands).

## Data collection and consent

Firebase Analytics collects some events automatically (such as `first_open`, `session_start`, and `screen_view`), independently of Tealium Prism. Tealium consent and load rules decide which events the dispatcher forwards, but they don't stop this automatic collection:

- **Android** — Firebase starts collecting at app launch, before `Tealium.create` runs, and whether or not `FirebaseDispatcher` is enabled.
- **iOS** — Firebase starts collecting when the dispatcher configures it on its first Firebase call, and keeps collecting for the rest of the app session, even if the dispatcher is disabled later.

If Firebase must not collect anything before the user consents:

1. Disable collection by default.

   - **iOS** — in your app's `Info.plist`:

     ```xml
     <key>FIREBASE_ANALYTICS_COLLECTION_ENABLED</key>
     <false/>
     ```

   - **Android** — in `android/app/src/main/AndroidManifest.xml`, inside `<application>`:

     ```xml
     <meta-data
         android:name="firebase_analytics_collection_enabled"
         android:value="false" />
     ```

   To use Google consent mode instead, set its default values. See [consent mode for apps](https://developers.google.com/tag-platform/security/guides/app-consent).

2. When the user grants or withdraws consent, track an event that your mappings route to `setanalyticscollectionenabled` or `setconsent`.

Firebase keeps the values set by these commands across app launches, and they override the defaults above. Don't use the `analytics_collection_enabled` option for consent: the dispatcher applies it every time the module starts or its settings change, regardless of the user's choice. For more options, see Firebase's [Configure Analytics data collection](https://firebase.google.com/docs/analytics/configure-data-collection).
