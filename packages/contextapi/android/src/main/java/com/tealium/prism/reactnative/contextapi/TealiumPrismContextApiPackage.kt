package com.tealium.prism.reactnative.contextapi

import com.facebook.react.BaseReactPackage
import com.facebook.react.bridge.NativeModule
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.module.model.ReactModuleInfo
import com.facebook.react.module.model.ReactModuleInfoProvider

/**
 * Autolinking entry point for the Prism Context API module. Registers the
 * [TealiumPrismContextApiModule] TurboModule. The `prism-context-api` AAR registers the native
 * module factory itself via its `ComponentDiscoveryService` manifest entry, so no app-side
 * wiring is required.
 */
class TealiumPrismContextApiPackage : BaseReactPackage() {
    override fun getModule(name: String, reactContext: ReactApplicationContext): NativeModule? {
        return if (name == TealiumPrismContextApiModule.NAME) {
            TealiumPrismContextApiModule(reactContext)
        } else {
            null
        }
    }

    override fun getReactModuleInfoProvider() = ReactModuleInfoProvider {
        mapOf(
            TealiumPrismContextApiModule.NAME to ReactModuleInfo(
                name = TealiumPrismContextApiModule.NAME,
                className = TealiumPrismContextApiModule::class.java.name,
                canOverrideExistingModule = false,
                needsEagerInit = false,
                isCxxModule = false,
                isTurboModule = true
            )
        )
    }
}
