import Foundation
import TealiumPrism

extension TealiumInstanceManager {
    /// Looks up the `Tealium` instance identified by `key` and invokes `found` with it once
    /// resolved. If no instance exists for `key`, rejects `promise` with `INSTANCE_NOT_FOUND`
    /// instead of invoking `found`.
    public func withInstance(
        _ key: String,
        promise: ReactPromise,
        found: @escaping (Tealium) -> Void
    ) {
        get(key) { instance in
            guard let instance else {
                promise.reject(.instanceNotFound, message: "No Tealium instance with key '\(key)'")
                return
            }
            found(instance)
        }
    }
}
