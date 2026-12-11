import NativeTealiumPrismReactNative from "./NativeTealiumPrismReactNative";
import { parseTrackResult, serialize } from "./serialization";
import type {
  DispatchType,
  JsonValueObject,
  LogLevel,
  TrackResult,
} from "./types";
import { ErrorCode } from "./ErrorCode";
import { tealiumError } from "./errors";
import { Trace } from "./modules/Trace";
import { VisitorIdManager } from "./modules/VisitorIdManager";
import { DataLayer } from "./modules/DataLayer";
import {
  CORE_NATIVE_MODULE_NAME,
  type ModuleProxy,
  type NativeModule,
} from "./modules/ModuleProxy";
import type {
  CheckedExtensions,
  ExtendedBy,
  TealiumExtension,
} from "./modules/TealiumExtension";

const instances = new Map<string, Tealium>();

/**
 * A Tealium Prism instance for one account and profile.
 *
 * Get an instance with {@link Tealium.create}. The constructor is private.
 * Every instance method that talks to the native SDK returns a Promise.
 * {@link Tealium.create} is synchronous. After {@link Tealium.shutdown}, those
 * Promises reject with {@link ErrorCode.INSTANCE_SHUT_DOWN}, except that
 * calling {@link Tealium.shutdown} again resolves.
 *
 * @example
 * ```ts
 * const tealium = Tealium.create("my_account", "my_profile", Environment.prod);
 * await tealium.track("homepage", "view");
 * ```
 */
export class Tealium {
  /**
   * Stable id addressing this instance in every native call. Equal to the
   * SDK's `TealiumConfig.key`, the string `"{account}-{profile}"`, so it also
   * matches the key this class caches instances under (see {@link create}).
   */
  readonly instanceId: string;
  /** Trace controls, namespaced to mirror the native Prism `Trace` module. */
  readonly trace: Trace;
  /** Visitor ID controls: the one-shot methods of the native Prism `VisitorIdManager`. */
  readonly visitorId: VisitorIdManager;
  /** DataLayer facade, mirroring the native Prism `DataLayer` module. */
  readonly dataLayer: DataLayer;
  private _isShutdown = false;
  /** Extensions attached by {@link extend}, keyed by property name. */
  private readonly _extensions = new Map<
    string,
    TealiumExtension<string, unknown>
  >();

  private constructor(instanceId: string) {
    this.instanceId = instanceId;
    this.trace = new Trace(this.createModuleProxy());
    this.visitorId = new VisitorIdManager(this.createModuleProxy());
    this.dataLayer = new DataLayer(this.createModuleProxy());
  }

  /**
   * Builds a shutdown-aware {@link ModuleProxy} over a TurboModule for one
   * instance. Static so it can read the private shutdown flag of any instance.
   * Use the exported {@link createModuleProxy} instead.
   *
   * @internal
   */
  static _createModuleProxy<N>(
    tealium: Tealium,
    native: N | null | undefined,
    nativeModuleName: string
  ): ModuleProxy<N> {
    return {
      instanceId: tealium.instanceId,
      withNative: <T>(action: (module: N) => Promise<T>): Promise<T> => {
        try {
          if (tealium._isShutdown) {
            throw tealiumError(
              ErrorCode.INSTANCE_SHUT_DOWN,
              tealium.instanceId
            );
          }
          if (!native) {
            throw tealiumError(
              ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
              nativeModuleName
            );
          }
          return action(native);
        } catch (error) {
          return Promise.reject(error);
        }
      },
    };
  }

  /**
   * Builds the {@link ModuleProxy} handed to each sub-module. See
   * {@link createModuleProxy} for how it stays shutdown-aware.
   */
  private createModuleProxy(): ModuleProxy {
    return Tealium._createModuleProxy(
      this,
      NativeTealiumPrismReactNative,
      CORE_NATIVE_MODULE_NAME
    );
  }

  /**
   * Runs an action against the native module, so each method only handles the
   * happy path. Shares the shutdown and registration checks of
   * {@link createModuleProxy}.
   */
  private withNative<T>(
    action: (native: NativeModule) => Promise<T>
  ): Promise<T> {
    return this.createModuleProxy().withNative(action);
  }

