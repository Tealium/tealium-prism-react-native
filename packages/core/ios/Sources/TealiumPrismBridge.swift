import Foundation
import TealiumPrism

@objc(TealiumPrismBridge)
public final class TealiumPrismBridge: NSObject {

    /// Converts a JSON string inbound through the Prism SDK's DataItem
    /// representation and back out as a JSON string, exercising the full
    /// conversion path without any side effects.
    ///
    /// Accepts a JSON string rather than a native type so that JS `null`
    /// values survive the TurboModule bridge: the Prism SDK's
    /// `DataItem(jsonString:)` maps JSON null to `NSNull`, whereas the
    /// TurboModule bridge drops nil-valued keys from plain objects before the
    /// method body runs.
    @objc public static func echoJsonValue(
        _ jsonString: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        do {
            let dataItem = try DataItem(jsonString: jsonString)
            promise.resolve(try dataItem.serialize())
        } catch {
            promise.reject(.prismNativeError, error: error)
        }
    }

    @objc public static func createInstance(
        account: String,
        profile: String,
        environment: String,
        settingsFile: String?,
        settingsUrl: String?,
        logLevel: String?
    ) -> String {
        let forcingSettingsBlock: ((CoreSettingsBuilder) -> CoreSettingsBuilder)? = logLevel.flatMap { level in
            LogLevel.Minimum(from: level).map { minLevel in
                { builder in builder.setMinLogLevel(minLevel) }
            }
        }

        let config = TealiumConfig(
            account: account,
            profile: profile,
            environment: environment,
            settingsFile: settingsFile,
            settingsUrl: settingsUrl,
            forcingSettings: forcingSettingsBlock
        )

        // The SDK reuses the existing instance (and logs a warning) for a duplicate key.
        // TealiumInstanceManager retains the instance until it is shut down, so we hold
        // no reference of our own.
        _ = Tealium.create(config: config)
        return config.key
    }

