package com.tealium.prism.reactnative.contextapi

import com.tealium.prism.contextapi.EngineResponse
import com.tealium.prism.core.api.data.DataObject
import org.junit.Assert.assertEquals
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * Unit tests for the bridge's `EngineResponse` -> JSON conversion. Each test compares the JSON the
 * bridge sends to JS with the expected JSON, both parsed, so key order doesn't matter. Robolectric
 * provides the Android `org.json` implementation that Prism's `DataItem.toString()` relies on.
 *
 * The SDK level is pinned because this module's `targetSdkVersion` (36) is newer than the highest
 * level Robolectric 4.13 ships images for.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class EngineResponseConversionsTest {

    @Test
    fun test_engineResponseAsDataItem_with_every_field_includes_every_field() {
        val response = EngineResponse(
            audiences = listOf("audience_1", "audience_2"),
            badges = listOf("badge_1"),
            flags = mapOf("is_member" to true, "opted_out" to false),
            dates = mapOf("first_visit" to 1_700_000_000_000L),
            metrics = mapOf("lifetime_value" to 12.5),
            properties = mapOf("favorite_color" to "blue")
        )

        assertJson(
            """
            {
              "audiences": ["audience_1", "audience_2"],
              "badges": ["badge_1"],
              "flags": {"is_member": true, "opted_out": false},
              "dates": {"first_visit": 1700000000000},
              "metrics": {"lifetime_value": 12.5},
              "properties": {"favorite_color": "blue"}
            }
            """,
            response
        )
    }

    @Test
    fun test_engineResponseAsDataItem_with_absent_fields_omits_them() {
        assertJson("{}", EngineResponse())
    }

    @Test
    fun test_engineResponseAsDataItem_with_some_fields_absent_omits_only_those() {
        val response = EngineResponse(audiences = listOf("audience_1"), metrics = mapOf("visits" to 3.5))

        assertJson("""{"audiences": ["audience_1"], "metrics": {"visits": 3.5}}""", response)
    }

    @Test
    fun test_engineResponseAsDataItem_with_empty_collections_keeps_them() {
        val response = EngineResponse(
            audiences = emptyList(),
            badges = emptyList(),
            flags = emptyMap(),
            dates = emptyMap(),
            metrics = emptyMap(),
            properties = emptyMap()
        )

        assertJson(
            """
            {
              "audiences": [],
              "badges": [],
              "flags": {},
              "dates": {},
              "metrics": {},
              "properties": {}
            }
            """,
            response
        )
    }

    @Test
    fun test_engineResponseAsDataItem_with_dates_field_encodes_its_long_values_exactly() {
        // The SDK's `dates` values are already epoch milliseconds; the bridge passes them through.
        val json = engineResponseAsDataItem(
            EngineResponse(dates = mapOf("last_visit" to 1_712_345_678_901L))
        ).toString()

        assertEquals("""{"dates":{"last_visit":1712345678901}}""", json)
    }

    private fun assertJson(expected: String, response: EngineResponse) {
        val actual = engineResponseAsDataItem(response).toString()

        assertEquals(DataObject.fromString(expected), DataObject.fromString(actual))
    }
}
