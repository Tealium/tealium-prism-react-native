/**
 * Extension point for Tealium's optional React Native packages that ship a JS
 * API of their own, such as `@tealium/prism-react-native-contextapi`. App code
 * should not import it: its API can change in any release, and optional
 * packages pin a matching `@tealium/prism-react-native` version range.
 *
 * @packageDocumentation
 */
export { createModuleProxy } from "./Tealium";
export type { ModuleProxy } from "./modules/ModuleProxy";
export { parseJsonValue } from "./serialization";
