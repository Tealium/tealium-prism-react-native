package com.tealium.prism.reactnative.contextapi

import com.tealium.prism.contextapi.EngineResponse
import com.tealium.prism.core.api.data.DataItem
import com.tealium.prism.core.api.data.DataList
import com.tealium.prism.core.api.data.DataObject

// TODO: remove function and tests when EngineResponse is DataObjectConvertible in native SDK
/**
 * Converts [response] to a [DataItem] object, omitting every field the SDK left `null`. The iOS
 * bridge omits the same fields, so both platforms produce the same JSON. The Kotlin SDK has no
 * outbound converter for [EngineResponse], so the bridge maps the six fields itself, using the
 * SDK's `DataObject` and `DataList` builders.
 */
internal fun engineResponseAsDataItem(response: EngineResponse): DataItem =
    DataObject.create {
        response.audiences?.let { put("audiences", DataList.fromStringCollection(it)) }
        response.badges?.let { put("badges", DataList.fromStringCollection(it)) }
        response.flags?.let { put("flags", DataObject.fromMapOfBooleans(it)) }
        response.dates?.let { put("dates", DataObject.fromMapOfLongs(it)) }
        response.metrics?.let { put("metrics", DataObject.fromMapOfDoubles(it)) }
        response.properties?.let { put("properties", DataObject.fromMapOfStrings(it)) }
    }.asDataItem()
