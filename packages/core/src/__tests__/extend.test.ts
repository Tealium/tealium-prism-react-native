// Verifies the extension point for optional packages: `Tealium.extend`, and
// the shutdown-aware proxy from the host it passes to an extension's `create`.
jest.mock("../NativeTealiumPrismReactNative", () => ({
  __esModule: true,
  default: {
    // Returns the `"{account}-{profile}"` key, like the native `create`, so
    // `shutdown` evicts the cached instance and `create` builds a new one.
    create: (account: string, profile: string) => `${account}-${profile}`,
    shutdown: jest.fn(() => Promise.resolve(null)),
  },
}));

import { Tealium, ErrorCode, type ExtendedBy } from "../index";
import type { ModuleProxy, TealiumExtension } from "../extend";

interface FakeNative {
  fetch(instanceId: string, value: string): Promise<string>;
}

const FAKE_MODULE_NAME = "FakeNativeModule";

function makeFakeNative(): FakeNative {
  return {
    fetch: jest.fn((instanceId: string, value: string) =>
      Promise.resolve(`${instanceId}:${value}`)
    ),
  };
}

/** An extension whose `create` is a mock, so tests can count calls. */
function makeExtension<const Name extends string>(
  name: Name,
  api: object = {}
): TealiumExtension<Name, object> & { create: jest.Mock } {
  return { name, create: jest.fn(() => api) };
}

/**
 * Gets a proxy the way an optional package does: from the host that
 * `Tealium.extend` passes to the extension's `create`.
 */
function proxyFor<N>(
  tealium: Tealium,
  native: N | null | undefined
): ModuleProxy<N> {
  const extension: TealiumExtension<"proxyHolder", ModuleProxy<N>> = {
    name: "proxyHolder",
    create: (_tealium, { createModuleProxy }) =>
      createModuleProxy(native, FAKE_MODULE_NAME),
  };
  return tealium.extend(extension).proxyHolder;
}

/** The host `Tealium.extend` passes to `create`, as a Jest matcher. */
const anyHost = expect.objectContaining({
  createModuleProxy: expect.any(Function),
});

