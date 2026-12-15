//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License.
//

import Combine
import SwiftUI
#if os(iOS) || os(visionOS)
import UIKit
#endif // os(iOS) || os(visionOS)

/// Base class for all Fluent control tokenization.
@MainActor
open class ControlTokenSet<T: TokenSetKey>: ObservableObject {
    /// Allows us to index into this token set using square brackets.
    ///
    /// We can use square brackets to both read and write into this `TokenSet`. For example:
    /// ```
    /// let value = tokenSet[.primary]   // exercises the `get`
    /// tokenSet[.secondary] = newValue  // exercises the `set`
    /// ```
    public subscript(token: T) -> ControlTokenValue {
        get {
            if let value = overrideValue(forToken: token) {
                return value
            } else if let value = defaults?(token, self.fluentTheme) {
                return value
            } else {
                preconditionFailure()
            }
        }
        set(value) {
            setOverrideValue(value, forToken: token)
        }
    }

    /// Removes a stored override for a given token value.
    ///
    /// - Parameter token: The token value whose override should be removed.
    public func removeOverride(_ token: T) {
        valueOverrides?[token] = nil
    }

    /// Convenience method to replace all overrides with a new set of values.
    ///
    /// Any value present in `overrideTokens` will be set onto this control. All other values will be
    /// removed from this control. If overrideTokens is `nil`, then all current overrides will be removed.
    ///
    /// - Parameter overrideTokens: The set of tokens to set as custom, or `nil` to remove all overrides.
    public func replaceAllOverrides(with overrideTokens: [T: ControlTokenValue]?) {
        valueOverrides = overrideTokens
    }

    /// Convenience method to override multiple tokens from another token set.
    ///
    /// This is useful if `otherTokenSet` belongs to a parent control and `self` belongs to a child control.
    ///
    /// - Parameter otherTokenSet: The token set we will be pulling values from.
    /// - Parameter mapping: A `Dictionary` that maps our own tokens that we wish to override with
    /// their corresponding tokens in `otherTokenSet`.
    public func setOverrides<U>(from otherTokenSet: ControlTokenSet<U>, mapping: [T: U]) {
        // Make a copy so we write all the values at once
        var valueOverrideCopy = valueOverrides ?? [:]
        mapping.forEach { (thisToken, otherToken) in
            valueOverrideCopy[thisToken] = otherTokenSet.overrideValue(forToken: otherToken)
        }
        valueOverrides = valueOverrideCopy
    }

    /// Initialize the `ControlTokenSet` with an escaping callback for fetching default values.
    public init(_ defaults: @escaping (_ token: T, _ theme: FluentTheme) -> ControlTokenValue) {
        self.defaults = defaults
    }

    // Avoid a Swift 6.3.1 optimizer crash in generic isolated deinitializers.
    nonisolated deinit {
        NotificationCenter.default.removeObserver(self,
                                                  name: .didChangeTheme,
                                                  object: nil)
    }

    /// Removes all `onUpdate`-based observing. Useful if you are re-registering the same tokenSet
    /// for a new instance of a control (see `Tooltip` for an example).
    public func deregisterOnUpdate() {
        if isObservingThemeChanges {
            NotificationCenter.default.removeObserver(self,
                                                      name: .didChangeTheme,
                                                      object: nil)
            isObservingThemeChanges = false
        }
        changeSink = nil
        onUpdate = nil
        registeredControl = nil
    }

    /// Prepares this token set by installing the current `FluentTheme` if it has changed.
    ///
    /// - Parameter fluentTheme: The current `FluentTheme` for the control's environment.
    public func update(_ fluentTheme: FluentTheme) {
        if fluentTheme != self.fluentTheme {
            self.fluentTheme = fluentTheme
        }
    }

    // Internal accessor and setter functions for the override dictionary

    /// Returns the current override value for a given token, or nil if none exists.
    ///
    /// This API will check `valueOverrides` first for local overrides, and `fluentTheme.tokens(for:)`
    /// second, returning the first of those to be non-nil, or nil if both are unset.
    ///
    /// - Parameter token: The token key to fetch any existing override for.
    ///
    /// - Returns: the active override value for a given token, or nil if none exists.
    public func overrideValue(forToken token: T) -> ControlTokenValue? {
        if let value = valueOverrides?[token] {
            return value
        } else if let value = fluentTheme.tokens(for: type(of: self))?[token] {
            return value
        }
        return nil
    }

