import XCTest
@testable import TealiumPrismReactNative

/// Records what a `ReactPromise` hands to React Native's `resolve` and `reject` blocks, the iOS
/// counterpart of Android's `RecordingPromise` in `PromiseAdaptersTest.kt`.
///
/// `onSettled` runs after every `resolve` or `reject`, so a test can fulfill an
/// `XCTestExpectation` from it.
final class RecordingPromise {
    typealias Rejection = (code: String?, message: String?, error: Error?)

    private(set) var resolved: [Any?] = []
    private(set) var rejected: [Rejection] = []
    var onSettled: (() -> Void)?

    private(set) lazy var promise = ReactPromise(
        resolve: { [unowned self] value in
            self.resolved.append(value)
            self.onSettled?()
        },
        reject: { [unowned self] code, message, error in
            self.rejected.append((code: code, message: message, error: error))
            self.onSettled?()
        }
    )
}

extension XCTestCase {
    /// How long a test waits for a `RecordingPromise` to settle.
    var promiseTimeout: TimeInterval { 5.0 }

    /// Returns a `RecordingPromise` whose first settlement fulfills a new expectation, so the test
    /// can wait on it with `waitForExpectations(timeout:)`.
    func recordingPromise() -> RecordingPromise {
        let recording = RecordingPromise()
        let settled = expectation(description: "Promise is settled")
        recording.onSettled = settled.fulfill
        return recording
    }
}
