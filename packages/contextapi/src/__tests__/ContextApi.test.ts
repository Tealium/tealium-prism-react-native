// Verifies the JS wrapper of the Context API against mocked native modules:
// core's, so `Tealium.create` and `shutdown` work, and this package's.
jest.mock("../../../core/src/NativeTealiumPrismReactNative", () => ({
  __esModule: true,
  default: {
    // Returns the `"{account}-{profile}"` key, like the native `create`, so
    // `shutdown` evicts the cached instance.
    create: (account: string, profile: string) => `${account}-${profile}`,
    shutdown: () => Promise.resolve(null),
  },
}));

const mockFetchEngineResponse = jest.fn();
let mockNativeContextApi: object | null = {
  fetchEngineResponse: mockFetchEngineResponse,
};

jest.mock("../NativeTealiumPrismContextApi", () => ({
  __esModule: true,
  // A getter, so a test can set the module to `null` before extending.
  get default() {
    return mockNativeContextApi;
  },
}));

import {
  Tealium,
  ErrorCode,
  type ExtendedBy,
} from "@tealium/prism-react-native";
import { ContextApi } from "../ContextApi";
import { contextApi, type WithContextApi } from "../index";

/** `true` only when `A` and `B` are the same type, `readonly` included. */
type Equals<A, B> =
  (<T>() => T extends A ? 1 : 2) extends <T>() => T extends B ? 1 : 2
    ? true
    : false;

function createExtended(profile: string): Tealium & WithContextApi {
  return Tealium.create("account", profile, "dev").extend(contextApi);
}

beforeEach(() => {
  mockFetchEngineResponse.mockReset();
  mockNativeContextApi = { fetchEngineResponse: mockFetchEngineResponse };
});

describe("contextApi extension", () => {
  it("adds a ContextApi as tealium.contextApi", () => {
    const tealium = createExtended("extension-adds");

    expect(tealium.contextApi).toBeInstanceOf(ContextApi);
  });

  it("types WithContextApi as the same type as ExtendedBy of contextApi", () => {
    const sameType: Equals<
      WithContextApi,
      ExtendedBy<[typeof contextApi]>
    > = true;

    expect(sameType).toBe(true);
  });
});

describe("ContextApi.fetchEngineResponse", () => {
  it("passes the instance id and engine id to the native module", async () => {
    mockFetchEngineResponse.mockResolvedValue("{}");
    const tealium = createExtended("fetch-arguments");

    await tealium.contextApi.fetchEngineResponse("engine-id");

    expect(mockFetchEngineResponse).toHaveBeenCalledWith(
      tealium.instanceId,
      "engine-id"
    );
  });

  it("resolves with every field of the native engine response", async () => {
    const response = {
      audiences: ["audience_1"],
      badges: ["badge_1"],
      flags: { flag_1: true },
      dates: { last_visit: 1712345678901 },
      metrics: { visit_count: 3.5 },
      properties: { favorite_color: "blue" },
    };
    mockFetchEngineResponse.mockResolvedValue(JSON.stringify(response));
    const tealium = createExtended("fetch-all-fields");

    await expect(
      tealium.contextApi.fetchEngineResponse("engine-id")
    ).resolves.toStrictEqual(response);
  });

  it("resolves without the fields the native engine response omits", async () => {
    mockFetchEngineResponse.mockResolvedValue('{"audiences":["audience_1"]}');
    const tealium = createExtended("fetch-absent-fields");

    await expect(
      tealium.contextApi.fetchEngineResponse("engine-id")
    ).resolves.toStrictEqual({ audiences: ["audience_1"] });
  });

  it("rejects with the native rejection unchanged", async () => {
    // React Native rejects with an Error carrying the native bridge's code.
    const nativeError = Object.assign(
      new Error("Module (ContextAPI) has been shut down."),
      { code: ErrorCode.PRISM_NATIVE_ERROR }
    );
    mockFetchEngineResponse.mockRejectedValue(nativeError);
    const tealium = createExtended("fetch-native-rejection");

    await expect(
      tealium.contextApi.fetchEngineResponse("engine-id")
    ).rejects.toBe(nativeError);
  });

  it("rejects with DATA_PARSE_ERROR when the native module returns non-JSON", async () => {
    mockFetchEngineResponse.mockResolvedValue("not valid json {{{");
    const tealium = createExtended("fetch-malformed-json");

    await expect(
      tealium.contextApi.fetchEngineResponse("engine-id")
    ).rejects.toMatchObject({
      code: ErrorCode.DATA_PARSE_ERROR,
      message:
        "Tealium.contextApi.fetchEngineResponse: native returned non-JSON string: not valid json {{{",
    });
  });

  it("rejects with INSTANCE_SHUT_DOWN after the instance is shut down", async () => {
    const tealium = createExtended("fetch-after-shutdown");
    await tealium.shutdown();

    await expect(
      tealium.contextApi.fetchEngineResponse("engine-id")
    ).rejects.toMatchObject({
      code: ErrorCode.INSTANCE_SHUT_DOWN,
      message: `Tealium instance "${tealium.instanceId}" has been shut down.`,
    });
    expect(mockFetchEngineResponse).not.toHaveBeenCalled();
  });

  it("rejects with NATIVE_MODULE_NOT_REGISTERED when the native module is missing", async () => {
    mockNativeContextApi = null;
    const tealium = createExtended("fetch-module-missing");

    await expect(
      tealium.contextApi.fetchEngineResponse("engine-id")
    ).rejects.toMatchObject({
      code: ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
      message: "TealiumPrismContextApi native module is not registered.",
    });
  });
});
