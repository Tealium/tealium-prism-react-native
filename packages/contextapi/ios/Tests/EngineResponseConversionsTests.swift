import XCTest
import TealiumPrism
@testable import TealiumPrismReactNativeContextApi

/// Unit tests for the bridge's `EngineResponse` -> JSON conversion. Each test compares the JSON
/// the bridge sends to JS with the expected JSON, both parsed, so key order doesn't matter. The
/// fixtures match the Android bridge's `EngineResponseConversionsTest`, so both platforms are
/// checked against the same JSON.
final class EngineResponseConversionsTests: XCTestCase {

    func test_engineResponseAsDataItem_with_every_field_includes_every_field() throws {
        let response = EngineResponse(
            audiences: ["audience_1", "audience_2"],
            badges: ["badge_1"],
            flags: ["is_member": true, "opted_out": false],
            dates: ["first_visit": 1_700_000_000_000],
            metrics: ["lifetime_value": 12.5],
            properties: ["favorite_color": "blue"]
        )

        try assertJSON("""
            {
              "audiences": ["audience_1", "audience_2"],
              "badges": ["badge_1"],
              "flags": {"is_member": true, "opted_out": false},
              "dates": {"first_visit": 1700000000000},
              "metrics": {"lifetime_value": 12.5},
              "properties": {"favorite_color": "blue"}
            }
            """, for: response)
    }

    func test_engineResponseAsDataItem_with_absent_fields_omits_them() throws {
        try assertJSON("{}", for: EngineResponse())
    }

    func test_engineResponseAsDataItem_with_some_fields_absent_omits_only_those() throws {
        let response = EngineResponse(audiences: ["audience_1"], metrics: ["visits": 3.5])

        try assertJSON(#"{"audiences": ["audience_1"], "metrics": {"visits": 3.5}}"#, for: response)
    }

    func test_engineResponseAsDataItem_with_empty_collections_keeps_them() throws {
        let response = EngineResponse(
            audiences: [],
            badges: [],
            flags: [:],
            dates: [:],
            metrics: [:],
            properties: [:]
        )

        try assertJSON("""
            {
              "audiences": [],
              "badges": [],
              "flags": {},
              "dates": {},
              "metrics": {},
              "properties": {}
            }
            """, for: response)
    }

    func test_engineResponseAsDataItem_with_dates_field_encodes_its_int64_values_exactly() throws {
        // The SDK's `dates` values are already epoch milliseconds; the bridge passes them through.
        let response = EngineResponse(dates: ["last_visit": 1_712_345_678_901])

        let json = try TealiumPrismContextApiBridge.engineResponseAsDataItem(response).serialize()

        XCTAssertEqual(json, #"{"dates":{"last_visit":1712345678901}}"#)
    }

    private func assertJSON(
        _ expected: String,
        for response: EngineResponse,
        file: StaticString = #filePath,
        line: UInt = #line
    ) throws {
        let actual = try TealiumPrismContextApiBridge.engineResponseAsDataItem(response).serialize()

        XCTAssertEqual(
            try DataObject(jsonString: actual),
            try DataObject(jsonString: expected),
            file: file,
            line: line
        )
    }
}
