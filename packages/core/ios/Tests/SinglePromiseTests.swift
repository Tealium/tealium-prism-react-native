import XCTest
import TealiumPrism
@testable import TealiumPrismReactNative

/// Unit tests for the bridge's `SingleResult` -> `ReactPromise` adapters, which every
/// promise-returning bridge method goes through.
final class SinglePromiseTests: XCTestCase {

    private struct TestError: LocalizedError {
        var errorDescription: String? { "boom" }
    }

    private let timeout: TimeInterval = 1.0

    /// Returns a `RecordingPromise` whose first settlement fulfills a new expectation.
    private func recordingPromise() -> RecordingPromise {
        let recording = RecordingPromise()
        let settled = expectation(description: "Promise is settled")
        recording.onSettled = settled.fulfill
        return recording
    }

    // MARK: - subscribe(_:)

    func test_subscribe_without_converter_resolves_with_json_encoded_value() {
        let single = Observables.just(Result<String, Error>.success("visitor-123")).asSingle(queue: .main)
        let recording = recordingPromise()

        single.subscribe(recording.promise)

        waitForExpectations(timeout: timeout)
        XCTAssertEqual(recording.resolved.count, 1)
        XCTAssertEqual(recording.resolved.first as? String, "\"visitor-123\"")
        XCTAssertTrue(recording.rejected.isEmpty)
    }

    // MARK: - subscribe(_:converter:)

    func test_subscribe_with_string_success_resolves_with_json_encoded_string() {
        let single = Observables.just(Result<String, Error>.success("visitor-123")).asSingle(queue: .main)
        let recording = recordingPromise()

        single.subscribe(recording.promise, converter: { DataItem(value: $0) })

        waitForExpectations(timeout: timeout)
        XCTAssertEqual(recording.resolved.count, 1)
        XCTAssertEqual(recording.resolved.first as? String, "\"visitor-123\"")
        XCTAssertTrue(recording.rejected.isEmpty)
    }

    func test_subscribe_with_failure_rejects_with_prism_native_error() {
        let single = Observables.just(Result<String, Error>.failure(TestError())).asSingle(queue: .main)
        let recording = recordingPromise()

        single.subscribe(recording.promise, converter: { DataItem(value: $0) })

        waitForExpectations(timeout: timeout)
        guard let rejection = recording.rejected.first, recording.rejected.count == 1 else {
            XCTFail("A failed Single should reject exactly once, got \(recording.rejected.count)")
            return
        }
        XCTAssertEqual(rejection.code, ErrorCode.prismNativeError.rawValue)
        XCTAssertEqual(rejection.message, "boom")
        XCTAssertTrue(rejection.error is TestError)
        XCTAssertTrue(recording.resolved.isEmpty)
    }

    func test_subscribe_with_completion_without_emission_rejects_with_tealium_cancelled() {
        let observable: Observable<Result<String, Error>> = Observables.empty()
        let single = observable.asSingle(queue: .main)
        let recording = recordingPromise()

        single.subscribe(recording.promise, converter: { DataItem(value: $0) })

        waitForExpectations(timeout: timeout)
        XCTAssertEqual(recording.rejected.count, 1)
        XCTAssertEqual(recording.rejected.first?.code, ErrorCode.tealiumCancelled.rawValue)
        XCTAssertTrue(recording.resolved.isEmpty)
    }

    // MARK: - subscribeNullable(_:converter:)

    func test_subscribeNullable_with_nil_conversion_resolves_with_NSNull() {
        let single = Observables.just(Result<String, Error>.success("absent")).asSingle(queue: .main)
        let recording = recordingPromise()

        single.subscribeNullable(recording.promise, converter: { _ in nil })

        waitForExpectations(timeout: timeout)
        XCTAssertEqual(recording.resolved.count, 1)
        XCTAssertTrue(recording.resolved.first is NSNull, "resolved: \(recording.resolved)")
        XCTAssertTrue(recording.rejected.isEmpty)
    }

    func test_subscribeNullable_with_stored_null_resolves_with_json_null_string() throws {
        let storedNull = try DataItem(jsonString: "null")
        let single = Observables.just(Result<String, Error>.success("stored")).asSingle(queue: .main)
        let recording = recordingPromise()

        single.subscribeNullable(recording.promise, converter: { _ in storedNull })

        waitForExpectations(timeout: timeout)
        XCTAssertEqual(recording.resolved.count, 1)
        XCTAssertEqual(recording.resolved.first as? String, "null")
        XCTAssertTrue(recording.rejected.isEmpty)
    }

    // MARK: - subscribeVoid(_:)

    func test_subscribeVoid_with_success_resolves_with_NSNull() {
        let single = Observables.just(Result<Void, Error>.success(())).asSingle(queue: .main)
        let recording = recordingPromise()

        single.subscribeVoid(recording.promise)

        waitForExpectations(timeout: timeout)
        XCTAssertEqual(recording.resolved.count, 1)
        XCTAssertTrue(recording.resolved.first is NSNull, "resolved: \(recording.resolved)")
        XCTAssertTrue(recording.rejected.isEmpty)
    }

    func test_subscribeVoid_with_failure_rejects_with_prism_native_error() {
        let single = Observables.just(Result<Void, Error>.failure(TestError())).asSingle(queue: .main)
        let recording = recordingPromise()

        single.subscribeVoid(recording.promise)

        waitForExpectations(timeout: timeout)
        XCTAssertEqual(recording.rejected.count, 1)
        XCTAssertEqual(recording.rejected.first?.code, ErrorCode.prismNativeError.rawValue)
        XCTAssertTrue(recording.resolved.isEmpty)
    }
}