    /// Sets an override value for a given token key.
    ///
    /// - Parameter value: The value to set as an override.
    /// - Parameter token: The token key whose value should be set.
    public func setOverrideValue(_ value: ControlTokenValue?, forToken token: T) {
        if valueOverrides == nil {
            valueOverrides = [:]
        }
        valueOverrides?[token] = value
    }

    /// Registers an observing control for update calls.
    ///
    /// The `onUpdate` callback will be invoked in two cases:
    /// 1. A new override value has been set on this `ControlTokenSet`.
    /// 2. A `Notification.Name.didChangeTheme` notification was fired for either `control` or one of its superviews.
    ///
    /// Note: consecutive calls to this method will no-op; only the first invocation will be recognized. If you need to change
    /// the view requesting updates, invoke `deregisterOnUpdate()` before calling `registerOnUpdate` a second time.
    ///
    /// - Parameter control: The `UIView` instance that wishes to observe.
    /// - Parameter onUpdate: A callback to run whenever `control` should update itself.
    public func registerOnUpdate(for control: FluentThemeable, onUpdate: @escaping (() -> Void)) {
        guard self.onUpdate == nil,
              changeSink == nil,
              !isObservingThemeChanges else {
            assertionFailure("Attempting to double-register for tokenSet updates!")
            return
        }
        self.onUpdate = onUpdate
        self.registeredControl = control

        changeSink = self.objectWillChange.sink { [weak self] in
            // Values will be updated on the next run loop iteration.
            DispatchQueue.main.async {
                self?.onUpdate?()
            }
        }

        NotificationCenter.default.addObserver(self,
                                               selector: #selector(themeDidChange(_:)),
                                               name: .didChangeTheme,
                                               object: nil)
        isObservingThemeChanges = true
    }

    // Theme changes are posted synchronously from the main actor.
    @objc private func themeDidChange(_ notification: Notification) {
        guard let control = registeredControl,
              control.isApplicableThemeChange(notification)
        else {
            return
        }
        update(control.fluentTheme)
    }

    /// The current `FluentTheme` associated with this `ControlTokenSet`.
    public var fluentTheme: FluentTheme = FluentTheme.shared {
        didSet {
            guard let onUpdate else {
                return
            }
            onUpdate()
        }
    }

    /// Access to raw overrides for the `ControlTokenSet`.
    @Published private var valueOverrides: [T: ControlTokenValue]?

    /// Reference to the default value lookup function for this control.
    private var defaults: ((_ token: T, _ theme: FluentTheme) -> ControlTokenValue)?

    /// Holds the sink for any changes to the control token set.
    private var changeSink: AnyCancellable?

    private var isObservingThemeChanges: Bool = false

    private weak var registeredControl: (any FluentThemeable)?

    /// A callback to be invoked after the token set has completed updating.
    private var onUpdate: (() -> Void)?

    /// Common approach for addressing the tokens of a given control.
    public typealias Tokens = T
}

/// Union-type enumeration of all possible token values to be stored by a `ControlTokenSet`.
public enum ControlTokenValue {
    case float(() -> CGFloat)
    case color(() -> Color)
#if os(iOS) || os(visionOS)
    case uiColor(() -> UIColor)
    case uiFont(() -> UIFont)
#endif // os(iOS) || os(visionOS)
    case font(() -> Font)
    case shadowInfo(() -> ShadowInfo)

    public var float: CGFloat {
        if case .float(let float) = self {
            return float()
        } else {
            assertionFailure("Cannot convert token to CGFloat: \(self)")
            return 0.0
        }
    }

    public var color: Color {
        if case .color(let color) = self {
            return color()
        } else {
#if os(iOS) || os(visionOS)
            if case .uiColor(let uiColor) = self {
                return Color(uiColor())
            }
#endif // os(iOS) || os(visionOS)
            assertionFailure("Cannot convert token to Color: \(self)")
            return fallbackColor
        }
    }

#if os(iOS) || os(visionOS)
    public var uiColor: UIColor {
        if case .uiColor(let uiColor) = self {
            return uiColor()
        } else if case .color(let color) = self {
            return UIColor(color())
        } else {
            assertionFailure("Cannot convert token to UIColor: \(self)")
            return fallbackUIColor
        }
    }

