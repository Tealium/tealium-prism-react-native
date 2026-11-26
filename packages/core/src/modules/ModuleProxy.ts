import type NativeTealiumPrismReactNative from "../NativeTealiumPrismReactNative";

/** The registered native TurboModule of this package, in its non-null form. */
export type NativeModule = NonNullable<typeof NativeTealiumPrismReactNative>;

/** Name this package's TurboModule is registered under on both platforms. */
export const CORE_NATIVE_MODULE_NAME = "TealiumPrismReactNative";

/**
 * Generic handle a sub-module uses to reach its native TurboModule, mirroring
 * the native `moduleProxy`. Bundles the instance id and shutdown-aware
 * dispatch so a module never touches the native binding or shutdown flag
 * directly. Module-specific concerns (e.g. track-result parsing) stay in their
 * own helpers.
 *
 * `N` is the TurboModule the sub-module calls: this package's own by default,
 * or an optional package's own TurboModule when the proxy comes from
 * `createModuleProxy` in the `@tealium/prism-react-native/extension` entry
 * point.
 */
export interface ModuleProxy<N = NativeModule> {
  readonly instanceId: string;
  withNative<T>(action: (native: N) => Promise<T>): Promise<T>;
}
