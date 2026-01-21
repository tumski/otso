import AppKit
import Carbon.HIToolbox
import HotKey

final class HotkeyService {
    private var hotKey: HotKey?

    /// Callback invoked when the hotkey is pressed
    var onHotkeyPressed: (() -> Void)?

    init() {}

    /// Register the global hotkey (Cmd+Shift+O)
    func register() {
        // Cmd+Shift+O
        hotKey = HotKey(key: .o, modifiers: [.command, .shift])

        hotKey?.keyDownHandler = { [weak self] in
            self?.onHotkeyPressed?()
        }
    }

    /// Unregister the hotkey
    func unregister() {
        hotKey = nil
    }

    /// Check if accessibility permissions are granted
    static func hasAccessibilityPermission() -> Bool {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: false]
        return AXIsProcessTrustedWithOptions(options as CFDictionary)
    }

    /// Request accessibility permissions (shows system dialog)
    static func requestAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
}
