import Foundation

/// Adapts React Native's promise blocks to the bridge's `(String?, PromiseRejection?)` completion.
///
/// For optional packages and app-defined native modules built on this package's bridge helpers.
/// Their Objective-C++ module can't import this package's generated Swift header in static
/// library builds, so it passes RN's `resolve` and `reject` blocks to its own Swift code, which
/// adapts them here.
public enum ReactPromise {
    /// Returns a completion that resolves with the result string, or rejects with the code,
    /// message and error of the `PromiseRejection`.
    ///
    /// A `nil` result resolves as `NSNull`, which React Native surfaces as JS `null`, matching
    /// Android's `promise.resolve(null)`. This bridge resolves `NSNull` rather than `nil`,
    /// which React Native would surface as JS `undefined`.
    ///
    /// - Parameters:
    ///   - resolve: React Native's `RCTPromiseResolveBlock`.
    ///   - reject: React Native's `RCTPromiseRejectBlock`.
    public static func completion(
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) -> (String?, PromiseRejection?) -> Void {
        { result, rejection in
            guard let rejection else {
                resolve(result ?? NSNull())
                return
            }
            reject(rejection.code, rejection.message, rejection.error)
        }
    }
}
