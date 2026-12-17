import Foundation
import TealiumPrism

extension Single {
    /// Subscribes to this `SingleResult`, resolving `promise` with the JSON string of the emitted
    /// `DataInputConvertible` value on success, or rejecting it with the error on failure.
    /// Delegates to [`Single.subscribe(_:converter:)`](doc:Single/subscribe(_:converter:)) with
    /// `DataItem(converting:)`.
    public func subscribe<T: DataInputConvertible, E: Error>(
        _ promise: ReactPromise
    ) where Element == Result<T, E> {
        subscribe(promise, converter: { DataItem(converting: $0) })
    }

    /// Subscribes to this `SingleResult`, converting the emitted value to a `DataItem` via
    /// `converter` and resolving `promise` with its JSON string on success, or rejecting it with
    /// the error on failure. Delegates to
    /// [`Single.subscribeNullable(_:converter:)`](doc:Single/subscribeNullable(_:converter:));
    /// a non-optional converter never hits its `nil` branch.
    ///
    /// The subscription is a one-shot: it completes on first emission and the SDK retains it
    /// internally until then, so we don't retain the returned `Disposable`.
    public func subscribe<T, E: Error>(
        _ promise: ReactPromise,
        converter: @escaping (T) -> DataItem
    ) where Element == Result<T, E> {
        subscribeNullable(promise, converter: converter)
    }

    /// Subscribes to this `SingleResult` for a payload-less result (the SDK's `Void`), resolving
    /// `promise` with no value (a JS `null`) on success or rejecting it with the error on failure.
    /// Delegates to [`Single.subscribeNullable(_:converter:)`](doc:Single/subscribeNullable(_:converter:))
    /// with a converter that always yields no `DataItem`.
    public func subscribeVoid<T, E: Error>(
        _ promise: ReactPromise
    ) where Element == Result<T, E> {
        subscribeNullable(promise, converter: { _ in nil })
    }

    /// Subscribes to this `SingleResult`, converting the emitted value to a `DataItem` via
    /// `converter`. Resolves `promise` with no value (a JS `null`) when `converter` returns `nil`,
    /// and with the `DataItem`'s JSON string otherwise, or rejects `promise` with the error on
    /// failure.
    ///
    /// Used for lookups where "absent" has to stay distinguishable from a stored JSON `null`,
    /// which arrives as the JSON string `"null"`.
    public func subscribeNullable<T, E: Error>(
        _ promise: ReactPromise,
        converter: @escaping (T) -> DataItem?
    ) where Element == Result<T, E> {
        var emitted = false
        subscribe(
            { result in
                emitted = true
                switch result {
                case .success(let value):
                    do {
                        promise.resolve(try converter(value)?.serialize())
                    } catch {
                        // Should never happen if the DataItem contains only json encodable values.
                        promise.reject(.dataParseError, error: error)
                    }
                case .failure(let error):
                    promise.reject(.prismNativeError, error: error)
                }
            },
            onComplete: {
                if !emitted {
                    promise.reject(.tealiumCancelled, message: "Single completed without emitting a value")
                }
            }
        )
    }
}
