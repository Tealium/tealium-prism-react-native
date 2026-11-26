import type { Tealium } from "@tealium/prism-react-native";
import {
  createModuleProxy,
  parseJsonValue,
  type ModuleProxy,
} from "@tealium/prism-react-native/extension";
import NativeTealiumPrismContextApi from "./NativeTealiumPrismContextApi";
import type { EngineResponse } from "./types";

type NativeModule = NonNullable<typeof NativeTealiumPrismContextApi>;

/** Name this package's TurboModule is registered under on both platforms. */
const NATIVE_MODULE_NAME = "TealiumPrismContextApi";

/**
 * Context API controls for one {@link Tealium} instance: fetch visitor profile
 * data from Tealium AudienceStream. Mirrors the native Prism `ContextApi`
 * module. Get it with {@link contextApi}.
 *
 * The Context API module runs only when your Tealium settings set
 * `context_api_region` (and optionally `context_api_referrer`). It also needs
 * the VisitorId module. Without either, every method rejects.
 *
 * Every method rejects with a `TealiumError`:
 * - `INSTANCE_SHUT_DOWN` if the {@link Tealium} instance was shut down.
 * - `NATIVE_MODULE_NOT_REGISTERED` if the native app was not rebuilt after
 *   installing this package.
 * - `INSTANCE_NOT_FOUND` if the native SDK has no instance for the ID.
 * - `PRISM_NATIVE_ERROR` if the native SDK reports a failure: the module is
 *   not enabled, it shut down mid-request, the engine ID is empty, the
 *   settings are invalid, or the request failed. The message comes from the
 *   native SDK.
 *
 * @example
 * ```ts
 * const response = await contextApi(tealium).fetchEngineResponse("engine-id");
 * console.log(response.audiences);
 * ```
 */
export class ContextApi {
  /** @internal Constructed by {@link contextApi}; not part of the public API. */
  constructor(private readonly proxy: ModuleProxy<NativeModule>) {}

  /**
   * Fetches the visitor's data from a Context API engine.
   *
   * @param engineId - ID of the Context API engine to fetch data from.
   * @returns A Promise that resolves with the {@link EngineResponse}.
   */
  fetchEngineResponse(engineId: string): Promise<EngineResponse> {
    return this.proxy.withNative((native) =>
      native
        .fetchEngineResponse(this.proxy.instanceId, engineId)
        .then(
          (json) =>
            parseJsonValue(
              json,
              "contextApi.fetchEngineResponse"
            ) as EngineResponse
        )
    );
  }
}

/**
 * Returns the Context API controls of a {@link Tealium} instance. Mirrors the
 * native `ContextApi.getInstance(tealium)` (Kotlin) and `tealium.contextAPI()`
 * (Swift).
 *
 * Each call returns a new, stateless object, so you can call it every time or
 * keep the result. Either way it follows the state of `tealium`: after
 * `tealium.shutdown()`, its methods reject with `INSTANCE_SHUT_DOWN`.
 *
 * @param tealium - The instance to fetch data for.
 * @returns The {@link ContextApi} controls of `tealium`.
 *
 * @example
 * ```ts
 * import { contextApi } from "@tealium/prism-react-native-contextapi";
 *
 * const response = await contextApi(tealium).fetchEngineResponse("engine-id");
 * ```
 */
export function contextApi(tealium: Tealium): ContextApi {
  return new ContextApi(
    createModuleProxy(tealium, NativeTealiumPrismContextApi, NATIVE_MODULE_NAME)
  );
}
