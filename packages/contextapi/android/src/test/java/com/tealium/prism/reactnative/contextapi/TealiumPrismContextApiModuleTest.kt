package com.tealium.prism.reactnative.contextapi

import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.bridge.WritableMap
import com.tealium.prism.reactnative.ErrorCode
import io.mockk.mockk
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * Unit tests for the Context API TurboModule.
 *
 * The SDK level is pinned because this module's `targetSdkVersion` (36) is newer than the highest
 * level Robolectric 4.13 ships images for.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class TealiumPrismContextApiModuleTest {

    private val module =
        TealiumPrismContextApiModule(mockk<ReactApplicationContext>(relaxed = true))

    @Test
    fun test_fetchEngineResponse_with_unknown_instance_rejects_with_instance_not_found() {
        val promise = RecordingPromise()

        module.fetchEngineResponse("missing-instance", "engine-id", promise)

        // The SDK's instance manager completes the lookup on its own thread.
        assertTrue("The promise was not settled in time", promise.await())
        assertEquals(ErrorCode.INSTANCE_NOT_FOUND, promise.rejectedCode)
        assertEquals("No Tealium instance with key 'missing-instance'", promise.rejectedMessage)
        assertFalse(promise.resolved)
    }

    /**
     * A [Promise] that records the latest resolve or reject and lets the test wait for the first,
     * without React Native's `PromiseImpl`, which builds a native `WritableMap` on reject.
     */
    private class RecordingPromise : Promise {
        private val settled = CountDownLatch(1)
        @Volatile var resolved = false
        @Volatile var rejectedCode: String? = null
        @Volatile var rejectedMessage: String? = null

        fun await(): Boolean = settled.await(5, TimeUnit.SECONDS)

        override fun resolve(value: Any?) {
            resolved = true
            settled.countDown()
        }

        override fun reject(code: String?, message: String?) = record(code, message)

        override fun reject(code: String?, throwable: Throwable?) =
            record(code, throwable?.message)

        override fun reject(code: String?, message: String?, throwable: Throwable?) =
            record(code, message)

        override fun reject(throwable: Throwable) = record(null, throwable.message)

        override fun reject(throwable: Throwable, userInfo: WritableMap) =
            record(null, throwable.message)

        override fun reject(code: String?, userInfo: WritableMap) = record(code, null)

        override fun reject(code: String?, throwable: Throwable?, userInfo: WritableMap) =
            record(code, throwable?.message)

        override fun reject(code: String?, message: String?, userInfo: WritableMap) =
            record(code, message)

        override fun reject(
            code: String?,
            message: String?,
            throwable: Throwable?,
            userInfo: WritableMap?
        ) = record(code, message)

        @Deprecated("Prefer passing a module-specific error code to JS.")
        override fun reject(message: String) = record(null, message)

        private fun record(code: String?, message: String?) {
            rejectedCode = code
            rejectedMessage = message
            settled.countDown()
        }
    }
}
