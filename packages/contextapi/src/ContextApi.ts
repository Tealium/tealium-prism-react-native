import type { Tealium } from "@tealium/prism-react-native";
import {
  parseJsonValue,
  type ModuleProxy,
  type TealiumExtension,
} from "@tealium/prism-react-native/extend";
import NativeTealiumPrismContextApi from "./NativeTealiumPrismContextApi";
import type { EngineResponse } from "./types";

type NativeModule = NonNullable<typeof NativeTealiumPrismContextApi>;

/** Name this package's TurboModule is registered under on both platforms. */
const NATIVE_MODULE_NAME = "TealiumPrismContextApi";

/**
 * Context API controls for one {@link Tealium} instance: fetch visitor profile
 * data from Tealium AudienceStream. Mirrors the native Prism `ContextApi`
 * module. Get it by extending an instance with {@link contextApi}.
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
 * - `DATA_PARSE_ERROR` if the bridge returns a response that is not valid
 *   JSON.
 *
 * @example
 * ```ts
 * import { Tealium, Environment } from "@tealium/prism-react-native";
 * import {
 *   contextApi,
 *   type WithContextApi,
 * } from "@tealium/prism-react-native-contextapi";
 *
 * // Type the instance wherever you store or pass it.
 * type AppTealium = Tealium & WithContextApi;
 *
 * const tealium: AppTealium = Tealium.create(
 *   "acct",
 *   "profile",
 *   Environment.prod
 * ).extend(contextApi);
 * const response = await tealium.contextApi.fetchEngineResponse("engine-id");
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
              "Tealium.contextApi.fetchEngineResponse"
            ) as EngineResponse
        )
    );
  }
}

/**
 * Extension that adds the Context API to a {@link Tealium} instance as
 * `tealium.contextApi`. Pass it to `Tealium.extend`. Mirrors the native
 * `tealium.contextApi` (Kotlin) and `tealium.contextAPI()` (Swift).
 *
 * The added {@link ContextApi} follows the state of the instance: after
 * `tealium.shutdown()`, its methods reject with `INSTANCE_SHUT_DOWN`.
 * Extending does not enable the native Context API module. It runs when your
 * Tealium settings set `context_api_region`.
 *
 * @example
 * ```ts
 * import { Tealium, Environment } from "@tealium/prism-react-native";
 * import {
 *   contextApi,
 *   type WithContextApi,
 * } from "@tealium/prism-react-native-contextapi";
 *
 * // Type the instance wherever you store or pass it.
 * type AppTealium = Tealium & WithContextApi;
 *
 * const tealium: AppTealium = Tealium.create(
 *   "acct",
 *   "profile",
 *   Environment.prod
 * ).extend(contextApi);
 * const response = await tealium.contextApi.fetchEngineResponse("engine-id");
 * ```
 */
export const contextApi: TealiumExtension<"contextApi", ContextApi> = {
  name: "contextApi",
  create: (_tealium: Tealium, { createModuleProxy }): ContextApi =>
    new ContextApi(
      createModuleProxy(NativeTealiumPrismContextApi, NATIVE_MODULE_NAME)
    ),
};

/**
 * Type of a {@link Tealium} instance extended with {@link contextApi}. Use it
 * where the type of the instance must be written out, such as state stores,
 * React context or props:
 * `type AppTealium = Tealium & WithContextApi`.
 *
 * Equivalent to `ExtendedBy<[typeof contextApi]>`. For several extensions,
 * combine their `With` types, or use `ExtendedBy` with every extension.
 */
export type WithContextApi = { readonly contextApi: ContextApi };
