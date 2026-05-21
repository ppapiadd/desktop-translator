import Cocoa

class HotkeyManager {
    var onTranslate: (() -> Void)?
    var onScreenshot: (() -> Void)?

    private var monitor: Any?

    func registerHotkeys() {
        DebugLog.log("Registering global hotkeys...")

        monitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            // Check for ⌘⇧D (translate)
            if event.keyCode == 2 && event.modifierFlags.contains([.command, .shift]) && !event.modifierFlags.contains(.option) {
                self?.onTranslate?()
                return
            }
            // Check for ⌘⇧A (screenshot)
            if event.keyCode == 0 && event.modifierFlags.contains([.command, .shift]) && !event.modifierFlags.contains(.option) {
                self?.onScreenshot?()
                return
            }
        }

        DebugLog.log("✅ Hotkeys registered: ⌘⇧D (translate), ⌘⇧A (screenshot)")
    }

    deinit {
        if let mon = monitor {
            NSEvent.removeMonitor(mon)
        }
    }
}
