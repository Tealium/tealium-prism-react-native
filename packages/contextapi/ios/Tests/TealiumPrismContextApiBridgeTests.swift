import XCTest
import TealiumPrismReactNative
@testable import TealiumPrismReactNativeContextApi

/// Unit tests for the Swift bridge behind the Context API TurboModule.
final class TealiumPrismContextApiBridgeTests: XCTestCase {

    private let timeout: TimeInterval = 1.0

    func test_fetchEngineResponse_with_unknown_instance_rejects_with_instance_not_found() {
        let rejected = expectation(description: "The promise is rejected")

        TealiumPrismContextApiBridge.fetchEngineResponse(
            instanceId: "missing-instance",
            engineId: "engine-id",
            resolve: { _ in XCTFail("An unknown instance should not resolve") },
            reject: { code, message, _ in
                XCTAssertEqual(code, ErrorCode.instanceNotFound.rawValue)
                XCTAssertEqual(message, "No Tealium instance with key 'missing-instance'")
                rejected.fulfill()
            }
        )

        wait(for: [rejected], timeout: timeout)
    }
}
