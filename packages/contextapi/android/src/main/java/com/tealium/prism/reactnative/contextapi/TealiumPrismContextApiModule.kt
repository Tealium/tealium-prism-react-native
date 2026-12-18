package com.tealium.prism.reactnative.contextapi

import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.tealium.prism.contextapi.ContextApi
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
     * Fetches the engine response of [engineId] for the instance [instanceId] and resolves
     * [promise] with it as a JSON string. Rejects with `INSTANCE_NOT_FOUND`, from the core
     * bridge's `withInstance`, when there is no such instance.
     */
    override fun fetchEngineResponse(instanceId: String, engineId: String, promise: Promise) {
        Tealium.withInstance(instanceId, promise) { instance ->
            fetchEngineResponse(instance.contextApi, engineId, promise)
        }
    }

    /**
     * Fetches the engine response of [engineId] from [contextApi] and resolves [promise] with it
     * as a JSON string.
     *
     * Every failure the Prism SDK reports (module or VisitorId not enabled, module or instance
     * shut down, empty engine ID, configuration, network) rejects with `PRISM_NATIVE_ERROR` and
     * the SDK exception's message, or its `toString()` when it has none, via the core bridge's
     * `subscribe` adapter.
     */
    internal fun fetchEngineResponse(contextApi: ContextApi, engineId: String, promise: Promise) {
        contextApi.fetchEngineResponse(engineId).subscribe(promise, ::engineResponseAsDataItem)
    }
}
