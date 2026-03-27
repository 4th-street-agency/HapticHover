import Cocoa
import ApplicationServices

/// Monitors the mouse position and queries the macOS Accessibility API
/// to determine what UI element is under the cursor.
final class AccessibilityMonitor {

    /// Roles that are inherently clickable/interactive
    private static let clickableRoles: Set<String> = [
        kAXButtonRole,
        kAXCheckBoxRole,
        kAXRadioButtonRole,
        kAXPopUpButtonRole,
        kAXMenuButtonRole,
        kAXMenuItemRole,
        "AXLink",
        kAXTabGroupRole,
        kAXSliderRole,
        kAXIncrementorRole,
        kAXColorWellRole,
        kAXComboBoxRole,
        kAXDisclosureTriangleRole,
        kAXTextFieldRole,
        kAXTextAreaRole,
        kAXMenuBarItemRole,
    ]

    /// Subroles that indicate clickability
    private static let clickableSubroles: Set<String> = [
        kAXCloseButtonSubrole,
        kAXMinimizeButtonSubrole,
        kAXZoomButtonSubrole,
        kAXFullScreenButtonSubrole,
        kAXToggleSubrole,
        kAXSwitchSubrole,
    ]

    /// Role descriptions that suggest clickability (browser elements often use these)
    private static let clickableDescriptions: Set<String> = [
        "link", "button", "tab", "toggle", "switch",
        "menu item", "checkbox", "radio button",
    ]

    /// Max parents to walk up when checking for a clickable ancestor
    private static let maxAncestorDepth = 5

    /// Check if Accessibility permissions are granted
    static func checkPermissions() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }

    /// Returns true if the element at the given screen position (or any of its
    /// ancestors up to `maxAncestorDepth`) is a clickable/interactive element.
    func isClickableAt(point: CGPoint) -> Bool {
        let systemWide = AXUIElementCreateSystemWide()

        var element: AXUIElement?
        let result = AXUIElementCopyElementAtPosition(systemWide, Float(point.x), Float(point.y), &element)

        guard result == .success, let el = element else {
            return false
        }

        // Check the element itself, then walk up the tree
        var current: AXUIElement? = el
        for _ in 0..<Self.maxAncestorDepth {
            guard let node = current else { break }

            if Self.isNodeClickable(node) {
                return true
            }

            // Walk to parent
            var parent: AnyObject?
            let parentResult = AXUIElementCopyAttributeValue(node, kAXParentAttribute as CFString, &parent)
            if parentResult == .success {
                current = (parent as! AXUIElement)
            } else {
                break
            }
        }

        return false
    }

    /// Check a single AX node for clickability using multiple signals
    private static func isNodeClickable(_ element: AXUIElement) -> Bool {
        let role = attr(element, kAXRoleAttribute) as? String ?? ""
        let subrole = attr(element, kAXSubroleAttribute) as? String

        // 1. Direct role match
        if clickableRoles.contains(role) {
            return true
        }

        // 2. Subrole match
        if let sub = subrole, clickableSubroles.contains(sub) {
            return true
        }

        // 3. Check AXRoleDescription (catches browser-rendered elements)
        if let desc = attr(element, kAXRoleDescriptionAttribute) as? String {
            let lower = desc.lowercased()
            if clickableDescriptions.contains(lower) {
                return true
            }
        }

        // 4. Has a Press or ShowMenu action
        var actions: CFArray?
        AXUIElementCopyActionNames(element, &actions)
        if let actionList = actions as? [String] {
            if actionList.contains(kAXPressAction) || actionList.contains(kAXShowMenuAction) {
                return true
            }
        }

        // 5. Has a URL attribute (web links)
        if attr(element, kAXURLAttribute) != nil {
            return true
        }

        // 6. AXGroup or AXCell with a Press action (already covered by #4, but
        //    explicitly check "AXWebArea" children that are interactive)
        if role == "AXGroup" || role == "AXCell" {
            // These are only clickable if they have a press action (handled above)
        }

        return false
    }

    private static func attr(_ element: AXUIElement, _ name: String) -> AnyObject? {
        var value: AnyObject?
        AXUIElementCopyAttributeValue(element, name as CFString, &value)
        return value
    }
}
