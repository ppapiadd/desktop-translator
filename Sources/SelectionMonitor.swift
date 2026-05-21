import Cocoa
import ApplicationServices

class SelectionMonitor {
    var onTranslate: ((String) -> Void)?
    var isEnabled = false

    private var timer: Timer?
    private var lastText = ""
    private var lastTranslateTime = Date.distantPast
    private var lastPasteboardCount = NSPasteboard.general.changeCount
    private let cooldown: TimeInterval = 1.5

    func start() {
        DebugLog.log("SelectionMonitor.start()")
        timer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: true) { [weak self] _ in
            self?.checkSelection()
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func checkSelection() {
        guard isEnabled else { return }
        guard Date().timeIntervalSince(lastTranslateTime) >= cooldown else { return }

        if NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Bundle.main.bundleIdentifier {
            return
        }

        let count = NSPasteboard.general.changeCount
        if count != lastPasteboardCount {
            DebugLog.log("Clipboard changed: \(lastPasteboardCount) -> \(count)")
            lastPasteboardCount = count
            if let text = NSPasteboard.general.string(forType: .string) {
                DebugLog.log("Clipboard text: '\(text.prefix(40))'")
                if shouldTranslate(text) {
                    fire(text)
                }
            }
        }
    }

    private func fire(_ text: String) {
        DebugLog.log("FIRE translate: \(text.prefix(40))")
        lastText = text
        lastTranslateTime = Date()
        onTranslate?(text)
    }

    private func shouldTranslate(_ text: String) -> Bool {
        guard !text.isEmpty,
              text.count >= 3,
              text != lastText,
              isEnglish(text) else { return false }
        return true
    }

    func isEnglish(_ text: String) -> Bool {
        let scalars = text.unicodeScalars.filter { $0.value > 32 }
        guard scalars.count > 2 else { return false }
        let latinCount = scalars.filter {
            ($0.value >= 65 && $0.value <= 90) || ($0.value >= 97 && $0.value <= 122)
        }.count
        return Double(latinCount) / Double(scalars.count) > 0.4
    }
}
