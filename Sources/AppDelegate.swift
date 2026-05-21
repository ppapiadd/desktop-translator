import Cocoa
import ApplicationServices

class AppDelegate: NSObject, NSApplicationDelegate {
    var menuBar: MenuBarController!
    var panel: TranslationPanel!
    var monitor: SelectionMonitor!
    var hotkeys: HotkeyManager!
    let ollama = OllamaService()

    var isAutoTranslateEnabled = false {
        didSet { monitor.isEnabled = isAutoTranslateEnabled }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        DebugLog.log("=== App launched ===")
        NSApp.setActivationPolicy(.accessory)

        panel = TranslationPanel()
        monitor = SelectionMonitor()
        hotkeys = HotkeyManager()
        menuBar = MenuBarController(delegate: self)

        // Auto-translate trigger (disabled by default)
        monitor.onTranslate = { [weak self] text in
            DispatchQueue.main.async { self?.handleTranslate(text) }
        }
        monitor.start()

        // Hotkey triggers
        hotkeys.onTranslate = { [weak self] in
            DispatchQueue.main.async { self?.handleHotkeyTranslate() }
        }
        hotkeys.onScreenshot = { [weak self] in
            DispatchQueue.main.async { self?.handleScreenshot() }
        }
        hotkeys.registerHotkeys()

        requestAccessibility()
        DebugLog.log("App init done")
    }

    // MARK: - Hotkey Actions

    func handleHotkeyTranslate() {
        DebugLog.log("Hotkey translate triggered")
        let pasteboard = NSPasteboard.general
        guard let text = pasteboard.string(forType: .string), !text.isEmpty else {
            panel.showError("剪贴板无内容")
            return
        }

        handleTranslate(text)
    }

    func handleScreenshot() {
        DebugLog.log("Hotkey screenshot triggered")
        OCRService.shared.captureAndOCR { [weak self] text in
            guard let text = text, !text.isEmpty else {
                self?.panel.showError("未识别到文字或用户取消")
                return
            }
            DispatchQueue.main.async {
                self?.handleTranslate(text)
            }
        }
    }

    // MARK: - Core Translation Logic

    private func handleTranslate(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }

        DebugLog.log("handleTranslate: '\(trimmed.prefix(40))'")

        // Detect mode: 1-3 words = dictionary, else = translation
        let words = trimmed.split(separator: " ").map(String.init).filter { !$0.isEmpty }

        if words.count <= 3 && words.allSatisfy({ isValidWord($0) }) {
            handleDictionary(trimmed)
        } else {
            handleTranslateStream(trimmed)
        }
    }

    private func handleDictionary(_ word: String) {
        panel.showLoading(word)

        Task.detached { [weak self] in
            guard let self else { return }
            do {
                DebugLog.log("Fetching dictionary for '\(word)'")
                let dict = try await self.ollama.getDictionary(word)
                DispatchQueue.main.async {
                    self.panel.showDictionary(original: word, result: dict)
                    self.panel.finishTranslation(original: word, translation: dict.definitions.first?.meaning ?? "")
                }
            } catch {
                DebugLog.log("Dictionary error: \(error)")
                self.panel.showError("查询失败: \(error.localizedDescription)")
            }
        }
    }

    private func handleTranslateStream(_ text: String) {
        panel.showLoading(text)

        Task.detached { [weak self] in
            guard let self else { return }
            do {
                DebugLog.log("Starting stream translation")
                var fullTranslation = ""
                let _ = try await self.ollama.translateStream(text) { chunk in
                    fullTranslation += chunk
                    DispatchQueue.main.async {
                        self.panel.streamTranslation(original: text, chunk: chunk)
                    }
                }
                self.panel.finishTranslation(original: text, translation: fullTranslation)
                DebugLog.log("Stream translation done")
            } catch {
                DebugLog.log("Translation error: \(error)")
                let msg = self.isConnectionError(error)
                    ? "Ollama 未运行，请启动 Ollama 应用"
                    : "翻译失败: \(error.localizedDescription)"
                self.panel.showError(msg)
            }
        }
    }

    // MARK: - Helpers

    func setAutoTranslate(_ enabled: Bool) {
        isAutoTranslateEnabled = enabled
        menuBar.updateAutoTranslateMenuItem()
        DebugLog.log("Auto-translate: \(enabled ? "ON" : "OFF")")
    }

    private func isValidWord(_ word: String) -> Bool {
        guard word.count <= 30 else { return false }
        let valid = word.allSatisfy { $0.isLetter || $0.isNumber || $0 == "-" }
        return valid
    }

    private func requestAccessibility() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    private func isConnectionError(_ error: Error) -> Bool {
        let nsError = error as NSError
        return nsError.domain == NSURLErrorDomain &&
            [NSURLErrorCannotConnectToHost, NSURLErrorNetworkConnectionLost,
             NSURLErrorNotConnectedToInternet, NSURLErrorTimedOut].contains(nsError.code)
    }
}
