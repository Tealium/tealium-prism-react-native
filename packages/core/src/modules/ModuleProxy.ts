/**
 * Handle through which a JS API calls its native TurboModule for one
 * `Tealium` instance. Get one from the host that `TealiumExtension.create`
 * receives: {@link TealiumExtensionHost.createModuleProxy}.
 *
 * @remarks
 * {@link ModuleProxy.instanceId} names an account and profile, not one
 * instance: a new instance for the same account and profile gets the same
 * id. {@link ModuleProxy.withNative} still rejects every call made after
 * this proxy's instance is shut down, even after the new instance exists.
 *
 * Unlike the Prism SDKs' type of the same name, it wraps a TurboModule, not a
 * Prism `Module`, and does not itself check whether the Prism module is
 * enabled.
 *
 * @typeParam N - Type of the TurboModule, such as
 *   `NonNullable<typeof NativeMyModule>`, where `NativeMyModule` is the
 *   default export of the module's spec file.
 *
 * @example
 * ```ts
 * proxy.withNative((native) => native.doSomething(proxy.instanceId, input));
 * ```
 */
export interface ModuleProxy<N> {
  /**
   * Id of the `Tealium` instance this proxy is bound to: the same value as
   * that instance's `instanceId`. Pass it to each native method that acts on
   * the instance, inside {@link ModuleProxy.withNative}.
   */
  readonly instanceId: string;
  /**
   * Runs `action` against the native module and returns its Promise.
   *
   * @remarks
   * Before running `action`, each call checks the following, in order. If a
   * check fails, the call rejects with a `TealiumError` and `action` does not
   * run:
   *
   * - `INSTANCE_SHUT_DOWN` if the instance has been shut down.
   * - `NATIVE_MODULE_NOT_REGISTERED` if the native module is not registered.
   *
   * @param action - Calls the native module and returns its Promise.
   * @returns The Promise `action` returns, so native results and rejections
   *   reach the caller unchanged. If `action` throws, the Promise rejects with
   *   the thrown value.
   */
  withNative<T>(action: (native: N) => Promise<T>): Promise<T>;
}
