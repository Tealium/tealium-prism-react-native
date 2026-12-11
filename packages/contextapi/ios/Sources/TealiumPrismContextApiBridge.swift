import Foundation
import TealiumPrism
import TealiumPrismReactNative

@objc(TealiumPrismContextApiBridge)
public final class TealiumPrismContextApiBridge: NSObject {

    /// Fetches the engine response of `engineId` for the instance `instanceId` and resolves with
    /// it as a JSON string. Rejects with `INSTANCE_NOT_FOUND`, from the core bridge's
    /// `withInstance`, when there is no such instance.
    ///
    /// Takes React Native's `resolve` and `reject` blocks and wraps them in core's `ReactPromise`
    /// here, the same way the core bridge does, so the ObjC++ module never needs core's generated
    /// Swift header. In static library builds CocoaPods exposes that header to other pods only
    /// through the `TealiumPrismReactNative.Swift` Clang module, which a `.mm` file cannot import
    /// without C++ modules.
    @objc public static func fetchEngineResponse(
        instanceId: String,
        engineId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            fetchEngineResponse(from: instance.contextAPI(), engineId: engineId, promise: promise)
        }
    }

    /// Fetches the engine response of `engineId` from `contextAPI` and resolves `promise` with it
    /// as a JSON string.
    ///
    /// Every failure the Prism SDK reports (module or VisitorId not enabled, module or instance
    /// shut down, invalid engine ID, configuration, network) rejects with `PRISM_NATIVE_ERROR`
    /// via the core bridge's `subscribe` adapter. Its message is the SDK error's description, the
    /// same text the SDK writes to its own logs.
    static func fetchEngineResponse(
        from contextAPI: ContextAPI,
        engineId: String,
        promise: ReactPromise
    ) {
        contextAPI.fetchEngineResponse(engineID: engineId)
            .subscribe(promise, converter: Self.engineResponseAsDataItem)
    }

    // TODO: remove function and tests when EngineResponse is DataObjectConvertible in native SDK
    /// Converts `response` to a `DataItem` object, omitting every `nil` field. The Android bridge
    /// omits the same fields, so both platforms produce the same JSON.
    static func engineResponseAsDataItem(_ response: EngineResponse) -> DataItem {
        DataItem(converting: DataObject(compacting: [
            "audiences": response.audiences,
            "badges": response.badges,
            "flags": response.flags,
            "dates": response.dates,
            "metrics": response.metrics,
            "properties": response.properties
        ]))
    }
}