describe("TealiumExtensionHost.createModuleProxy", () => {
  it("exposes the instance id of the Tealium instance", () => {
    const tealium = Tealium.create("account", "proxy-instance-id", "dev");

    const proxy = proxyFor(tealium, makeFakeNative());

    expect(proxy.instanceId).toBe(tealium.instanceId);
  });

  it("runs the action against the native module while the instance is live", async () => {
    const tealium = Tealium.create("account", "proxy-live", "dev");
    const native = makeFakeNative();
    const proxy = proxyFor(tealium, native);

    const result = await proxy.withNative((module) =>
      module.fetch(proxy.instanceId, "value")
    );

    expect(result).toBe("account-proxy-live:value");
    expect(native.fetch).toHaveBeenCalledWith("account-proxy-live", "value");
  });

  it("passes a rejection from the action through unchanged", async () => {
    const tealium = Tealium.create("account", "proxy-action-rejects", "dev");
    const proxy = proxyFor(tealium, makeFakeNative());
    const error = new Error("native failure");

    await expect(proxy.withNative(() => Promise.reject(error))).rejects.toBe(
      error
    );
  });

  it("turns a synchronous throw from the action into a rejection", async () => {
    const tealium = Tealium.create("account", "proxy-action-throws", "dev");
    const proxy = proxyFor(tealium, makeFakeNative());
    const error = new Error("thrown synchronously");

    await expect(
      proxy.withNative(() => {
        throw error;
      })
    ).rejects.toBe(error);
  });

  it("rejects with INSTANCE_SHUT_DOWN after shutdown, even for a proxy built before it", async () => {
    const tealium = Tealium.create("account", "proxy-shut-down", "dev");
    const native = makeFakeNative();
    const proxy = proxyFor(tealium, native);

    await tealium.shutdown();

    await expect(
      proxy.withNative((module) => module.fetch(proxy.instanceId, "value"))
    ).rejects.toMatchObject({
      code: ErrorCode.INSTANCE_SHUT_DOWN,
      message: `Tealium instance "${tealium.instanceId}" has been shut down.`,
    });
    expect(native.fetch).not.toHaveBeenCalled();
  });

  it("keeps rejecting for the shut-down instance after a new instance is created for the same key", async () => {
    const tealium = Tealium.create("account", "proxy-stale-key", "dev");
    const native = makeFakeNative();
    const staleProxy = proxyFor(tealium, native);
    await tealium.shutdown();

    const recreated = Tealium.create("account", "proxy-stale-key", "dev");

    expect(recreated).not.toBe(tealium);
    expect(recreated.instanceId).toBe(tealium.instanceId);
    await expect(
      staleProxy.withNative((module) =>
        module.fetch(staleProxy.instanceId, "value")
      )
    ).rejects.toMatchObject({ code: ErrorCode.INSTANCE_SHUT_DOWN });
    expect(native.fetch).not.toHaveBeenCalled();
  });

  it.each([null, undefined])(
    "rejects with NATIVE_MODULE_NOT_REGISTERED naming the module when the native module is %p",
    async (missing) => {
      const tealium = Tealium.create(
        "account",
        `proxy-missing-${missing}`,
        "dev"
      );
      const proxy = proxyFor<FakeNative>(tealium, missing);
      const action = jest.fn((module: FakeNative) =>
        module.fetch("id", "value")
      );

      await expect(proxy.withNative(action)).rejects.toMatchObject({
        code: ErrorCode.NATIVE_MODULE_NOT_REGISTERED,
        message: `${FAKE_MODULE_NAME} native module is not registered.`,
      });
      expect(action).not.toHaveBeenCalled();
    }
  );

  it("rejects with INSTANCE_SHUT_DOWN, not NATIVE_MODULE_NOT_REGISTERED, when both apply", async () => {
    const tealium = Tealium.create(
      "account",
      "proxy-shut-down-and-missing",
      "dev"
    );
    const proxy = proxyFor<FakeNative>(tealium, null);

    await tealium.shutdown();

    await expect(
      proxy.withNative(() => Promise.resolve())
    ).rejects.toMatchObject({
      code: ErrorCode.INSTANCE_SHUT_DOWN,
    });
  });
});

