import XCTest
import TealiumPrism
@testable import TealiumPrismReactNative

/// Unit tests for [`TealiumInstanceManager.withInstance(_:promise:found:)`](doc:TealiumInstanceManager/withInstance(_:promise:found:)).
final class TealiumInstanceManagerPromiseTests: XCTestCase {

    func test_withInstance_with_unknown_key_rejects_with_instance_not_found_and_does_not_call_found() {
        let recording = RecordingPromise()
        let settled = expectation(description: "Promise is settled")
        recording.onSettled = settled.fulfill

        TealiumInstanceManager.shared.withInstance("unknown-key", promise: recording.promise) { _ in
            XCTFail("found should not be called for an unknown key")
        }

        wait(for: [settled], timeout: 1.0)
        guard let rejection = recording.rejected.first, recording.rejected.count == 1 else {
            XCTFail("Expected exactly one rejection, got \(recording.rejected.count)")
            return
        }
        XCTAssertEqual(rejection.code, ErrorCode.instanceNotFound.rawValue)
        XCTAssertEqual(rejection.message, "No Tealium instance with key 'unknown-key'")
        XCTAssertNil(rejection.error)
        XCTAssertTrue(recording.resolved.isEmpty)
    }
}
