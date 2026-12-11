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
 * `createModuleProxy` in the `@tealium/prism-react-native/extend` entry
 * point.
 */
export interface ModuleProxy<N = NativeModule> {
  /**
   * Id of the `Tealium` instance, the `"{account}-{profile}"` key the
   * native bridge looks the instance up by. Pass it to every native call.
   */
  readonly instanceId: string;
  /**
   * Runs `action` against the native module and returns its Promise.
   *
   * Checks at call time, rejecting without running `action`: with
   * `INSTANCE_SHUT_DOWN` once the instance was shut down, and with
   * `NATIVE_MODULE_NOT_REGISTERED` when the native module is missing. A
   * synchronous throw from `action` also becomes a rejection.
   *
   * @param action - Calls the native module.
   * @returns The Promise `action` returns.
   */
  withNative<T>(action: (native: N) => Promise<T>): Promise<T>;
}
