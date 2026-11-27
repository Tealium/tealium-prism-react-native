import Foundation
import TealiumPrism
import TealiumPrismReactNative

@objc(TealiumPrismContextApiBridge)
public final class TealiumPrismContextApiBridge: NSObject {

    /// Fetches the engine response of `engineId` and completes with it as a JSON string.
    ///
    /// Every failure the Prism SDK reports (module or VisitorId not enabled, module shut down
    /// mid-request, empty engine ID, configuration, network) completes with
    /// `PRISM_NATIVE_ERROR`, via the core bridge's `subscribe` adapter. Its message is the SDK
    /// error's description, the same text the SDK writes to its own logs.
    @objc public static func fetchEngineResponse(
        instanceId: String,
        engineId: String,
        completion: @escaping (String?, PromiseRejection?) -> Void
    ) {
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