    public var uiFont: UIFont {
        if case .uiFont(let uiFont) = self {
            return uiFont()
        } else {
            assertionFailure("Cannot convert token to FontInfo: \(self)")
            return UIFont()
        }
    }
#endif // os(iOS) || os(visionOS)

    public var font: Font {
        if case .font(let font) = self {
            return font()
        } else {
            assertionFailure("Cannot convert token to Font: \(self)")
            return .body
        }
    }

    public var shadowInfo: ShadowInfo {
        if case .shadowInfo(let shadowInfo) = self {
            return shadowInfo()
        } else {
            assertionFailure("Cannot convert token to ShadowInfo: \(self)")
            return ShadowInfo(keyColor: fallbackColor,
                              keyBlur: 10.0,
                              xKey: 10.0,
                              yKey: 10.0,
                              ambientColor: fallbackColor,
                              ambientBlur: 10.0,
                              xAmbient: 10.0,
                              yAmbient: 10.0)
        }
    }

    /// Creates a `ControlTokenValue` from any supported object type.
    ///
    /// Mapping for types of `value` and the resulting `ControlTokenValue`:
    ///
    /// | `value` instance type | `ControlTokenValue` |
    /// |---|---|
    /// | `NSNumber`¹  | `.float` |
    /// | `UIColor` | `.uiColor` |
    /// | `UIFont` | `.uiFont` |
    /// | `ShadowInfo` | `.shadowInfo` |
    /// | All other types | `nil` |
    ///
    /// ¹ Note that, because `value` must be an object type, floats must be passed as a wrapped `NSNumber`.
    ///
    /// - Parameter value: An object of one of the supported types for `ControlTokenValue`.
    init?(_ value: AnyObject) {
        switch value {
        case let number as NSNumber:
            self = .float { CGFloat(number.doubleValue) }
        case let color as Color:
            self = .color { color }
#if os(iOS) || os(visionOS)
        case let uiColor as UIColor:
            self = .uiColor { uiColor }
        case let font as UIFont:
            self = .uiFont { font }
#endif // os(iOS) || os(visionOS)
        case let font as Font:
            self = .font { font }
        case let shadowInfo as ShadowInfo:
            self = .shadowInfo { shadowInfo }
        default:
            return nil
        }
    }

    // MARK: - Helpers

#if os(iOS) || os(visionOS)
    private var fallbackUIColor: UIColor {
#if DEBUG
        // Use our global "Hot Pink" in debug builds, to help identify unintentional conversions.
        return UIColor(GlobalTokens.sharedSwiftUIColor(.hotPink, .primary))
#else
        return UIColor(GlobalTokens.neutralSwiftUIColor(.black))
#endif
    }
#endif // os(iOS) || os(visionOS)

    private var fallbackColor: Color {
#if DEBUG
        // Use our global "Hot Pink" in debug builds, to help identify unintentional conversions.
        return GlobalTokens.sharedSwiftUIColor(.hotPink, .primary)
#else
        return GlobalTokens.neutralSwiftUIColor(.black)
#endif
    }
}

#if DEBUG
extension ControlTokenValue: @MainActor CustomStringConvertible {
    /// Handy debug-only description for logging these values.
    public var description: String {
        switch self {
        case .float(let float):
            return "ControlTokenValue.float (\(float())"
        case .color(let color):
            return "ControlTokenValue.color (\(color())"
#if os(iOS) || os(visionOS)
        case .uiColor(let uiColor):
            return "ControlTokenValue.uiColor (\(uiColor())"
        case .uiFont(let uiFont):
            return "ControlTokenValue.uiFont (\(uiFont())"
#endif // os(iOS) || os(visionOS)
        case .font(let font):
            return "ControlTokenValue.font (\(font())"
        case .shadowInfo(let shadowInfo):
            return "ControlTokenValue.shadowInfo (\(shadowInfo())"
        }
    }
}
#endif // DEBUG
