package com.tealium.prism.reactnative.contextapi

import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.tealium.prism.core.api.Tealium
import com.tealium.prism.reactnative.ErrorCode
import com.tealium.prism.reactnative.withInstance

class TealiumPrismContextApiModule(reactContext: ReactApplicationContext) :
    NativeTealiumPrismContextApiSpec(reactContext) {

    companion object {
        const val NAME = NativeTealiumPrismContextApiSpec.NAME
    }

    /**
     * Fetches the engine response of [engineId] for the instance [instanceId]. Rejects with
     * `INSTANCE_NOT_FOUND`, from the core bridge's `withInstance`, when there is no such instance.
     */
    override fun fetchEngineResponse(instanceId: String, engineId: String, promise: Promise) {
        Tealium.withInstance(instanceId, promise) {
            // TODO: Call the SDK's Context API and resolve with the engine response.
            promise.reject(ErrorCode.PRISM_NATIVE_ERROR, "fetchEngineResponse is not implemented yet.")
        }
    }
}
