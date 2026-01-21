import AppKit
import ApplicationServices

final class ClipboardService {

    init() {}

    /// Copy text to the system clipboard
    func copy(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }

    /// Simulate Cmd+V paste action
    func paste() {
        // Small delay to ensure clipboard is ready
        usleep(50_000)  // 50ms

        // Create Cmd+V key event
        let source = CGEventSource(stateID: .hidSystemState)

        // Key down
        guard let keyDown = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(0x09), keyDown: true) else {
            return
        }
        keyDown.flags = .maskCommand

        // Key up
        guard let keyUp = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(0x09), keyDown: false) else {
            return
        }
        keyUp.flags = .maskCommand

        // Post events using cgAnnotatedSessionEventTap (works better across apps including browsers)
        keyDown.post(tap: .cgAnnotatedSessionEventTap)
        usleep(10_000)  // 10ms delay between key down and up
        keyUp.post(tap: .cgAnnotatedSessionEventTap)
    }

    /// Check if the currently focused element is a text input field
    func isFocusedOnTextInput() -> Bool {
        let systemWide = AXUIElementCreateSystemWide()

        var focusedElement: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(
            systemWide,
            kAXFocusedUIElementAttribute as CFString,
            &focusedElement
        )

        guard result == .success, let element = focusedElement else {
            return false
        }

        let axElement = element as! AXUIElement

        // Get the role of the focused element
        var role: CFTypeRef?
        let roleResult = AXUIElementCopyAttributeValue(
            axElement,
            kAXRoleAttribute as CFString,
            &role
        )

        let roleString = (roleResult == .success) ? (role as? String) ?? "" : ""

        // Check if it's a known text input role (native macOS controls)
        let textInputRoles: Set<String> = [
            kAXTextFieldRole as String,
            kAXTextAreaRole as String,
            kAXComboBoxRole as String,
            "AXSearchField"
        ]

        if textInputRoles.contains(roleString) {
            return true
        }

        // For browser inputs: check if the element's value attribute is settable
        // This catches web text inputs that may have different roles
        var isSettable: DarwinBoolean = false
        let settableResult = AXUIElementIsAttributeSettable(
            axElement,
            kAXValueAttribute as CFString,
            &isSettable
        )

        if settableResult == .success && isSettable.boolValue {
            // Verify it's actually a text-like input by checking for text-related attributes
            // Elements with settable values AND selected text support are text inputs
            var selectedText: CFTypeRef?
            let hasSelectedText = AXUIElementCopyAttributeValue(
                axElement,
                kAXSelectedTextAttribute as CFString,
                &selectedText
            ) == .success

            if hasSelectedText {
                return true
            }

            // Also check role description for browser inputs
            var roleDesc: CFTypeRef?
            let roleDescResult = AXUIElementCopyAttributeValue(
                axElement,
                kAXRoleDescriptionAttribute as CFString,
                &roleDesc
            )

            if roleDescResult == .success, let desc = roleDesc as? String {
                let textDescriptions = ["text field", "text entry", "text area", "search field", "editable text", "edit text"]
                let lowerDesc = desc.lowercased()
                if textDescriptions.contains(where: { lowerDesc.contains($0) }) {
                    return true
                }
            }
        }

        return false
    }
}