  /**
   * Creates a Tealium instance for an account and profile, or returns the
   * existing one.
   *
   * If an instance already exists for the same account and profile, this
   * method logs a warning and returns it. It ignores newly passed
   * `environment`, `settingsFile`, `settingsUrl`, and `logLevel` in that case.
   *
   * The optional arguments mirror the settings sources of the native
   * `TealiumConfig`. An omitted argument leaves that source unconfigured. The
   * settings precedence is `local < remote < programmatic` on both platforms.
   * A key in `settingsUrl` (remote) overrides the same key in `settingsFile`
   * (local). `logLevel` (programmatic) overrides both.
   *
   * @param account - Tealium account name.
   * @param profile - Tealium profile name.
   * @param environment - Environment name, such as `dev`, `qa`, or `prod`. See
   *   {@link Environment}.
   * @param settingsFile - Name of a JSON settings file bundled with the app.
   *   It provides the local settings, which have the lowest priority. On iOS
   *   this is a resource name in the main bundle, and the `.json` extension is
   *   optional. On Android this is a file name in the `assets/` directory. The
   *   native SDK skips local settings silently if the file is missing or
   *   invalid.
   * @param settingsUrl - Full URL of a remote JSON settings resource. The
   *   native SDK fetches and caches these remote settings, which have middle
   *   priority, and refreshes them at the configured interval. Without a URL,
   *   the SDK fetches no remote settings.
   * @param logLevel - Log verbosity of the native Prism SDK. See
   *   {@link LogLevel}.
   * @returns The Tealium instance. Native initialization continues
   *   asynchronously, so a native failure does not make this method throw.
   *   Later calls on the instance reject instead.
   * @throws {@link TealiumError} with code
   *   {@link ErrorCode.NATIVE_MODULE_NOT_REGISTERED} if the native module is
   *   missing. The error is thrown synchronously.
   *
   * @example
   * ```ts
   * const tealium = Tealium.create(
   *   "my_account",
   *   "my_profile",
   *   Environment.prod,
   *   "my_settings.json",
   *   "https://tags.tiqcdn.com/dle/my_account/my_profile/mobile_settings_prod.json"
   * );
   * ```
   */
  static create(
    account: string,
    profile: string,
    environment: string,
    settingsFile?: string,
    settingsUrl?: string,
    logLevel?: LogLevel
  ): Tealium {
    if (!NativeTealiumPrismReactNative) {
      throw tealiumError(
        ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
        CORE_NATIVE_MODULE_NAME
      );
    }

    // Mirrors the SDK's `TealiumConfig.key`, so this is exactly the id
    // `native.create` returns (see the spec's `create` doc). Caching under it
    // lets `shutdown` remove the entry by `instanceId` and matches the SDK's
    // own dedupe of duplicate account/profile pairs.
    const key = `${account}-${profile}`;

    const cached = instances.get(key);
    if (cached && !cached._isShutdown) {
      console.warn(
        `[Tealium] Duplicate Tealium instance requested for ${key}. Returning existing instance. Note: environment, settingsFile, settingsUrl, and logLevel from this call are ignored.`
      );
      return cached;
    }

    const instanceId = NativeTealiumPrismReactNative.create(
      account,
      profile,
      environment,
      settingsFile ?? null,
      settingsUrl ?? null,
      logLevel ?? null
    );

    const instance = new Tealium(instanceId);
    instances.set(key, instance);
    return instance;
  }

  /**
   * Tracks an event or a view.
   *
   * The Promise rejects with a {@link TealiumError} if the instance is shut
   * down or the native SDK reports a failure. It rejects with a plain `Error`
   * if `data` cannot be serialized, for example if it contains a `BigInt` or a
   * circular reference.
   *
   * @param name - Name of the event or view.
   * @param type - Dispatch type. Defaults to `"event"`.
   * @param data - Data to attach to the dispatch. TypeScript rejects values
   *   that are not {@link JsonValue} types. At runtime, `track` serializes
   *   `data` with `JSON.stringify`, so it silently omits object properties
   *   whose values are functions, symbols, or `undefined`.
   * @returns A Promise that resolves with the {@link TrackResult}. The result
   *   reports whether the SDK accepted or dropped the dispatch.
   *
   * @example
   * ```ts
   * const result = await tealium.track("user_login", "event", {
   *   customer_id: "1234567890",
   * });
   * console.log(result.status);
   * ```
   */
  track(
    name: string,
    type: DispatchType = "event",
    data?: JsonValueObject
  ): Promise<TrackResult> {
    // serialize runs inside withNative so a serialization throw becomes a rejection.
    return this.withNative((native) => {
      const dataJson = data !== undefined ? serialize(data) : null;
      return native
        .track(this.instanceId, name, type, dataJson)
        .then((resultJson) => parseTrackResult(resultJson, "Tealium.track"));
    });
  }

  /**
   * Sends the queued events now, instead of waiting for the normal trigger,
   * such as a full batch.
   *
   * The Promise resolves when the SDK accepts the flush request. It does not
   * wait until the events are sent. The flush bypasses only the barriers that
   * the SDK marks as flushable, such as the batching barrier. Other barriers,
   * such as the connectivity barrier while the device is offline, still hold
   * the events. The flush still happens once those barriers open.
   *
   * The Promise rejects with a {@link TealiumError} if the instance is shut
   * down or the native SDK reports a failure.
   *
   * @returns A Promise that resolves after the SDK accepts the flush request.
   *
   * @example
   * ```ts
   * await tealium.track("checkout_completed");
   * await tealium.flushEventQueue();
   * ```
   */
  flushEventQueue(): Promise<void> {
    return this.withNative((native) =>
      native.flushEventQueue(this.instanceId)
    ).then(() => undefined);
  }

