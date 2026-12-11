/**
 * The Tealium Prism SDK for React Native: create a {@link Tealium} instance,
 * then track events and use its modules.
 *
 * @packageDocumentation
 * @module @tealium/prism-react-native
 */
import NativeTealiumPrismReactNative from "./NativeTealiumPrismReactNative";
import { serialize } from "./serialization";
import type { JsonValue } from "./types";
import { ErrorCode } from "./ErrorCode";
import { tealiumError } from "./errors";
import { CORE_NATIVE_MODULE_NAME } from "./modules/ModuleProxy";
export { ErrorCode } from "./ErrorCode";
export type { TealiumError, TealiumErrorCode } from "./errors";

export type {
  JsonValue,
  JsonValueObject,
  DispatchType,
  TrackResult,
  LogLevel,
  Expiry,
} from "./types";
export { Environment } from "./types";
export { Tealium } from "./Tealium";
export type { TealiumExtension, ExtendedBy } from "./modules/TealiumExtension";
export type { Trace } from "./modules/Trace";
export type { VisitorIdManager } from "./modules/VisitorIdManager";
export type { DataLayer } from "./modules/DataLayer";

/**
 * Returns the version of the native Prism SDK linked into the app.
 *
 * iOS reads `TealiumConstants.libraryVersion` at runtime. Android returns
 * `BuildConfig.TEALIUM_LIBRARY_VERSION` of the SDK version that the wrapper was
 * compiled against.
 *
 * @returns A Promise that resolves with the version string. It rejects with
 *   {@link ErrorCode.NATIVE_MODULE_NOT_REGISTERED} if the native module is
 *   missing.
 *
 * @example
 * ```ts
 * const version = await getSdkVersion();
 * ```
 */
export function getSdkVersion(): Promise<string> {
  if (!NativeTealiumPrismReactNative) {
    return Promise.reject(
      tealiumError(
        ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
        CORE_NATIVE_MODULE_NAME
      )
    );
  }
  return NativeTealiumPrismReactNative.getSdkVersion();
}

/**
 * Passes `input` through the native DataItem conversion layer and returns
 * the result. The input is converted to a Prism `DataItem` on the native
 * side and immediately converted back, so the returned value is the JS-visible
 * representation of whatever the native SDK would store.
 *
 * Accepts any JSON value: primitive, array, or object.
 *
 * The value is serialized to a JSON string before crossing the bridge so that
 * `null` values are preserved. The TurboModule bridge drops `null`-valued keys
 * from plain objects on iOS before the native method body runs.
 *
 * Intended for internal bridge round-trip verification in the example app only.
 *
 * @internal
 */
export function _echoJsonValue(input: JsonValue): Promise<JsonValue> {
  if (!NativeTealiumPrismReactNative) {
    return Promise.reject(
      tealiumError(
        ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
        CORE_NATIVE_MODULE_NAME
      )
    );
  }
  return NativeTealiumPrismReactNative.echoJsonValue(serialize(input)).then(
    (result) => {
      try {
        return JSON.parse(result) as JsonValue;
      } catch {
        throw tealiumError(
          ErrorCode.DATA_PARSE_ERROR,
          "_echoJsonValue",
          result
        );
      }
    }
  );
}
