import { getSdkVersion, _echoJsonValue, Tealium, ErrorCode } from "../index";
import NativeTealiumPrismReactNative from "../NativeTealiumPrismReactNative";
import { CORE_NATIVE_MODULE_NAME } from "../Tealium";
import { Trace } from "../modules/Trace";
import { VisitorIdManager } from "../modules/VisitorIdManager";
import { DataLayer } from "../modules/DataLayer";

// Builds a Tealium mock without running the (native-touching) constructor, then
// wires a real Trace/VisitorIdManager/DataLayer exactly as the constructor would. This keeps
// trace.*/dataLayer.*/visitorId.* driven by the same withNative/_isShutdown guard as
// track(), so the guard-contract table below exercises the genuine
// shutdown-aware path, not a test-local fake.
function makeMockTealium(isShutdown: boolean): Tealium {
  const mock = Object.create(Tealium.prototype);
  mock.instanceId = "test-instance";
  mock._isShutdown = isShutdown;
  // eslint-disable-next-line dot-notation -- the static is private, so dotted access fails typecheck (TS2341)
  mock._proxy = Tealium["createModuleProxy"](
    mock,
    NativeTealiumPrismReactNative,
    CORE_NATIVE_MODULE_NAME
  );
  mock.trace = new Trace(mock._proxy);
  mock.visitorId = new VisitorIdManager(mock._proxy);
  mock.dataLayer = new DataLayer(mock._proxy);
  return mock as Tealium;
}

// In the Jest (JS-only) environment no native TurboModule is registered, so
// calling getSdkVersion() throws (NativeModule is null). This guards the
// contract that the function is exported and callable. End-to-end version
// string verification happens in the example app on a real iOS/Android build.
describe("getSdkVersion", () => {
  it("is exported as a function", () => {
    expect(typeof getSdkVersion).toBe("function");
  });

  it("rejects with NATIVE_MODULE_NOT_REGISTERED code when native binding is missing", async () => {
    await expect(getSdkVersion()).rejects.toMatchObject({
      code: ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
      message: "TealiumPrismReactNative native module is not registered.",
    });
  });
});

describe("_echoJsonValue", () => {
  it("is exported as a function", () => {
    expect(typeof _echoJsonValue).toBe("function");
  });

  it("rejects with NATIVE_MODULE_NOT_REGISTERED code when native binding is missing", async () => {
    await expect(_echoJsonValue(42)).rejects.toMatchObject({
      code: ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
      message: "TealiumPrismReactNative native module is not registered.",
    });
  });
});

describe("Tealium", () => {
  it("is exported as a class", () => {
    expect(typeof Tealium).toBe("function");
    expect(Tealium.prototype.constructor).toBe(Tealium);
  });

  it("create throws with NATIVE_MODULE_NOT_REGISTERED code when native binding is missing", () => {
    expect(() => Tealium.create("account", "profile", "dev")).toThrow(
      expect.objectContaining({
        code: ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
        message: "TealiumPrismReactNative native module is not registered.",
      })
    );
  });

  it("rejects shutdown with NATIVE_MODULE_NOT_REGISTERED code when native binding is missing", async () => {
    const mockInstance = Object.create(Tealium.prototype);
    mockInstance.instanceId = "test-instance";
    mockInstance._isShutdown = false;

    await expect(mockInstance.shutdown()).rejects.toMatchObject({
      code: ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
      message: "TealiumPrismReactNative native module is not registered.",
    });
  });

  // The following Tealium methods share the same guard contract: reject with
  // INSTANCE_SHUT_DOWN when shut down and NATIVE_MODULE_NOT_REGISTERED when
  // the native binding is missing. End-to-end behavior is verified in native
  // tests and the example app.
  const tealiumMethods: Array<[string, (i: Tealium) => Promise<unknown>]> = [
    ["track", (i) => i.track("event_name")],
    ["flushEventQueue", (i) => i.flushEventQueue()],
    ["trace.join", (i) => i.trace.join("trace-123")],
    ["trace.leave", (i) => i.trace.leave()],
    ["trace.forceEndOfVisit", (i) => i.trace.forceEndOfVisit()],
    ["visitorId.current", (i) => i.visitorId.current()],
    ["visitorId.regenerate", (i) => i.visitorId.regenerate()],
    ["visitorId.eraseLocalHistory", (i) => i.visitorId.eraseLocalHistory()],
    ["dataLayer.putAll (bulk)", (i) => i.dataLayer.putAll({ a: 1 })],
    ["dataLayer.put (single)", (i) => i.dataLayer.put("key", "value")],
    ["dataLayer.get", (i) => i.dataLayer.get("key")],
    ["dataLayer.getAll", (i) => i.dataLayer.getAll()],
    ["dataLayer.remove (key)", (i) => i.dataLayer.remove("key")],
    ["dataLayer.remove (keys)", (i) => i.dataLayer.remove(["a", "b"])],
    ["dataLayer.clear", (i) => i.dataLayer.clear()],
  ];

  describe.each(tealiumMethods)("%s", (_name, call) => {
    it("rejects with INSTANCE_SHUT_DOWN code when instance has been shut down", async () => {
      await expect(call(makeMockTealium(true))).rejects.toMatchObject({
        code: ErrorCode.INSTANCE_SHUT_DOWN,
        message: 'Tealium instance "test-instance" has been shut down.',
      });
    });

    it("rejects with NATIVE_MODULE_NOT_REGISTERED code when native binding is missing", async () => {
      await expect(call(makeMockTealium(false))).rejects.toMatchObject({
        code: ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
        message: "TealiumPrismReactNative native module is not registered.",
      });
    });
  });
});
