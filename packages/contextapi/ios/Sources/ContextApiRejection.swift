import Foundation

/// Typed container for the three arguments React Native's `reject` callback expects.
///
/// Mirrors core's `PromiseRejection`. It has its own ObjC name because ObjC class names are
/// global, so two pods cannot both export a `PromiseRejection` class.
@objc(TealiumPrismContextApiRejection)
@objcMembers
public final class ContextApiRejection: NSObject, @unchecked Sendable {
    /// Machine-readable error code passed as the first argument to RN's `reject`.
    public let code: String
    /// Human-readable description passed as the second argument to RN's `reject`.
    public let message: String
    /// Underlying Swift error, if any, passed as the third argument to RN's `reject`.
    public let error: Error?

    init(code: ErrorCode, message: String, error: Error? = nil) {
        self.code = code.rawValue
        self.message = message
        self.error = error
    }
}
