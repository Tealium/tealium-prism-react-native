import XCTest
@testable import TealiumPrismReactNative

/// Unit tests for how `PromiseRejection` derives the message it passes to RN's `reject`.
final class PromiseRejectionTests: XCTestCase {

    private struct DescribedError: LocalizedError {
        var errorDescription: String? { "described failure" }
    }

    private struct UndescribedError: LocalizedError {}

    /// Mirrors the Prism SDK's error enums: an associated value, and a `localizedDescription`
    /// that isn't provided through `LocalizedError`.
    private enum PlainError: Error {
        case non200Status(Int)
    }

    func test_init_with_localized_error_uses_error_description() {
        let rejection = PromiseRejection(code: .prismNativeError, error: DescribedError())

        XCTAssertEqual(rejection.code, ErrorCode.prismNativeError.rawValue)
        XCTAssertEqual(rejection.message, "described failure")
        XCTAssertTrue(rejection.error is DescribedError)
    }

    func test_init_with_plain_error_uses_string_describing_error() {
        let error = PlainError.non200Status(404)

        let rejection = PromiseRejection(code: .prismNativeError, error: error)

        XCTAssertEqual(rejection.message, String(describing: error))
        XCTAssertTrue(rejection.message.contains("non200Status(404)"))
    }

    func test_init_with_localized_error_without_description_uses_string_describing_error() {
        let error = UndescribedError()

        let rejection = PromiseRejection(code: .prismNativeError, error: error)

        XCTAssertEqual(rejection.message, String(describing: error))
    }

    func test_init_with_message_keeps_message_and_has_no_error() {
        let rejection = PromiseRejection(code: .instanceNotFound, message: "No instance")

        XCTAssertEqual(rejection.code, ErrorCode.instanceNotFound.rawValue)
        XCTAssertEqual(rejection.message, "No instance")
        XCTAssertNil(rejection.error)
    }
}
