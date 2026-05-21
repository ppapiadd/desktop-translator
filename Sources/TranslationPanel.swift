import Cocoa
import SwiftUI

enum TranslationState: Equatable {
    case idle
    case loading(String)
    case streaming(original: String, current: String)
    case dictionary(original: String, dict: DictionaryResult)
    case error(String)
}

class TranslationViewModel: ObservableObject {
    @Published var state: TranslationState = .idle
    @Published var historyCount = 0

    var onClose: (() -> Void)?
    var onShowHistory: (() -> Void)?
    var onSelectHistory: ((TranslationRecord) -> Void)?

    private var history: [TranslationRecord] = []

    func addToHistory(_ record: TranslationRecord) {
        history.insert(record, at: 0)
        if history.count > 20 { history.removeLast() }
        historyCount = history.count
    }

    func getHistory() -> [TranslationRecord] { history }
}

struct TranslationRecord: Equatable {
    let original: String
    let translation: String
    let timestamp: Date
}

struct TranslationContentView: View {
    @ObservedObject var model: TranslationViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerBar
            Divider().opacity(0.2)
            contentArea.padding(14)
        }
        .frame(width: 420)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.35), radius: 24)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var headerBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "translate")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.blue)
            Text("翻译")
                .font(.system(size: 13, weight: .semibold))
            Spacer()

            if model.historyCount > 0 {
                Button {
                    model.onShowHistory?()
                } label: {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("\(model.historyCount) 条历史")
            }

            Button { model.onClose?() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14).padding(.vertical, 10)
    }

    @ViewBuilder
    private var contentArea: some View {
        switch model.state {
        case .idle:
            Text("⌘⇧D 翻译选中文字\n⌘⇧A 截图识别翻译")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)

        case .loading(let text):
            VStack(alignment: .leading, spacing: 10) {
                Text(text.prefix(100) + (text.count > 100 ? "…" : ""))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("翻译中…").font(.system(size: 12)).foregroundStyle(.secondary)
                }
            }

        case .streaming(let original, let current):
            VStack(alignment: .leading, spacing: 10) {
                Text(original.prefix(100) + (original.count > 100 ? "…" : ""))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Divider().opacity(0.3)
                Text(current)
                    .font(.system(size: 14))
                    .foregroundStyle(.primary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }

        case .dictionary(let original, let dict):
            VStack(alignment: .leading, spacing: 12) {
                Text(original)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.blue)

                if !dict.phonetic.isEmpty {
                    Text(dict.phonetic)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                ForEach(dict.definitions.indices, id: \.self) { i in
                    let def = dict.definitions[i]
                    VStack(alignment: .leading, spacing: 4) {
                        Text(def.pos + "  " + def.meaning)
                            .font(.system(size: 13))
                            .foregroundStyle(.primary)
                        if i < dict.examples.count {
                            Text("例: " + dict.examples[i])
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .italic()
                        }
                    }
                }
            }
            .textSelection(.enabled)

        case .error(let msg):
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text(msg)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

class TranslationPanel {
    private var panel: NSPanel!
    private let viewModel = TranslationViewModel()
    private var hostingView: NSHostingView<TranslationContentView>!

    init() {
        DispatchQueue.main.async { [weak self] in self?.setup() }
    }

    private func setup() {
        let vm = viewModel
        let content = TranslationContentView(model: vm)
        hostingView = NSHostingView(rootView: content)

        panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 420, height: 120),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = true
        panel.hasShadow = false
        panel.contentView = hostingView

        vm.onClose = { [weak self] in self?.panel.orderOut(nil) }
        vm.onShowHistory = { [weak self] in self?.showHistory() }
    }

    func showLoading(_ text: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.viewModel.state = .loading(text)
            self.reposition()
            self.panel.orderFront(nil)
            self.resizeToFitAsync()
        }
    }

    func streamTranslation(original: String, chunk: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if case .streaming(let orig, let current) = self.viewModel.state {
                self.viewModel.state = .streaming(original: orig, current: current + chunk)
            } else {
                self.viewModel.state = .streaming(original: original, current: chunk)
                self.reposition()
                self.panel.orderFront(nil)
            }
            self.resizeToFitAsync()
        }
    }

    func finishTranslation(original: String, translation: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.viewModel.addToHistory(TranslationRecord(
                original: original,
                translation: translation,
                timestamp: Date()
            ))
        }
    }

    func showDictionary(original: String, result: DictionaryResult) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.viewModel.state = .dictionary(original: original, dict: result)
            self.reposition()
            self.panel.orderFront(nil)
            self.resizeToFitAsync()
        }
    }

    func showError(_ message: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.viewModel.state = .error(message)
            self.reposition()
            self.panel.orderFront(nil)
            self.resizeToFitAsync()
        }
    }

    func hide() {
        DispatchQueue.main.async { [weak self] in self?.panel.orderOut(nil) }
    }

    private func showHistory() {
        let records = viewModel.getHistory()
        guard !records.isEmpty else { return }

        let historyPanel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 450, height: 400),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        historyPanel.title = "翻译历史"
        historyPanel.level = .floating

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 0

        for record in records {
            let item = NSView()
            let origLabel = NSTextField(labelWithString: record.original.prefix(60) + (record.original.count > 60 ? "…" : ""))
            origLabel.font = NSFont.systemFont(ofSize: 12, weight: .semibold)
            origLabel.textColor = .blue

            let transLabel = NSTextField(labelWithString: record.translation.prefix(60) + (record.translation.count > 60 ? "…" : ""))
            transLabel.font = NSFont.systemFont(ofSize: 11)
            transLabel.textColor = NSColor.secondaryLabelColor

            item.addSubview(origLabel)
            item.addSubview(transLabel)
            origLabel.frame = NSRect(x: 10, y: 15, width: 380, height: 18)
            transLabel.frame = NSRect(x: 10, y: 0, width: 380, height: 16)
            item.frame.size.height = 35

            stack.addArrangedSubview(item)
        }

        let scrollView = NSScrollView()
        scrollView.documentView = stack
        historyPanel.contentView = scrollView

        historyPanel.orderFront(nil)
    }

    private func reposition() {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSScreen.main!.visibleFrame
        let w = panel.frame.width
        let h = panel.frame.height

        var x = mouse.x - w / 2
        var y = mouse.y + 22

        x = max(visible.minX + 8, min(x, visible.maxX - w - 8))
        if y + h > visible.maxY - 8 { y = mouse.y - h - 22 }
        y = max(visible.minY + 8, y)

        panel.setFrameOrigin(NSPoint(x: x, y: y))
    }

    private func resizeToFitAsync() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
            guard let self else { return }
            let size = self.hostingView.fittingSize
            guard size.width > 50, size.height > 30 else { return }
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.15
                ctx.allowsImplicitAnimation = true
                self.panel.setContentSize(size)
            }
        }
    }
}
