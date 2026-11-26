/**
 * Extension point for native modules that ship a JS API of their own: Tealium's
 * optional packages, such as `@tealium/prism-react-native-contextapi`, and
 * modules an app defines itself. Most apps never import it.
 *
 * {@link createModuleProxy} gives such a module's JS API the same
 * shutdown-aware dispatch the built-in modules use. On the native side, the
 * matching helpers are this package's public bridge helpers: `ErrorCode`,
 * `withInstance` and the `subscribe` promise adapters on both platforms, plus
 * `PromiseRejection` on iOS.
 *
 * @packageDocumentation
 */
export { createModuleProxy } from "./Tealium";
export type { ModuleProxy } from "./modules/ModuleProxy";
export { parseJsonValue } from "./serialization";
