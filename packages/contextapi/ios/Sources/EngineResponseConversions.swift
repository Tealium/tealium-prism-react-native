import TealiumPrism

extension TealiumPrismContextApiBridge {
    // TODO: remove function and tests when EngineResponse is DataObjectConvertible in native SDK
    /// Converts `response` to a `DataItem` object, omitting every `nil` field. The Android bridge
    /// omits the same fields, so both platforms produce the same JSON.
    static func engineResponseAsDataItem(_ response: EngineResponse) -> DataItem {
        DataItem(converting: DataObject(compacting: [
            "audiences": response.audiences,
            "badges": response.badges,
            "flags": response.flags,
            "dates": response.dates,
            "metrics": response.metrics,
            "properties": response.properties
        ]))
    }
}
