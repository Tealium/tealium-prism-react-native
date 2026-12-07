import XCTest
@testable import TealiumPrismReactNative

/// Unit tests for the adapter from RN's `resolve`/`reject` blocks to the bridge's completion.
final class ReactPromiseTests: XCTestCase {

    private struct TestError: Error {}

    func test_completion_with_result_resolves_with_result_and_does_not_reject() {
        var resolved: [Any?] = []
        var rejectCount = 0
        let completion = ReactPromise.completion(
            resolve: { resolved.append($0) },
            reject: { _, _, _ in rejectCount += 1 }
        )

        completion("{\"key\":1}", nil)

        XCTAssertEqual(resolved.count, 1)
        XCTAssertEqual(resolved.first as? String, "{\"key\":1}")
        XCTAssertEqual(rejectCount, 0)
    }

    func test_completion_with_nil_result_resolves_with_NSNull() {
        var resolved: [Any?] = []
        let completion = ReactPromise.completion(
            resolve: { resolved.append($0) },
            reject: { _, _, _ in XCTFail("A completion without a rejection should not reject") }
        )

        completion(nil, nil)

        XCTAssertEqual(resolved.count, 1)
        XCTAssertTrue((resolved.first ?? nil) is NSNull)
    }

    func test_completion_with_rejection_rejects_with_code_message_and_error() {
        var rejected: [(code: String?, message: String?, error: Error?)] = []
        let completion = ReactPromise.completion(
            resolve: { _ in XCTFail("A completion with a rejection should not resolve") },
            reject: { rejected.append((code: $0, message: $1, error: $2)) }
        )

        completion(nil, PromiseRejection(code: .prismNativeError, message: "boom", error: TestError()))

        guard let rejection = rejected.first, rejected.count == 1 else {
            XCTFail("Expected exactly one rejection, got \(rejected.count)")
            return
        }
        XCTAssertEqual(rejection.code, ErrorCode.prismNativeError.rawValue)
        XCTAssertEqual(rejection.message, "boom")
        XCTAssertTrue(rejection.error is TestError)
    }

    func test_completion_with_result_and_rejection_rejects() {
        var rejectCount = 0
        let completion = ReactPromise.completion(
            resolve: { _ in XCTFail("A rejection should take precedence over a result") },
            reject: { _, _, _ in rejectCount += 1 }
        )

        completion("ignored", PromiseRejection(code: .dataParseError, message: "bad data"))

        XCTAssertEqual(rejectCount, 1)
    }
}
