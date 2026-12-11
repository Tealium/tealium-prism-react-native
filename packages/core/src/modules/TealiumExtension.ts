import type { Tealium } from "../Tealium";

/**
 * A JS API that a package adds to {@link Tealium} instances, such as the
 * Context API of `@tealium/prism-react-native-contextapi`. Pass it to
 * {@link Tealium.extend} to get an instance typed with the API as a property.
 *
 * Extending only adds the JS API. It does not register or enable the native
 * module: native modules register themselves when the app links the package,
 * and run only when your Tealium settings configure them.
 *
 * @typeParam Name - Property name the API appears under on the instance.
 * @typeParam Api - Type of the API object.
 */
export interface TealiumExtension<Name extends string, Api> {
  /** Property name the API appears under on the extended instance. */
  readonly name: Name;
  /**
   * Builds the API for one instance. {@link Tealium.extend} calls it once per
   * instance, the first time that instance is extended with this extension.
   */
  create(tealium: Tealium): Api;
}

/**
 * The properties that a list of {@link TealiumExtension}s adds to an
 * instance, as one object type. {@link Tealium.extend} returns
 * `Tealium & ExtendedBy<E>`. Use it to type the instance wherever you store or
 * pass it, so the added APIs stay typed there too:
 *
 * ```ts
 * import { Tealium, Environment, type ExtendedBy } from "@tealium/prism-react-native";
 * import { contextApi } from "@tealium/prism-react-native-contextapi";
 *
 * type AppTealium = Tealium & ExtendedBy<[typeof contextApi]>;
 *
 * const tealium: AppTealium = Tealium.create(
 *   "my_account",
 *   "my_profile",
 *   Environment.prod
 * ).extend(contextApi);
 *
 * function loadAudiences(instance: AppTealium) {
 *   return instance.contextApi.fetchEngineResponse("engine-id");
 * }
 * ```
 */
export type ExtendedBy<E extends readonly unknown[]> = E extends readonly [
  TealiumExtension<infer Name extends string, infer Api>,
  ...infer Rest,
]
  ? { readonly [P in Name]: Api } & ExtendedBy<Rest>
  : unknown;

/**
 * `E`, with every extension that {@link Tealium.extend} can't type correctly
 * replaced by an error message type, so passing it fails to typecheck and
 * names the problem:
 *
 * - A name that is already a public {@link Tealium} member, such as `track`,
 *   which would otherwise throw at runtime.
 * - A name typed as plain `string` rather than a string literal, as with
 *   `const ext = { name: "api", create }`. {@link ExtendedBy} would turn it
 *   into an index signature that types every property name as the API. Keep
 *   the literal with a `TealiumExtension<"api", Api>` annotation or `as const`.
 */
export type CheckedExtensions<E extends readonly unknown[]> = {
  [K in keyof E]: E[K] extends TealiumExtension<
    infer Name extends string,
    unknown
  >
    ? string extends Name
      ? 'Extension name must be a string literal, not string. Declare it as TealiumExtension<"name", Api> or with as const'
      : Name extends keyof Tealium
        ? `Extension name "${Name}" is already a Tealium member`
        : E[K]
    : E[K];
};
