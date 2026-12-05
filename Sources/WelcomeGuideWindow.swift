import Foundation
import AppKit

/// First-launch & on-demand Quick Guide floating window controller.
/// Provides a clean, lightweight onboarding card showcasing companion switching,
/// Solo/Duo mode (`搭档模式`), and desk interactions.
final class WelcomeGuideWindowController {
    static let shared = WelcomeGuideWindowController()

    private var panel: NSPanel?
    private var settings: CatSettings = .shared
    private var onChanged: (() -> Void)?

    private var titleLabel: NSTextField?
    private var subtitleLabel: NSTextField?
    private var cardLabels: [(title: NSTextField, body: NSTextField)] = []
    private var duoToggleButton: NSButton?
    private var switchCatButton: NSButton?
    private var startButton: NSButton?

    var isVisible: Bool { panel?.isVisible ?? false }

    private init() {}

    func show(settings: CatSettings = .shared, onChanged: @escaping () -> Void) {
        self.settings = settings
        self.onChanged = onChanged

        let win = ensurePanel()
        refreshCopy()
        centerOnActiveScreen(win)
        win.alphaValue = 0.0
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            win.animator().alphaValue = 1.0
        }
    }

    func closeIfOpen() {
        guard let win = panel, win.isVisible else { return }
        win.orderOut(nil)
    }

    func refreshLanguage() {
        guard panel != nil else { return }
        refreshCopy()
    }

    private func ensurePanel() -> NSPanel {
        if let existing = panel {
            return existing
        }

        let panelSize = NSSize(width: 440, height: 320)
        let win = NSPanel(
            contentRect: NSRect(origin: .zero, size: panelSize),
            styleMask: [.titled, .closable, .fullSizeContentView, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        win.isOpaque = false
        win.backgroundColor = .clear
        win.hasShadow = true
        win.titleVisibility = .hidden
        win.titlebarAppearsTransparent = true
        win.isMovableByWindowBackground = true
        win.hidesOnDeactivate = false
        win.level = .floating
        win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        win.isReleasedWhenClosed = false

        let effect = NSVisualEffectView(frame: NSRect(origin: .zero, size: panelSize))
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.appearance = NSAppearance(named: .vibrantDark)
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 16
        effect.layer?.masksToBounds = true
        effect.layer?.borderWidth = 1
        effect.layer?.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.16).cgColor
        win.contentView = effect

        let title = NSTextField(labelWithString: "")
        title.font = .systemFont(ofSize: 18, weight: .bold)
        title.textColor = .white
        title.translatesAutoresizingMaskIntoConstraints = false

        let subtitle = NSTextField(wrappingLabelWithString: "")
        subtitle.font = .systemFont(ofSize: 12.5, weight: .regular)
        subtitle.textColor = NSColor(calibratedWhite: 1.0, alpha: 0.78)
        subtitle.translatesAutoresizingMaskIntoConstraints = false

        let cardsStack = NSStackView()
        cardsStack.orientation = .vertical
        cardsStack.alignment = .leading
        cardsStack.spacing = 10
        cardsStack.translatesAutoresizingMaskIntoConstraints = false

        cardLabels.removeAll()
        for _ in 0..<3 {
            let cTitle = NSTextField(labelWithString: "")
            cTitle.font = .systemFont(ofSize: 13, weight: .semibold)
            cTitle.textColor = .white

            let cBody = NSTextField(wrappingLabelWithString: "")
            cBody.font = .systemFont(ofSize: 11.5, weight: .regular)
            cBody.textColor = NSColor(calibratedWhite: 1.0, alpha: 0.74)

            let box = NSStackView(views: [cTitle, cBody])
            box.orientation = .vertical
            box.alignment = .leading
            box.spacing = 2
            cardsStack.addArrangedSubview(box)
            cardLabels.append((title: cTitle, body: cBody))
        }

        let duoBtn = NSButton(title: "", target: self, action: #selector(toggleDuoTapped))
        duoBtn.bezelStyle = .rounded

        let catBtn = NSButton(title: "", target: self, action: #selector(switchCatTapped))
        catBtn.bezelStyle = .rounded

        let startBtn = NSButton(title: "", target: self, action: #selector(startTapped))
        startBtn.bezelStyle = .rounded
        startBtn.keyEquivalent = "\r"

        let btnRow = NSStackView(views: [duoBtn, catBtn, startBtn])
        btnRow.orientation = .horizontal
        btnRow.spacing = 8
        btnRow.translatesAutoresizingMaskIntoConstraints = false

        effect.addSubview(title)
        effect.addSubview(subtitle)
        effect.addSubview(cardsStack)
        effect.addSubview(btnRow)

        NSLayoutConstraint.activate([
            title.topAnchor.constraint(equalTo: effect.topAnchor, constant: 24),
            title.leadingAnchor.constraint(equalTo: effect.leadingAnchor, constant: 22),
            title.trailingAnchor.constraint(lessThanOrEqualTo: effect.trailingAnchor, constant: -22),

            subtitle.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 4),
            subtitle.leadingAnchor.constraint(equalTo: effect.leadingAnchor, constant: 22),
            subtitle.trailingAnchor.constraint(equalTo: effect.trailingAnchor, constant: -22),

            cardsStack.topAnchor.constraint(equalTo: subtitle.bottomAnchor, constant: 16),
            cardsStack.leadingAnchor.constraint(equalTo: effect.leadingAnchor, constant: 22),
            cardsStack.trailingAnchor.constraint(equalTo: effect.trailingAnchor, constant: -22),

            btnRow.trailingAnchor.constraint(equalTo: effect.trailingAnchor, constant: -22),
            btnRow.bottomAnchor.constraint(equalTo: effect.bottomAnchor, constant: -18)
        ])

        self.titleLabel = title
        self.subtitleLabel = subtitle
        self.duoToggleButton = duoBtn
        self.switchCatButton = catBtn
        self.startButton = startBtn
        self.panel = win
        return win
    }

    private func refreshCopy() {
        titleLabel?.stringValue = L10n.welcomeGuideTitle
        subtitleLabel?.stringValue = L10n.welcomeGuideSubtitle
        let pairs: [(String, String)] = [
            (L10n.welcomeCard1Title, L10n.welcomeCard1Body),
            (L10n.welcomeCard2Title, L10n.welcomeCard2Body),
            (L10n.welcomeCard3Title, L10n.welcomeCard3Body)
        ]
        for (idx, pair) in pairs.enumerated() where idx < cardLabels.count {
            cardLabels[idx].title.stringValue = pair.0
            cardLabels[idx].body.stringValue = pair.1
        }
        duoToggleButton?.title = settings.duoMode
            ? L10n.welcomeActionSwitchToSolo
            : L10n.welcomeActionSwitchToDuo
        switchCatButton?.title = L10n.welcomeActionSwitchCat
        startButton?.title = L10n.welcomeActionStart
    }

    private func centerOnActiveScreen(_ win: NSPanel) {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let size = win.frame.size
        let origin = CGPoint(
            x: visible.midX - size.width * 0.5,
            y: visible.midY - size.height * 0.5
        )
        win.setFrameOrigin(origin)
    }

    @objc private func toggleDuoTapped() {
        settings.duoMode.toggle()
        refreshCopy()
        onChanged?()
    }

    @objc private func switchCatTapped() {
        let all = CatCoatTheme.allCases
        if let idx = all.firstIndex(of: settings.coatTheme) {
            let next = all[(idx + 1) % all.count]
            settings.coatTheme = next
            settings.eyeTheme = next.defaultEyeTheme
        }
        onChanged?()
    }

    @objc private func startTapped() {
        settings.hasShownWelcomeGuide = true
        closeIfOpen()
        onChanged?()
    }
}
