import SwiftUI

/// Wraps `SwiftUI.State<Value>` without invoking the `SwiftUIMacros.StateMacro` plugin,
/// allowing clean compilation under macOS Command Line Tools as well as Xcode.
@propertyWrapper
public struct LocalState<Value>: DynamicProperty {
    private var storage: SwiftUI.State<Value>

    public init(wrappedValue: Value) {
        self.storage = SwiftUI.State(wrappedValue: wrappedValue)
    }

    public var wrappedValue: Value {
        get { storage.wrappedValue }
        nonmutating set { storage.wrappedValue = newValue }
    }

    public var projectedValue: Binding<Value> {
        storage.projectedValue
    }
}