describe("Tealium.extend", () => {
  let warnSpy: jest.SpyInstance;

  beforeEach(() => {
    warnSpy = jest.spyOn(console, "warn").mockImplementation(() => {});
  });

  afterEach(() => {
    warnSpy.mockRestore();
  });

  it("adds the API built by the extension's create, and returns the same instance", () => {
    const tealium = Tealium.create("account", "extend-adds", "dev");
    const api = { hello: () => "world" };
    const extension = makeExtension("greeter", api);

    const extended = tealium.extend(extension);

    expect(extended).toBe(tealium);
    expect(extended.greeter).toBe(api);
    expect(extension.create).toHaveBeenCalledTimes(1);
    expect(extension.create).toHaveBeenCalledWith(tealium, anyHost);
  });

  it("adds the API on the instance itself, so other references get it at runtime", () => {
    const tealium = Tealium.create("account", "extend-same-object", "dev");
    const api = {};

    tealium.extend(makeExtension("shared", api));

    expect((tealium as unknown as Record<string, unknown>).shared).toBe(api);
  });

  it("defines the property as read-only", () => {
    const tealium = Tealium.create("account", "extend-read-only", "dev");

    tealium.extend(makeExtension("readOnly"));

    expect(Object.getOwnPropertyDescriptor(tealium, "readOnly")).toMatchObject({
      writable: false,
      configurable: false,
      enumerable: true,
    });
  });

  it("adds every extension passed in one call, each typed under its own name", () => {
    const tealium = Tealium.create("account", "extend-several", "dev");
    const first = { id: "first" };
    const second = { id: "second" };

    const extended = tealium.extend(
      makeExtension("first", first),
      makeExtension("second", second)
    );

    expect(extended.first).toBe(first);
    expect(extended.second).toBe(second);
  });

  it("is a no-op when the same extension is added again", () => {
    const tealium = Tealium.create("account", "extend-same-again", "dev");
    const api = {};
    const extension = makeExtension("repeated", api);
    tealium.extend(extension);

    const extended = tealium.extend(extension);

    expect(extended.repeated).toBe(api);
    expect(extension.create).toHaveBeenCalledTimes(1);
    expect(warnSpy).not.toHaveBeenCalled();
  });

  it("is a no-op when extending the existing instance that create returns again", () => {
    const extension = makeExtension("onRecreate");
    Tealium.create("account", "extend-on-cached", "dev").extend(extension);

    const cached = Tealium.create("account", "extend-on-cached", "dev");
    cached.extend(extension);

    expect(extension.create).toHaveBeenCalledTimes(1);
  });

  it("warns and keeps the first API when a different extension has the same name", () => {
    const tealium = Tealium.create("account", "extend-duplicate-name", "dev");
    const firstApi = {};
    const second = makeExtension("duplicate", {});
    tealium.extend(makeExtension("duplicate", firstApi));

    const extended = tealium.extend(second);

    expect(extended.duplicate).toBe(firstApi);
    expect(second.create).not.toHaveBeenCalled();
    expect(warnSpy).toHaveBeenCalledWith(
      expect.stringContaining('Extension "duplicate" is already attached')
    );
  });

  it("throws, and fails to typecheck, when the name is a public Tealium member", () => {
    const tealium = Tealium.create("account", "extend-public-conflict", "dev");
    const extension = makeExtension("track");

    // @ts-expect-error CheckedExtensions rejects names that are public Tealium members.
    expect(() => tealium.extend(extension)).toThrow(
      'Tealium extension "track" conflicts with an existing Tealium member.'
    );
    expect(extension.create).not.toHaveBeenCalled();
  });

  it("fails to typecheck, but still attaches at runtime, when the name is widened to string", () => {
    const tealium = Tealium.create("account", "extend-widened-name", "dev");
    const api = {};
    const extension = { name: "widened", create: jest.fn(() => api) };

    // @ts-expect-error CheckedExtensions rejects names typed as plain string.
    tealium.extend(extension);

    expect(tealium).toHaveProperty("widened", api);
  });

  it("throws when the name is a private Tealium member", () => {
    const tealium = Tealium.create("account", "extend-private-conflict", "dev");
    const extension = makeExtension("_isShutdown");

    expect(() => tealium.extend(extension)).toThrow(
      'Tealium extension "_isShutdown" conflicts with an existing Tealium member.'
    );
    expect(extension.create).not.toHaveBeenCalled();
  });

  it("does not carry extensions over to a new instance created after shutdown", async () => {
    const extension = makeExtension("perInstance");
    const tealium = Tealium.create(
      "account",
      "extend-after-shutdown",
      "dev"
    ).extend(extension);
    await tealium.shutdown();

    const recreated = Tealium.create("account", "extend-after-shutdown", "dev");

    expect("perInstance" in recreated).toBe(false);
    recreated.extend(extension);
    expect(extension.create).toHaveBeenCalledTimes(2);
    expect(extension.create).toHaveBeenLastCalledWith(recreated, anyHost);
  });
});

describe("ExtendedBy", () => {
  it("types the returned instance with every extension's API", () => {
    const tealium = Tealium.create("account", "extended-by-type", "dev");
    const greeter: TealiumExtension<"greeter", { greet(): string }> = {
      name: "greeter",
      create: () => ({ greet: () => "hi" }),
    };

    const extended: Tealium & ExtendedBy<[typeof greeter]> =
      tealium.extend(greeter);

    expect(extended.greeter.greet()).toBe("hi");
    // @ts-expect-error The API keeps its type, so an unknown member fails to typecheck.
    expect(extended.greeter.missing).toBeUndefined();
  });
});
