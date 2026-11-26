import Foundation
import TealiumPrism
import TealiumPrismReactNative

@objc(TealiumPrismContextApiBridge)
public final class TealiumPrismContextApiBridge: NSObject {

    /// Fetches the engine response of `engineId` and completes with it as a JSON string.
    ///
    /// Every failure the Prism SDK reports (module or VisitorId not enabled, module shut down
    /// mid-request, empty engine ID, configuration, network) completes with
    /// `PRISM_NATIVE_ERROR` and the message from
    /// [`TealiumPrismContextApiBridge.message(for:)`](doc:TealiumPrismContextApiBridge/message(for:)).
    @objc public static func fetchEngineResponse(
        instanceId: String,
        engineId: String,
        completion: @escaping (String?, PromiseRejection?) -> Void
    ) {
        TealiumInstanceManager.shared.withInstance(instanceId, completion: completion) { instance in
            instance.contextAPI().fetchEngineResponse(engineID: engineId).subscribe(
                { result, rejection in
                    completion(result, rejection.map(Self.withSDKMessage))
                },
                converter: Self.engineResponseAsDataItem
            )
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

    /// Replaces the message of a `PRISM_NATIVE_ERROR` rejection with
    /// [`TealiumPrismContextApiBridge.message(for:)`](doc:TealiumPrismContextApiBridge/message(for:)).
    /// Other rejections pass through unchanged.
    private static func withSDKMessage(_ rejection: PromiseRejection) -> PromiseRejection {
        guard rejection.code == ErrorCode.prismNativeError.rawValue,
              let error = rejection.error as? ModuleError<ContextAPIError> else {
            return rejection
        }
        return PromiseRejection(code: .prismNativeError, message: message(for: error), error: error)
    }

    /// Message to reject with for a failed fetch.
    ///
    /// The Prism SDK's error enums define `localizedDescription` as a plain property rather than
    /// through `LocalizedError`. The core bridge's `PromiseRejection` reads it on a value typed as
    /// `Error`, which returns Foundation's generic "The operation couldn't be completed." text.
    /// Reading it on the concrete types returns the SDK's own message. For `ContextAPIError` that
    /// is the same text the Kotlin SDK uses, such as "Invalid engine ID provided".
    // TODO: Drop this and `withSDKMessage(_:)` once the Swift SDK's error enums conform to
    // `LocalizedError`.
    static func message(for error: ModuleError<ContextAPIError>) -> String {
        switch error {
        case .underlyingError(let contextAPIError):
            return contextAPIError.localizedDescription
        default:
            return error.localizedDescription
        }
    }
}