    @objc public static func track(
        instanceId: String,
        name: String,
        type: String,
        dataJson: String?,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            let dispatchType: DispatchType = (type == "view") ? .view : .event

            let data: DataObject
            do {
                data = try dataJson.map { try DataObject(jsonString: $0) } ?? [:]
            } catch {
                promise.reject(.dataParseError, message: "Failed to parse data JSON")
                return
            }

            instance.track(name, type: dispatchType, data: data)
                .subscribe(promise, converter: trackResultAsDataItem)
        }
    }

    /// Asks the SDK to send queued events now, bypassing flushable barriers. flushEventQueue emits
    /// `Void` once the request is accepted, not once events are sent; the promise resolves with no
    /// value.
    @objc public static func flushEventQueue(
        instanceId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            instance.flushEventQueue().subscribeVoid(promise)
        }
    }

    /// Joins the trace `id` on the instance, adding the id to every subsequent dispatch until
    /// `leaveTrace` is called or the session expires. Trace.join emits `Void`; the promise
    /// resolves with no value.
    @objc public static func joinTrace(
        instanceId: String,
        id: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            instance.trace.join(id: id).subscribeVoid(promise)
        }
    }

    /// Leaves the current trace on the instance. A no-op natively if no trace is joined. Trace.leave
    /// emits `Void`; the promise resolves with no value.
    @objc public static func leaveTrace(
        instanceId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            instance.trace.leave().subscribeVoid(promise)
        }
    }

    /// Forces the end of the current visit, dispatching a kill-session event. Resolves with the
    /// JSON `TrackResult` of that dispatch (via `trackResultAsDataItem`) and fails natively when
    /// no trace is joined.
    @objc public static func forceEndOfVisit(
        instanceId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            instance.trace.forceEndOfVisit().subscribe(promise, converter: trackResultAsDataItem)
        }
    }

    /// Resolves the current visitor ID. Delegates to the Prism SDK's `VisitorIdManager`, backed by
    /// the `VisitorId` module — enabled by default, but settings can disable it, in which case the
    /// SDK fails the call and this rejects with `PRISM_NATIVE_ERROR`. Resolves with the ID as a
    /// JSON-encoded string, like every other promise-returning method.
    @objc public static func getVisitorId(
        instanceId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            instance.visitorId.current().subscribe(promise, converter: visitorIdAsDataItem)
        }
    }

    /// Generates a new anonymous visitor ID and resolves with it. Delegates to the Prism SDK's
    /// [`VisitorIdManager.regenerate()`](doc:VisitorIdManager/regenerate()); same `VisitorId`-module
    /// gating and JSON-encoded result as
    /// [`TealiumPrismBridge.getVisitorId(instanceId:resolve:reject:)`](doc:TealiumPrismBridge/getVisitorId(instanceId:resolve:reject:)).
    @objc public static func regenerateVisitorId(
        instanceId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            instance.visitorId.regenerate().subscribe(promise, converter: visitorIdAsDataItem)
        }
    }

    /// Erases every locally stored identity association, then generates a new visitor ID and
    /// resolves with it. Delegates to the Prism SDK's
    /// [`VisitorIdManager.eraseLocalHistory()`](doc:VisitorIdManager/eraseLocalHistory()); same
    /// `VisitorId`-module gating and JSON-encoded result as
    /// [`TealiumPrismBridge.getVisitorId(instanceId:resolve:reject:)`](doc:TealiumPrismBridge/getVisitorId(instanceId:resolve:reject:)).
    @objc public static func eraseVisitorIdLocalHistory(
        instanceId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            instance.visitorId.eraseLocalHistory().subscribe(promise, converter: visitorIdAsDataItem)
        }
    }

    /// Wraps a visitor ID `String` as a `DataItem` so it resolves JSON-encoded, like every other
    /// promise-returning method.
    private static func visitorIdAsDataItem(_ visitorId: String) -> DataItem {
        DataItem(value: visitorId)
    }

    /// Converts a `TrackResult` into the JSON-serializable `DataItem` shape shared with `track`:
    /// `status` (accepted/dropped), `info`, and the dispatch `payload`.
    private static func trackResultAsDataItem(_ result: TrackResult) -> DataItem {
        let payload: DataObject = [
            "status": result.status == .accepted ? "accepted" : "dropped",
            "info": result.info,
            "payload": result.dispatch.payload
        ]
        return DataItem(converting: payload)
    }

    // MARK: - DataLayer

    /// Stores every key/value pair of the JSON object `dataJson` in the data layer.
    ///
    /// `expiryEncoded` carries the JS-encoded expiry (see
    /// [`DataLayerConversions.expiry(fromEncoded:)`](doc:DataLayerConversions/expiry(fromEncoded:)));
    /// `nil` selects the SDK's no-expiry overload, which stores forever. The Prism SDK's
    /// [`DataLayer.putAll(dataObject:)`](doc:DataLayer/putAll(dataObject:)) emits `Void`; the promise
    /// resolves with no value.
    @objc public static func dataLayerPutAll(
        instanceId: String,
        dataJson: String,
        expiryEncoded: NSNumber?,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            let data: DataObject
            do {
                data = try DataObject(jsonString: dataJson)
            } catch {
                promise.reject(.dataParseError, message: "Failed to parse data JSON")
                return
            }

            let pendingPut: SingleResult<Void, ModuleError<Error>>
            if let expiry = DataLayerConversions.expiry(fromEncoded: expiryEncoded) {
                pendingPut = instance.dataLayer.putAll(dataObject: data, expiry: expiry)
            } else {
                pendingPut = instance.dataLayer.putAll(dataObject: data)
            }
            pendingPut.subscribeVoid(promise)
        }
    }

    /// Stores the single JSON value `valueJson` under `key`.
    ///
    /// `expiryEncoded` uses the same encoding as
    /// [`TealiumPrismBridge.dataLayerPutAll(instanceId:dataJson:expiryEncoded:resolve:reject:)`](doc:TealiumPrismBridge/dataLayerPutAll(instanceId:dataJson:expiryEncoded:resolve:reject:)).
    /// The parsed `DataItem` is handed to the SDK's `put(key:converting:)` overloads, since
    /// `DataItem` is `DataInputConvertible`.
    @objc public static func dataLayerPutValue(
        instanceId: String,
        key: String,
        valueJson: String,
        expiryEncoded: NSNumber?,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            let value: DataItem
            do {
                value = try DataItem(jsonString: valueJson)
            } catch {
                promise.reject(.dataParseError, message: "Failed to parse value JSON", error: error)
                return
            }

            let pendingPut: SingleResult<Void, ModuleError<Error>>
            if let expiry = DataLayerConversions.expiry(fromEncoded: expiryEncoded) {
                pendingPut = instance.dataLayer.put(key: key, converting: value, expiry: expiry)
            } else {
                pendingPut = instance.dataLayer.put(key: key, converting: value)
            }
            pendingPut.subscribeVoid(promise)
        }
    }

    /// Reads the value stored under `key`.
    ///
    /// The SDK returns `nil` only for an absent key, so the promise resolves with no value — a JS
    /// `null` — while a stored JSON `null` resolves with the string `"null"`.
    @objc public static func dataLayerGet(
        instanceId: String,
        key: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            instance.dataLayer.getDataItem(key: key).subscribeNullable(promise) { $0 }
        }
    }

    /// Reads every stored key/value pair, resolving with the whole `DataObject` as one JSON object.
    @objc public static func dataLayerGetAll(
        instanceId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            instance.dataLayer.getAll().subscribe(promise)
        }
    }

    /// Removes every key in `keys`.
    ///
    /// `keys` arrives as `[Any]` because it crosses the TurboModule bridge as an untyped
    /// `NSArray`; JS callers that bypass the TS types could pass non-string elements, so the
    /// cast to `[String]` is validated here rather than force-cast.
    ///
    /// `remove` emits `Void`; the promise resolves with no value.
    @objc public static func dataLayerRemove(
        instanceId: String,
        keys: [Any],
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            guard let keys = keys as? [String] else {
                promise.reject(.dataParseError, message: "Expected keys to be an array of strings")
                return
            }
            instance.dataLayer.remove(keys: keys).subscribeVoid(promise)
        }
    }

    /// Clears the whole data layer. `clear` emits `Void`; the promise resolves with no value.
    @objc public static func dataLayerClear(
        instanceId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        let promise = ReactPromise(resolve: resolve, reject: reject)
        TealiumInstanceManager.shared.withInstance(instanceId, promise: promise) { instance in
            instance.dataLayer.clear().subscribeVoid(promise)
        }
    }

    @objc public static func shutdown(
        instanceId: String,
        resolve: @escaping (Any?) -> Void,
        reject: @escaping (String?, String?, Error?) -> Void
    ) {
        TealiumInstanceManager.shared.shutdown(instanceId)
        ReactPromise(resolve: resolve, reject: reject).resolve(nil)
    }
}
