# @tealium/prism-react-native-contextapi

Optional [Tealium Prism](https://github.com/Tealium/tealium-prism-react-native) Context API module for React Native. Fetches the current visitor's AudienceStream data (audiences, badges, and attributes) from a Context API engine.

Installing this package links the native Prism Context API module, which registers itself automatically. Your Tealium settings (remote or local JSON) decide whether the module runs, mirroring the native SDKs.

## Installation

Install it together with the core package:

```sh
yarn add @tealium/prism-react-native @tealium/prism-react-native-contextapi
```

List `@tealium/prism-react-native` in your app's own `package.json` dependencies, even if your package manager installs it for you as a peer dependency. This package's native code builds against core's native code, and the React Native CLI only autolinks packages your app lists. Without it, the Android build fails because the `:tealium_prism-react-native` Gradle project can't be found, and `pod install` fails because it can't find the `TealiumPrismReactNative` pod.

- **iOS:** run `pod install` in your app's `ios` directory. This adds the `tealium-prism/ContextAPI` subspec.
- **Android:** no extra steps. Autolinking adds the `com.tealium.prism:prism-context-api` dependency, whose factory self-registers via manifest merge.

Rebuild the native app after installing. A Metro reload is not enough.

## Configuration

The module runs only when your Tealium settings configure it with a region. It also needs the VisitorId module.

```json
{
  "modules": {
    "ContextAPI": {
      "module_type": "ContextAPI",
      "configuration": {
        "context_api_region": "us-east-1"
      }
    }
  }
}
```

`context_api_referrer` is optional.
