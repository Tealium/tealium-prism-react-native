import XCTest
import TealiumPrism
import TealiumPrismReactNative
@testable import TealiumPrismReactNativeContextApi

/// Unit tests for the Swift bridge behind the Context API TurboModule. The tests past the
/// instance lookup call the bridge with a `FakeContextAPI`, so each SDK failure can be emitted
/// without a running `Tealium`.
final class TealiumPrismContextApiBridgeTests: XCTestCase {

    private typealias ContextAPIResult = Result<EngineResponse, ModuleError<ContextAPIError>>

    private struct TestError: Error {}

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

    func test_fetchEngineResponse_passes_the_engine_id_to_the_sdk() {
        let contextAPI = FakeContextAPI(result: .success(EngineResponse()))
        let settled = expectation(description: "The promise is settled")
        let promise = ReactPromise(
            resolve: { _ in settled.fulfill() },
            reject: { _, _, _ in settled.fulfill() }
        )

        TealiumPrismContextApiBridge.fetchEngineResponse(from: contextAPI, engineId: "engine-id", promise: promise)

        wait(for: [settled], timeout: timeout)
        XCTAssertEqual(contextAPI.requestedEngineIDs, ["engine-id"])
    }

    func test_fetchEngineResponse_with_success_resolves_with_json_encoded_response() {
        let contextAPI = FakeContextAPI(result: .success(EngineResponse(audiences: ["audience_1"])))
        let resolved = expectation(description: "The promise is resolved")
        let promise = ReactPromise(
            resolve: { value in
                XCTAssertEqual(value as? String, #"{"audiences":["audience_1"]}"#)
                resolved.fulfill()
            },
            reject: { _, _, _ in XCTFail("A successful fetch should not reject") }
        )

        TealiumPrismContextApiBridge.fetchEngineResponse(from: contextAPI, engineId: "engine-id", promise: promise)

        wait(for: [resolved], timeout: timeout)
    }

    func test_fetchEngineResponse_with_module_not_enabled_rejects_with_prism_native_error() {
        assertRejectsWithPrismNativeError(.moduleNotEnabled(Modules.Types.contextAPI))
    }

    func test_fetchEngineResponse_with_module_shut_down_rejects_with_prism_native_error() {
        assertRejectsWithPrismNativeError(.moduleShutdown(Modules.Types.contextAPI))
    }

    func test_fetchEngineResponse_with_tealium_shut_down_rejects_with_prism_native_error() {
        assertRejectsWithPrismNativeError(.tealiumError(.instanceShutdown))
    }

    func test_fetchEngineResponse_with_invalid_engine_id_rejects_with_prism_native_error() {
        assertRejectsWithPrismNativeError(.underlyingError(.invalidEngineID))
    }

    func test_fetchEngineResponse_with_configuration_error_rejects_with_prism_native_error() {
        assertRejectsWithPrismNativeError(.underlyingError(.configurationError("No Context API region configured.")))
    }

    func test_fetchEngineResponse_with_underlying_error_rejects_with_prism_native_error() {
        // `ContextAPIError.networkError` can't be built here: the SDK's `NetworkError` has no public
        // initializer. Every `ContextAPIError` goes through the same path, so this case stands in.
        assertRejectsWithPrismNativeError(.underlyingError(.underlyingError(TestError())))
    }

    /// Asserts the bridge rejects with `PRISM_NATIVE_ERROR`, the SDK error itself, and the message
    /// the core bridge's `ReactPromise` derives from it.
    private func assertRejectsWithPrismNativeError(
        _ error: ModuleError<ContextAPIError>,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let contextAPI = FakeContextAPI(result: .failure(error))
        let rejected = expectation(description: "The promise is rejected")
        let expectedMessage = coreRejectionMessage(for: error)
        let promise = ReactPromise(
            resolve: { _ in XCTFail("A failed fetch should not resolve", file: file, line: line) },
            reject: { code, message, rejectionError in
                XCTAssertEqual(code, ErrorCode.prismNativeError.rawValue, file: file, line: line)
                XCTAssertEqual(message, expectedMessage, file: file, line: line)
                XCTAssertTrue(rejectionError is ModuleError<ContextAPIError>, file: file, line: line)
                rejected.fulfill()
            }
        )

        TealiumPrismContextApiBridge.fetchEngineResponse(from: contextAPI, engineId: "engine-id", promise: promise)

        wait(for: [rejected], timeout: timeout)
    }

    /// The message core's [`ReactPromise.reject(_:error:)`](doc:ReactPromise/reject(_:error:))
    /// derives from `error`, so the assertion doesn't repeat core's derivation rule.
    private func coreRejectionMessage(for error: Error) -> String? {
        var message: String?
        ReactPromise(resolve: { _ in }, reject: { _, rejectionMessage, _ in message = rejectionMessage })
            .reject(.prismNativeError, error: error)
        return message
    }

    /// A `ContextAPI` that completes every fetch with `result` and records the engine IDs.
    private final class FakeContextAPI: ContextAPI {
        private let result: ContextAPIResult
        private(set) var requestedEngineIDs: [String] = []

        init(result: ContextAPIResult) {
            self.result = result
        }

        func fetchEngineResponse(engineID: String) -> SingleResult<EngineResponse, ModuleError<ContextAPIError>> {
            requestedEngineIDs.append(engineID)
            return Observables.just(result).asSingle(queue: .main)
        }
    }
}
