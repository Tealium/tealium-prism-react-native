package com.tealium.prism.reactnative.contextapi

import com.facebook.react.bridge.Promise
import com.facebook.react.bridge.ReactApplicationContext
import com.facebook.react.bridge.WritableMap
import com.tealium.prism.contextapi.ContextApi
import com.tealium.prism.contextapi.ContextApiConfigurationException
import com.tealium.prism.contextapi.EngineResponse
import com.tealium.prism.core.api.Tealium
import com.tealium.prism.core.api.misc.TealiumResult
import com.tealium.prism.core.api.modules.ModuleNotEnabledException
import com.tealium.prism.core.api.modules.ModuleShutdownException
import com.tealium.prism.core.api.network.NetworkException
import com.tealium.prism.core.api.pubsub.Disposable
import com.tealium.prism.core.api.pubsub.Disposables
import com.tealium.prism.core.api.pubsub.Observer
import com.tealium.prism.core.api.pubsub.Single
import com.tealium.prism.reactnative.ErrorCode
import io.mockk.mockk
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * Unit tests for the Context API TurboModule. The tests past the instance lookup call the module
 * with a [FakeContextApi], so each SDK failure can be emitted without a running `Tealium`.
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

    @Test
    fun test_fetchEngineResponse_passes_the_engine_id_to_the_sdk() {
        val contextApi = FakeContextApi(TealiumResult.success(EngineResponse()))

        module.fetchEngineResponse(contextApi, "engine-id", RecordingPromise())

        assertEquals(listOf("engine-id"), contextApi.requestedEngineIds)
    }

    @Test
    fun test_fetchEngineResponse_with_success_resolves_with_json_encoded_response() {
        val promise = RecordingPromise()
        val response = EngineResponse(audiences = listOf("audience_1"))

        module.fetchEngineResponse(FakeContextApi(TealiumResult.success(response)), "engine-id", promise)

        assertTrue(promise.resolved)
        assertEquals("""{"audiences":["audience_1"]}""", promise.resolvedValue)
        assertNull(promise.rejectedCode)
    }

    @Test
    fun test_fetchEngineResponse_with_module_not_enabled_rejects_with_prism_native_error() {
        assertRejectsWithSdkMessage(
            ModuleNotEnabledException("The ContextAPI module is not enabled."),
            "The ContextAPI module is not enabled."
        )
    }

    @Test
    fun test_fetchEngineResponse_with_module_shut_down_rejects_with_prism_native_error() {
        assertRejectsWithSdkMessage(
            ModuleShutdownException(ContextApi.ID),
            "Module (ContextAPI) has been shut down."
        )
    }

    @Test
    fun test_fetchEngineResponse_with_tealium_shut_down_rejects_with_prism_native_error() {
        assertRejectsWithSdkMessage(
            Tealium.TealiumShutdownException("Tealium has been shut down."),
            "Tealium has been shut down."
        )
    }

    @Test
    fun test_fetchEngineResponse_with_empty_engine_id_failure_rejects_with_prism_native_error() {
        assertRejectsWithSdkMessage(
            IllegalArgumentException("engineId must not be empty"),
            "engineId must not be empty"
        )
    }

    @Test
    fun test_fetchEngineResponse_with_configuration_failure_rejects_with_prism_native_error() {
        assertRejectsWithSdkMessage(
            ContextApiConfigurationException("No Context API region configured."),
            "No Context API region configured."
        )
    }

    @Test
    fun test_fetchEngineResponse_with_non_200_response_rejects_with_exception_toString() {
        // The SDK's Non200Exception has no message; the core bridge falls back to its toString().
        assertRejectsWithSdkMessage(NetworkException.Non200Exception(404), "Non200Exception(404)")
    }

    private fun assertRejectsWithSdkMessage(error: Exception, expectedMessage: String) {
        val promise = RecordingPromise()

        module.fetchEngineResponse(FakeContextApi(TealiumResult.failure(error)), "engine-id", promise)

        assertEquals(ErrorCode.PRISM_NATIVE_ERROR, promise.rejectedCode)
        assertEquals(expectedMessage, promise.rejectedMessage)
        assertSame(error, promise.rejectedThrowable)
        assertFalse(promise.resolved)
    }

    /** A [ContextApi] that completes every fetch with [result] and records the engine IDs. */
    private class FakeContextApi(private val result: TealiumResult<EngineResponse>) : ContextApi {
        val requestedEngineIds = mutableListOf<String>()

        override fun fetchEngineResponse(engineId: String): Single<TealiumResult<EngineResponse>> {
            requestedEngineIds.add(engineId)
            return FakeSingle(result)
        }
    }

    /** A [Single] that synchronously emits [result], then completes, on subscription. */
    private class FakeSingle<T>(private val result: T) : Single<T> {
        override fun subscribe(observer: Observer<T>): Disposable {
            observer.onNext(result)
            observer.onComplete()
            return Disposables.disposed()
        }
    }

    /**
     * A [Promise] that records the latest resolve or reject and lets the test wait for the first,
     * without React Native's `PromiseImpl`, which builds a native `WritableMap` on reject.
     */
    private class RecordingPromise : Promise {
        private val settled = CountDownLatch(1)
        @Volatile var resolved = false
        @Volatile var resolvedValue: Any? = null
        @Volatile var rejectedCode: String? = null
        @Volatile var rejectedMessage: String? = null
        @Volatile var rejectedThrowable: Throwable? = null

        fun await(): Boolean = settled.await(5, TimeUnit.SECONDS)

        override fun resolve(value: Any?) {
            resolved = true
            resolvedValue = value
            settled.countDown()
        }

        override fun reject(code: String?, message: String?) = record(code, message, null)

        override fun reject(code: String?, throwable: Throwable?) =
            record(code, throwable?.message, throwable)

        override fun reject(code: String?, message: String?, throwable: Throwable?) =
            record(code, message, throwable)

        override fun reject(throwable: Throwable) = record(null, throwable.message, throwable)

        override fun reject(throwable: Throwable, userInfo: WritableMap) =
            record(null, throwable.message, throwable)

        override fun reject(code: String?, userInfo: WritableMap) = record(code, null, null)

        override fun reject(code: String?, throwable: Throwable?, userInfo: WritableMap) =
            record(code, throwable?.message, throwable)

        override fun reject(code: String?, message: String?, userInfo: WritableMap) =
            record(code, message, null)

        override fun reject(
            code: String?,
            message: String?,
            throwable: Throwable?,
            userInfo: WritableMap?
        ) = record(code, message, throwable)

        @Deprecated("Prefer passing a module-specific error code to JS.")
        override fun reject(message: String) = record(null, message, null)

        private fun record(code: String?, message: String?, throwable: Throwable?) {
            rejectedCode = code
            rejectedMessage = message
            rejectedThrowable = throwable
            settled.countDown()
        }
    }
}
