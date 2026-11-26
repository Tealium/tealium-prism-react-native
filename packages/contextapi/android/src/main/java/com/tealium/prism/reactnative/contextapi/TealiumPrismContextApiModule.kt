package com.tealium.prism.reactnative.contextapi

import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.tealium.prism.contextapi.EngineResponse
import com.tealium.prism.contextapi.contextApi
import com.tealium.prism.core.api.Tealium

class TealiumPrismContextApiModule(reactContext: ReactApplicationContext) :
    NativeTealiumPrismContextApiSpec(reactContext) {

    companion object {
        const val NAME = NativeTealiumPrismContextApiSpec.NAME
    }

    /**
     * Fetches the engine response of [engineId] and resolves [promise] with it as a JSON string.
     * Every failure the Prism SDK reports (module or VisitorId not enabled, module shut down
     * mid-request, empty engine ID, configuration, network) rejects with `PRISM_NATIVE_ERROR` and
     * the SDK's own message.
     */
    override fun fetchEngineResponse(instanceId: String, engineId: String, promise: Promise) {
        Tealium.get(instanceId) { instance ->
            if (instance == null) {
                promise.reject(ErrorCode.INSTANCE_NOT_FOUND, "No Tealium instance with key '$instanceId'")
                return@get
            }
            // One-shot subscription: it completes on first emission and the returned Disposable
            // deallocates on its own, so we don't retain it.
            var emitted = false
            instance.contextApi.fetchEngineResponse(engineId).subscribe(
                { result ->
                    emitted = true
                    result
                        .onSuccess { response -> resolveEngineResponse(response, promise) }
                        .onFailure { t -> promise.reject(ErrorCode.PRISM_NATIVE_ERROR, t.message, t) }
                },
                {
                    if (!emitted) {
                        promise.reject(ErrorCode.TEALIUM_CANCELLED, "Single completed without emitting a value")
                    }
                }
            )
        }
    }

    private fun resolveEngineResponse(
        response: EngineResponse,
        promise: Promise
    ) {
        try {
            promise.resolve(engineResponseJson(response))
        } catch (e: Exception) {
            promise.reject(ErrorCode.DATA_PARSE_ERROR, e.message, e)
        }
    }
}
