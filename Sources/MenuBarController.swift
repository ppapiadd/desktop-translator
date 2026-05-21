import Cocoa

class MenuBarController: NSObject {
    private var statusItem: NSStatusItem!
    private weak var appDelegate: AppDelegate?
    private var autoTranslateItem: NSMenuItem!

    init(delegate: AppDelegate) {
        self.appDelegate = delegate
        super.init()
        buildStatusItem()
    }

    private func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem.button else { return }

        if let img = NSImage(systemSymbolName: "translate", accessibilityDescription: "Desktop Translator") {
            img.isTemplate = true
            button.image = img
        } else {
            button.title = "译"
        }

        statusItem.menu = buildMenu()
    }

    private func buildMenu() -> NSMenu {
        let menu = NSMenu()

        autoTranslateItem = NSMenuItem(
            title: "自动翻译选中文字",
            action: #selector(toggleAutoTranslate),
            keyEquivalent: ""
        )
        autoTranslateItem.target = self
        menu.addItem(autoTranslateItem)

        menu.addItem(.separator())

        let shortcutD = NSMenuItem(title: "翻译选中/剪贴板 (⌘⇧D)", action: nil, keyEquivalent: "")
        shortcutD.isEnabled = false
        menu.addItem(shortcutD)

        let shortcutA = NSMenuItem(title: "截图识别翻译 (⌘⇧A)", action: nil, keyEquivalent: "")
        shortcutA.isEnabled = false
        menu.addItem(shortcutA)

        menu.addItem(.separator())

        let modelItem = NSMenuItem(title: "模型: qwen3:14b", action: nil, keyEquivalent: "")
        modelItem.isEnabled = false
        menu.addItem(modelItem)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "退出翻译器", action: #selector(quitApp), keyEquivalent: "q")
        quit.target = self
        menu.addItem(quit)

        updateAutoTranslateMenuItem()
        return menu
    }

    @objc private func toggleAutoTranslate() {
        guard let delegate = appDelegate else { return }
        delegate.setAutoTranslate(!delegate.isAutoTranslateEnabled)
        updateAutoTranslateMenuItem()
    }

    func updateAutoTranslateMenuItem() {
        guard let delegate = appDelegate else { return }
        if delegate.isAutoTranslateEnabled {
            autoTranslateItem.state = .on
        } else {
            autoTranslateItem.state = .off
        }
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
