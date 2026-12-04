/**
 * Extension point for native modules that ship a JS API of their own: Tealium's
 * optional packages, such as `@tealium/prism-react-native-contextapi`, and
 * modules an app defines itself. Most apps never import it.
 *
 * A package exposes its JS API as a function that takes a `Tealium` instance,
 * such as `contextApi(tealium)`. Inside it, {@link createModuleProxy} gives the
 * API the same shutdown-aware dispatch the built-in modules use. On the
 * native side, the matching helpers are this package's public bridge helpers:
 * `ErrorCode`,
 * `withInstance` and the `subscribe` promise adapters on both platforms, plus
 * `PromiseRejection` on iOS.
 *
 * @packageDocumentation
 */
export { createModuleProxy } from "./Tealium";
export type { ModuleProxy } from "./modules/ModuleProxy";
export { parseJsonValue } from "./serialization";
