/**
 * Building blocks for packages that add a JS API to `Tealium` instances, such
 * as `@tealium/prism-react-native-contextapi`, and for modules an app defines
 * itself. Most apps never import it.
 *
 * Define a {@link TealiumExtension}, which apps pass to `Tealium.extend`, and
 * build its API on a {@link ModuleProxy} from the {@link TealiumExtensionHost}
 * that its `create` receives, so calls through a shut-down instance are
 * rejected. On the native side, the core package provides the matching
 * bridge helpers for Android and iOS: `ErrorCode`, `withInstance` (which
 * finds the native `Tealium` instance for the `instanceId` a method
 * receives), the `subscribe`, `subscribeNullable` and `subscribeVoid` promise
 * adapters, and, on iOS, `ReactPromise`, which wraps the `resolve` and
 * `reject` blocks React Native passes to a module method.
 *
 * @packageDocumentation
 * @module @tealium/prism-react-native/extend
 */
export type { ModuleProxy } from "./modules/ModuleProxy";
export type {
  TealiumExtension,
  TealiumExtensionHost,
} from "./modules/TealiumExtension";
export { parseJsonValue } from "./serialization";
