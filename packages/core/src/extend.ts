/**
 * Extension point for native modules that ship a JS API of their own: Tealium's
 * optional packages, such as `@tealium/prism-react-native-contextapi`, and
 * modules an app defines itself. Most apps never import it.
 *
 * A package exposes its JS API as a {@link TealiumExtension}, which apps pass
 * to `Tealium.extend`. Inside the extension, {@link createModuleProxy} gives
 * the API the same shutdown-aware dispatch the built-in modules use. On the
 * native side, the matching helpers are this package's public bridge helpers:
 * `ErrorCode`, `withInstance` and the `subscribe`, `subscribeNullable` and
 * `subscribeVoid` promise adapters on both platforms, plus `ReactPromise` on
 * iOS, which wraps the `resolve` and `reject` blocks React Native passes to a
 * module method.
 *
 * @packageDocumentation
 * @module @tealium/prism-react-native/extend
 */
export { createModuleProxy } from "./Tealium";
export type { ModuleProxy } from "./modules/ModuleProxy";
export type { TealiumExtension } from "./modules/TealiumExtension";
export { parseJsonValue } from "./serialization";
