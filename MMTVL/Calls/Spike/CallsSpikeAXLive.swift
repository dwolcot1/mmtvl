#if DEBUG
import AppKit
import ApplicationServices

/// M16 step 4 spike (throwaway, Debug only; deleted in step 7): the Accessibility calls behind the `facetime`
/// spike's `axdump` and `press` steps. Every element gets a 1 s messaging timeout, and a walk stops at its time
/// budget, so a hung app can't hold the main thread for long. L2: nothing here logs; callers log counts only.
struct CallsSpikeAXLive: AXTreeSource {
    static let messagingTimeout: Float = 1.0

    private let deadline: ContinuousClock.Instant

    init(budget: Duration) {
        deadline = ContinuousClock.now + budget
    }

    var isOverBudget: Bool { ContinuousClock.now >= deadline }

    // MARK: - Reading

    private static let attributes = [
        "AXRole", "AXSubrole", "AXIdentifier", "AXRoleDescription", "AXEnabled", "AXFocused", "AXPosition", "AXSize",
    ] + AXNodeInfo.textAttributes

    func info(of element: AXUIElement) -> AXNodeInfo {
        AXUIElementSetMessagingTimeout(element, Self.messagingTimeout)
        var info = AXNodeInfo()
        var values: CFArray?
        if AXUIElementCopyMultipleAttributeValues(element, Self.attributes as CFArray, [], &values) == .success,
           let array = values as? [AnyObject], array.count == Self.attributes.count {
            var byName: [String: AnyObject] = [:]
            for (name, value) in zip(Self.attributes, array) where !Self.isError(value) {
                byName[name] = value
            }
            info.role = byName["AXRole"] as? String
            info.subrole = byName["AXSubrole"] as? String
            info.identifier = byName["AXIdentifier"] as? String
            info.roleDescription = byName["AXRoleDescription"] as? String
            info.enabled = (byName["AXEnabled"] as? NSNumber)?.boolValue
            info.focused = (byName["AXFocused"] as? NSNumber)?.boolValue
            if let position = Self.point(byName["AXPosition"]), let size = Self.size(byName["AXSize"]) {
                info.frame = CGRect(origin: position, size: size)
            }
            for name in AXNodeInfo.textAttributes {
                if let value = byName[name] { info.texts[name] = Self.textValue(value) }
            }
        }
        var names: CFArray?
        if AXUIElementCopyActionNames(element, &names) == .success, let list = names as? [String] {
            info.actions = Array(list.prefix(30))
        }
        var count: CFIndex = 0
        if AXUIElementGetAttributeValueCount(element, kAXChildrenAttribute as CFString, &count) == .success {
            info.childCount = count
        }
        if info.role == kAXWindowRole {
            info.fullScreen = Self.bool(element, "AXFullScreen")
        }
        return info
    }

    func children(of element: AXUIElement, limit: Int) -> [AXUIElement] {
        var values: CFArray?
        guard AXUIElementCopyAttributeValues(element, kAXChildrenAttribute as CFString, 0, limit, &values) == .success,
              let list = values as? [AXUIElement] else { return [] }
        return list
    }

    // MARK: - App level

    static func application(pid: pid_t) -> AXUIElement {
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, messagingTimeout)
        return app
    }

    static func windows(of app: AXUIElement) -> [AXUIElement] {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXWindowsAttribute as CFString, &value) == .success,
              let list = value as? [AXUIElement] else { return [] }
        return Array(list.prefix(50))
    }

    static func hasElement(_ element: AXUIElement, _ attribute: String) -> Bool {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success, let value else {
            return false
        }
        return CFGetTypeID(value) == AXUIElementGetTypeID()
    }

    static func bool(_ element: AXUIElement, _ attribute: String) -> Bool? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return (value as? NSNumber)?.boolValue
    }

    /// The element at `path` (window index, then child indexes), or nil.
    static func element(at path: [Int], windows: [AXUIElement]) -> AXUIElement? {
        guard let first = path.first, windows.indices.contains(first) else { return nil }
        var element = windows[first]
        let reader = CallsSpikeAXLive(budget: .seconds(5))
        for index in path.dropFirst() {
            let children = reader.children(of: element, limit: index + 1)
            guard children.indices.contains(index) else { return nil }
            element = children[index]
        }
        return element
    }

    // MARK: - Values

    private static func isError(_ value: AnyObject) -> Bool {
        CFGetTypeID(value) == AXValueGetTypeID() && AXValueGetType(value as! AXValue) == .axError
    }

    private static func point(_ value: AnyObject?) -> CGPoint? {
        guard let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero
        return AXValueGetValue(value as! AXValue, .cgPoint, &point) ? point : nil
    }

    private static func size(_ value: AnyObject?) -> CGSize? {
        guard let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
        var size = CGSize.zero
        return AXValueGetValue(value as! AXValue, .cgSize, &size) ? size : nil
    }

    private static func textValue(_ value: AnyObject) -> AXTextValue {
        let type = CFGetTypeID(value)
        if type == CFStringGetTypeID(), let string = value as? String { return .string(string) }
        if type == CFBooleanGetTypeID(), let number = value as? NSNumber { return .bool(number.boolValue) }
        if type == CFNumberGetTypeID(), let number = value as? NSNumber { return .number(number.doubleValue) }
        if type == CFAttributedStringGetTypeID(), let string = value as? NSAttributedString { return .string(string.string) }
        if type == AXUIElementGetTypeID() { return .other("element") }
        if type == AXValueGetTypeID() { return .other("axValue") }
        if type == CFArrayGetTypeID() { return .other("array") }
        if type == CFURLGetTypeID() { return .other("url") }
        return .other("other")
    }
}
#endif
