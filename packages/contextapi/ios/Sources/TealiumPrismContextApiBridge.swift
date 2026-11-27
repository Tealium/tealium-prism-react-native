import Foundation
import TealiumPrism
import TealiumPrismReactNative

@objc(TealiumPrismContextApiBridge)
public final class TealiumPrismContextApiBridge: NSObject {

    /// Fetches the engine response of `engineId` and resolves with it as a JSON string.
    ///
    /// Every failure the Prism SDK reports (module or VisitorId not enabled, module shut down
    /// mid-request, empty engine ID, configuration, network) rejects with
    /// `PRISM_NATIVE_ERROR`, via the core bridge's `subscribe` adapter. Its message is the SDK
    /// error's description, the same text the SDK writes to its own logs.
    ///
    /// Takes React Native's `resolve` and `reject` blocks rather than a
    /// `(String?, PromiseRejection?)` completion like the core bridge, so the ObjC++ module
    /// never needs core's generated Swift header. In static library builds CocoaPods exposes
    /// that header to other pods only through the `TealiumPrismReactNative.Swift` Clang module,
    /// which a `.mm` file cannot import without C++ modules.
    @objc public static func fetchEngineResponse(
        instanceId: String,
        engineId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        // TODO: Move this resolve/reject adapter into the core bridge as a public helper, so
        // optional packages and app-defined modules don't each repeat it.
        let completion: (String?, PromiseRejection?) -> Void = { result, rejection in
            guard let rejection else {
                resolve(result)
                return
            }
            reject(rejection.code, rejection.message, rejection.error)
        }
        TealiumInstanceManager.shared.withInstance(instanceId, completion: completion) { instance in
            instance.contextAPI().fetchEngineResponse(engineID: engineId)
                .subscribe(completion, converter: Self.engineResponseAsDataItem)
        }
    }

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
