package com.tealium.prism.reactnative

import com.facebook.react.bridge.Promise
import com.tealium.prism.core.api.data.DataItem
import com.tealium.prism.core.api.data.DataItemConvertible
import com.tealium.prism.core.api.pubsub.SingleResult

/**
 * Subscribes to this [SingleResult], resolving [promise] with the JSON string of the
 * emitted [DataItemConvertible] on success and rejecting it with the error on failure.
 */
fun <T : DataItemConvertible> SingleResult<T>.subscribe(promise: Promise) =
    subscribe(promise, DataItemConvertible::asDataItem)

/**
 * Subscribes to this [SingleResult], converting the emitted value to a [DataItem] via
 * [converter] and resolving [promise] with its JSON string on success, or rejecting
 * [promise] with the error on failure. Delegates to [subscribeNullable]; a non-null
 * converter never hits its `null` branch.
 */
inline fun <T> SingleResult<T>.subscribe(
    promise: Promise,
    crossinline converter: (T) -> DataItem
) = subscribeNullable(promise, converter)

/**
 * Subscribes to this [SingleResult] for a payload-less result (the SDK's `Unit`), resolving
 * [promise] with `null` on success and rejecting it with the error on failure. Delegates to
 * [subscribeNullable] with a converter that always yields `null`.
 */
fun <T> SingleResult<T>.subscribeVoid(promise: Promise) =
    subscribeNullable(promise) { null }

/**
 * Subscribes to this [SingleResult], converting the emitted value to a [DataItem] via [converter].
 * Resolves [promise] with a real `null` when [converter] returns `null` (the absent-key case of
 * `DataLayer.get`) and with the [DataItem]'s JSON string otherwise, or rejects [promise] with the
 * error on failure.
 */
inline fun <T> SingleResult<T>.subscribeNullable(
    promise: Promise,
    crossinline converter: (T) -> DataItem?
) {
    // One-shot subscription: it completes on first emission and the returned Disposable
    // deallocates on its own, so we don't retain it.
    var emitted = false
    subscribe(
        { result ->
            emitted = true
            result
                .onSuccess { value ->
                    val item = converter(value)
                    promise.resolve(item?.let(::jsonString))
                }
                .onFailure { t -> promise.reject(ErrorCode.PRISM_NATIVE_ERROR, t.rejectionMessage, t) }
        },
        {
            if (!emitted) {
                promise.reject(ErrorCode.TEALIUM_CANCELLED, "Single completed without emitting a value")
            }
        }
    )
}

/**
 * Message the bridge passes to React Native's `reject` for an SDK failure: the throwable's
 * `message` if it is non-empty, otherwise its `toString()`.
 *
 * Some Prism SDK exceptions carry their details only in `toString()`, such as
 * `NetworkException.Non200Exception`, which has no message and prints `Non200Exception(404)`;
 * the SDK logs network results the same way. Without the fallback, React Native's `PromiseImpl`
 * would substitute the bare class name.
 */
@PublishedApi
internal val Throwable.rejectionMessage: String
    get() = message?.takeIf { it.isNotEmpty() } ?: toString()
