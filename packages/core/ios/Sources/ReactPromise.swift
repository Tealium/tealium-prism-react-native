import Foundation

/// React Native's promise blocks, wrapped so Swift bridge code can settle them.
///
/// An Objective-C++ module passes the `resolve` and `reject` blocks of a promise-backed method to
/// its Swift code, which builds a `ReactPromise` from them. Core does this, and so do optional
/// packages and app-defined native modules: in static library builds their Objective-C++ module
/// can't import this package's generated Swift header without extra build settings, so the
/// promise is always built in Swift.
public final class ReactPromise: @unchecked Sendable {
    private let resolveBlock: (Any?) -> Void
    private let rejectBlock: (String?, String?, Error?) -> Void

    /// - Parameters:
    ///   - resolve: React Native's `RCTPromiseResolveBlock`.
    ///   - reject: React Native's `RCTPromiseRejectBlock`.
    public init(
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        resolveBlock = resolve
        rejectBlock = reject
    }

    /// Resolves with a JSON string, or with no value.
    ///
    /// This bridge resolves a `nil` result as `NSNull`, which React Native surfaces as JS `null`,
    /// matching Android's `promise.resolve(null)`. React Native would surface a plain `nil` as JS
    /// `undefined`.
    public func resolve(_ result: String?) {
        resolveBlock(result ?? NSNull())
    }

    /// Rejects with `code`, a human-readable `message` and an optional underlying error.
    public func reject(_ code: ErrorCode, message: String, error: Error? = nil) {
        rejectBlock(code.rawValue, message, error)
    }

    /// Rejects with `code`, deriving the message from `error`: its `errorDescription` if it
    /// conforms to `LocalizedError`, otherwise `String(describing: error)`, the same text the
    /// Prism SDK writes to its own logs (`"\(error)"`).
    ///
    /// Not `error.localizedDescription`: the SDK's error enums define that as a plain property
    /// rather than through `LocalizedError`, so on a value typed as `Error` it returns
    /// Foundation's generic "The operation couldn't be completed." text.
    public func reject(_ code: ErrorCode, error: Error) {
        let message = (error as? LocalizedError)?.errorDescription ?? String(describing: error)
        reject(code, message: message, error: error)
    }
}
