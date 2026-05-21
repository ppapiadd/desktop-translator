import Cocoa
import ApplicationServices

// Reads English text from a running application's UI via Accessibility API
class WindowReader {
    func readEnglishTexts(from app: NSRunningApplication) -> [String] {
        guard AXIsProcessTrusted() else { return [] }
        let axApp = AXUIElementCreateApplication(app.processIdentifier)
        var texts: [String] = []
        collectTexts(from: axApp, into: &texts)
        let monitor = SelectionMonitor()
        return texts
            .filter { monitor.isEnglish($0) && $0.count > 4 }
            .uniqued()
    }

    private func collectTexts(from element: AXUIElement,
                               into texts: inout [String],
                               depth: Int = 0) {
        guard depth < 8, texts.count < 200 else { return }

        for attr in [kAXValueAttribute, kAXTitleAttribute, kAXDescriptionAttribute,
                     kAXPlaceholderValueAttribute, kAXHelpAttribute] as [String] {
            var ref: CFTypeRef?
            if AXUIElementCopyAttributeValue(element, attr as CFString, &ref) == .success,
               let text = ref as? String,
               !text.trimmingCharacters(in: .whitespaces).isEmpty {
                texts.append(text)
            }
        }

        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element,
              kAXChildrenAttribute as CFString, &ref) == .success,
              let children = ref as? [AXUIElement] else { return }

        for child in children.prefix(40) {
            collectTexts(from: child, into: &texts, depth: depth + 1)
        }
    }
}

private extension Array where Element == String {
    func uniqued() -> [String] {
        var seen = Set<String>()
        return filter { seen.insert($0).inserted }
    }
}
