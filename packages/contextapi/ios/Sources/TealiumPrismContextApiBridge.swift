import Foundation
import TealiumPrism
import TealiumPrismReactNative

@objc(TealiumPrismContextApiBridge)
public final class TealiumPrismContextApiBridge: NSObject {

    /// Fetches the engine response of `engineId` for the instance `instanceId`. Rejects with
    /// `INSTANCE_NOT_FOUND`, from the core bridge's `withInstance`, when there is no such instance.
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
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { _ in
            // TODO: Call the SDK's Context API and resolve with the engine response.
            promise.reject(.prismNativeError, message: "fetchEngineResponse is not implemented yet.")
        }
    }
}
