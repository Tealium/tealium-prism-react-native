package com.tealium.prism.reactnative.contextapi

import com.tealium.prism.contextapi.EngineResponse
import org.json.JSONArray
import org.json.JSONObject

/**
 * Encodes [response] as a JSON object string, omitting every field the SDK left `null`. This
 * matches the iOS bridge, which encodes the SDK's `Codable` `EngineResponse`, so both platforms
 * produce the same JSON. The Kotlin SDK has no outbound converter for [EngineResponse], so the
 * bridge maps the six fields itself.
 *
 * @throws org.json.JSONException if a metric is not a finite number.
 */
internal fun engineResponseJson(response: EngineResponse): String =
    JSONObject().apply {
        response.audiences?.let { put("audiences", JSONArray(it)) }
        response.badges?.let { put("badges", JSONArray(it)) }
        response.flags?.let { put("flags", JSONObject(it)) }
        response.dates?.let { put("dates", JSONObject(it)) }
        response.metrics?.let { put("metrics", JSONObject(it)) }
        response.properties?.let { put("properties", JSONObject(it)) }
    }.toString()
