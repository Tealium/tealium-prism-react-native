package com.tealium.prism.reactnative.contextapi

import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.tealium.prism.contextapi.contextApi
import com.tealium.prism.core.api.Tealium
import com.tealium.prism.reactnative.subscribe
import com.tealium.prism.reactnative.withInstance

class TealiumPrismContextApiModule(reactContext: ReactApplicationContext) :
    NativeTealiumPrismContextApiSpec(reactContext) {

    companion object {
        const val NAME = NativeTealiumPrismContextApiSpec.NAME
    }

    /**
     * Fetches the engine response of [engineId] and resolves [promise] with it as a JSON string.
     * Every failure the Prism SDK reports (module or VisitorId not enabled, module shut down
     * mid-request, empty engine ID, configuration, network) rejects with `PRISM_NATIVE_ERROR` and
     * the SDK's own message, via the core bridge's `subscribe` adapter.
     */
    override fun fetchEngineResponse(instanceId: String, engineId: String, promise: Promise) {
        Tealium.withInstance(instanceId, promise) { instance ->
            instance.contextApi.fetchEngineResponse(engineId)
                .subscribe(promise, ::engineResponseAsDataItem)
        }
    }
}
