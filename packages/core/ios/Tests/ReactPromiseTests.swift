import XCTest
@testable import TealiumPrismReactNative

/// Unit tests for how `ReactPromise` settles React Native's `resolve` and `reject` blocks.
final class ReactPromiseTests: XCTestCase {

    private struct TestError: Error {}

    private struct DescribedError: LocalizedError {
        var errorDescription: String? { "described failure" }
    }

    private struct UndescribedError: LocalizedError {}

    /// Mirrors the Prism SDK's error enums: an associated value, and a `localizedDescription`
    /// that isn't provided through `LocalizedError`.
    private enum PlainError: Error {
        case non200Status(Int)
    }

    // MARK: - resolve(_:)

    func test_resolve_with_result_resolves_with_result_and_does_not_reject() {
        let recording = RecordingPromise()

        recording.promise.resolve("{\"key\":1}")

        XCTAssertEqual(recording.resolved.count, 1)
        XCTAssertEqual(recording.resolved.first as? String, "{\"key\":1}")
        XCTAssertTrue(recording.rejected.isEmpty)
    }

    func test_resolve_with_nil_resolves_with_NSNull() {
        let recording = RecordingPromise()

        recording.promise.resolve(nil)

        XCTAssertEqual(recording.resolved.count, 1)
        XCTAssertTrue(recording.resolved.first is NSNull, "resolved: \(recording.resolved)")
        XCTAssertTrue(recording.rejected.isEmpty)
    }

    // MARK: - reject(_:message:error:)

    func test_reject_with_message_and_error_rejects_with_code_message_and_error() {
        let recording = RecordingPromise()

        recording.promise.reject(.prismNativeError, message: "boom", error: TestError())

        guard let rejection = recording.rejected.first, recording.rejected.count == 1 else {
            XCTFail("Expected exactly one rejection, got \(recording.rejected.count)")
            return
        }
        XCTAssertEqual(rejection.code, ErrorCode.prismNativeError.rawValue)
        XCTAssertEqual(rejection.message, "boom")
        XCTAssertTrue(rejection.error is TestError)
        XCTAssertTrue(recording.resolved.isEmpty)
    }

    func test_reject_with_message_only_rejects_without_error() {
        let recording = RecordingPromise()

        recording.promise.reject(.instanceNotFound, message: "No instance")

        guard let rejection = recording.rejected.first, recording.rejected.count == 1 else {
            XCTFail("Expected exactly one rejection, got \(recording.rejected.count)")
            return
        }
        XCTAssertEqual(rejection.code, ErrorCode.instanceNotFound.rawValue)
        XCTAssertEqual(rejection.message, "No instance")
        XCTAssertNil(rejection.error)
    }

    // MARK: - reject(_:error:)

    func test_reject_with_localized_error_uses_error_description() {
        let recording = RecordingPromise()

        recording.promise.reject(.prismNativeError, error: DescribedError())

        guard let rejection = recording.rejected.first, recording.rejected.count == 1 else {
            XCTFail("Expected exactly one rejection, got \(recording.rejected.count)")
            return
        }
        XCTAssertEqual(rejection.code, ErrorCode.prismNativeError.rawValue)
        XCTAssertEqual(rejection.message, "described failure")
        XCTAssertTrue(rejection.error is DescribedError)
    }

    func test_reject_with_plain_error_uses_string_describing_error() {
        let recording = RecordingPromise()
        let error = PlainError.non200Status(404)

        recording.promise.reject(.prismNativeError, error: error)

        guard let message = recording.rejected.first?.message else {
            XCTFail("Expected a rejection with a message")
            return
        }
        XCTAssertEqual(message, String(describing: error))
        XCTAssertTrue(message.contains("non200Status(404)"))
    }

    func test_reject_with_localized_error_without_description_uses_string_describing_error() {
        let recording = RecordingPromise()
        let error = UndescribedError()

        recording.promise.reject(.prismNativeError, error: error)

        XCTAssertEqual(recording.rejected.first?.message, String(describing: error))
    }
}
