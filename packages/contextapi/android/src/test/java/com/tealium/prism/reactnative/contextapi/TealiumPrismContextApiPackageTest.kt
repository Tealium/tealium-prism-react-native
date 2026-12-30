package com.tealium.prism.reactnative.contextapi

import com.facebook.react.bridge.ReactApplicationContext
import io.mockk.mockk
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * Unit tests for the autolinking entry point, which React Native asks for this package's
 * TurboModule by name.
 *
 * The SDK level is pinned because this module's `targetSdkVersion` (36) is newer than the highest
 * level Robolectric 4.13 ships images for.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class TealiumPrismContextApiPackageTest {

    private val reactContext = mockk<ReactApplicationContext>(relaxed = true)
    private val reactPackage = TealiumPrismContextApiPackage()

    @Test
    fun test_getModule_with_module_name_returns_context_api_module() {
        val module = reactPackage.getModule(TealiumPrismContextApiModule.NAME, reactContext)

        assertTrue(module is TealiumPrismContextApiModule)
    }

    @Test
    fun test_getModule_with_other_name_returns_null() {
        assertNull(reactPackage.getModule("OtherModule", reactContext))
    }

    @Test
    fun test_getReactModuleInfoProvider_reports_the_module_as_a_turbo_module() {
        val infos = reactPackage.getReactModuleInfoProvider().getReactModuleInfos()

        val info = infos[TealiumPrismContextApiModule.NAME]
        assertEquals(setOf(TealiumPrismContextApiModule.NAME), infos.keys)
        assertEquals(TealiumPrismContextApiModule::class.java.name, info?.className)
        assertEquals(true, info?.isTurboModule)
    }
}
