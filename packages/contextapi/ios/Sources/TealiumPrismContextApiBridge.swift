import Foundation
import TealiumPrism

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
        completion: @escaping (String?, ContextApiRejection?) -> Void
    ) {
        TealiumInstanceManager.shared.get(instanceId) { instance in
            guard let instance else {
                completion(nil, ContextApiRejection(
                    code: .instanceNotFound,
                    message: "No Tealium instance with key '\(instanceId)'"
                ))
                return
            }
            // One-shot subscription: it completes on first emission and the SDK retains it
            // internally until then, so we don't retain the returned `Disposable`.
            var emitted = false
            instance.contextAPI().fetchEngineResponse(engineID: engineId).subscribe(
                { result in
                    emitted = true
                    switch result {
                    case .success(let response):
                        do {
                            completion(try Self.engineResponseJson(response), nil)
                        } catch {
                            // Should never happen: every EngineResponse field is JSON-encodable.
                            completion(nil, ContextApiRejection(
                                code: .dataParseError,
                                message: String(describing: error),
                                error: error
                            ))
                        }
                    case .failure(let error):
                        completion(nil, ContextApiRejection(
                            code: .prismNativeError,
                            message: Self.message(for: error),
                            error: error
                        ))
                    }
                },
                onComplete: {
                    if !emitted {
                        completion(nil, ContextApiRejection(
                            code: .tealiumCancelled,
                            message: "Single completed without emitting a value"
                        ))
                    }
                }
            )
        }
    }

    /// Encodes `response` with the SDK's `Codable` conformance. The synthesized encoding omits
    /// `nil` fields, matching the Android bridge, so both platforms produce the same JSON.
    private static func engineResponseJson(_ response: EngineResponse) throws -> String {
        String(decoding: try JSONEncoder().encode(response), as: UTF8.self)
    }

    /// Message to reject with for a failed fetch.
    ///
    /// The Prism SDK's error enums define `localizedDescription` as a plain property rather than
    /// through `LocalizedError`, so reading it on a value typed as `Error` returns Foundation's
    /// generic "The operation couldn't be completed." text. Reading it on the concrete types
    /// returns the SDK's own message. For `ContextAPIError` that is the same text the Kotlin SDK
    /// uses, such as "Invalid engine ID provided".
    // TODO: Use `error.localizedDescription` once the Swift SDK's error enums conform to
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