  /**
   * Adds the JS APIs of optional packages to this instance, and returns the
   * instance typed with each API as a property.
   *
   * The APIs are added to this instance itself, so every reference to it gets
   * them at runtime. Only the returned reference is typed with them. Extending
   * an instance again with the same extension is a no-op, so it is safe to
   * call `extend` every time you get the instance from {@link Tealium.create},
   * including when `create` returns an existing instance.
   *
   * Extending adds only the JS API. It does not register or enable the native
   * module: native modules register themselves when the app links the package,
   * and run only when your Tealium settings configure them.
   *
   * @param extensions - Extensions to add, such as `contextApi` from
   *   `@tealium/prism-react-native-contextapi`.
   * @returns This instance, typed with the added APIs.
   * @throws `Error` if an extension's name is already a member of
   *   {@link Tealium}. For public members, such as `track`, the call already
   *   fails to typecheck. The runtime check also covers private members.
   *
   * @example
   * ```ts
   * import { Tealium, Environment } from "@tealium/prism-react-native";
   * import { contextApi } from "@tealium/prism-react-native-contextapi";
   *
   * // Inferred as `Tealium` plus a typed `contextApi` property.
   * const tealium = Tealium.create(
   *   "my_account",
   *   "my_profile",
   *   Environment.prod
   * ).extend(contextApi);
   * const response = await tealium.contextApi.fetchEngineResponse("engine-id");
   * ```
   *
   * Where you write the instance type out, for example for state, a context
   * value or props, use {@link ExtendedBy} or the type the package exports for
   * it. Annotating with plain {@link Tealium} drops the added APIs.
   */
  // `const` keeps the literal name of an extension written inline in the call,
  // e.g. `extend({ name: "x", create })`. Without it the name widens to
  // `string`, which `CheckedExtensions` rejects. It can't recover a name that
  // already widened in a variable, e.g. `const ext = { name: "x", create }`.
  extend<const E extends readonly TealiumExtension<string, unknown>[]>(
    ...extensions: E & CheckedExtensions<E>
  ): this & ExtendedBy<E> {
    for (const extension of extensions) {
      const attached = this._extensions.get(extension.name);
      if (attached) {
        // Same name already attached. A different object here usually means
        // the app bundles two copies of the package; the first one stays.
        if (attached !== extension) {
          console.warn(
            `[Tealium] Extension "${extension.name}" is already attached to ${this.instanceId}. Keeping the first one.`
          );
        }
        continue;
      }
      if (extension.name in this) {
        throw new Error(
          `Tealium extension "${extension.name}" conflicts with an existing Tealium member.`
        );
      }
      Object.defineProperty(this, extension.name, {
        value: extension.create(this),
        enumerable: true,
        writable: false,
        configurable: false,
      });
      this._extensions.set(extension.name, extension);
    }
    return this as this & ExtendedBy<E>;
  }

  /**
   * Shuts down the native instance.
   *
   * Calling this method again on a shut-down instance resolves immediately.
   * After shutdown, calls on this instance reject with
   * {@link ErrorCode.INSTANCE_SHUT_DOWN}. Call {@link Tealium.create} again to
   * get a new instance for the same account and profile.
   *
   * @returns A Promise that resolves after the native SDK receives the shutdown
   *   request. It rejects with {@link ErrorCode.NATIVE_MODULE_NOT_REGISTERED} if the native
   *   module is missing.
   */
  shutdown(): Promise<void> {
    if (this._isShutdown) {
      return Promise.resolve();
    }
    if (!NativeTealiumPrismReactNative) {
      return Promise.reject(
        tealiumError(
          ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
          CORE_NATIVE_MODULE_NAME
        )
      );
    }

    this._isShutdown = true;
    instances.delete(this.instanceId);

    // This repo's native bridge resolves `null` on both platforms (`NSNull` on
    // iOS, `null` on Android); normalize it to undefined like every other
    // Promise<void> method.
    return NativeTealiumPrismReactNative.shutdown(this.instanceId).then(
      () => undefined
    );
  }
}

/**
 * Builds a shutdown-aware {@link ModuleProxy} over a TurboModule for one
 * {@link Tealium} instance. Optional packages reach it through the
 * `@tealium/prism-react-native/extend` entry point for their own
 * TurboModules. {@link Tealium} builds the proxies of its own sub-modules the
 * same way.
 *
 * `withNative` checks both conditions at call time, not when the proxy is
 * built: it rejects with `INSTANCE_SHUT_DOWN` once `tealium` was shut down,
 * and with `NATIVE_MODULE_NOT_REGISTERED` (naming `nativeModuleName`) when
 * `native` is missing. A synchronous throw from `action` also becomes a
 * rejection. The shutdown check matters for optional packages: the instance
 * id is the stable `"{account}-{profile}"` key, so without it a call through
 * a shut-down instance would reach a newer native instance created for the
 * same key.
 *
 * @param tealium - Instance whose id and shutdown state the proxy uses.
 * @param native - The TurboModule, or `null` if it is not registered.
 * @param nativeModuleName - Name used in the `NATIVE_MODULE_NOT_REGISTERED`
 *   message.
 */
export function createModuleProxy<N>(
  tealium: Tealium,
  native: N | null | undefined,
  nativeModuleName: string
): ModuleProxy<N> {
  return Tealium._createModuleProxy(tealium, native, nativeModuleName);
}
