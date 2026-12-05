import Foundation
import AppKit
import QuartzCore

/// Translucent rounded tip card with a tinted SF Symbol icon badge and wrapping copy.
private final class WelcomeTipCardView: NSView {
    private let iconBadge = NSView()
    private let iconView = NSImageView()
    let titleLabel = NSTextField(labelWithString: "")
    let bodyLabel = NSTextField(wrappingLabelWithString: "")

    init(symbolName: String, tintColor: NSColor) {
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        wantsLayer = true
        layer?.cornerRadius = 12
        layer?.backgroundColor = NSColor(calibratedWhite: 1.0, alpha: 0.075).cgColor
        layer?.borderWidth = 1
        layer?.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.11).cgColor

        iconBadge.translatesAutoresizingMaskIntoConstraints = false
        iconBadge.wantsLayer = true
        iconBadge.layer?.cornerRadius = 9
        iconBadge.layer?.backgroundColor = tintColor.withAlphaComponent(0.18).cgColor
        iconBadge.layer?.borderWidth = 0.75
        iconBadge.layer?.borderColor = tintColor.withAlphaComponent(0.32).cgColor

        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.imageScaling = .scaleProportionallyDown
        if let symbol = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil) {
            let config = NSImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
            iconView.image = symbol.withSymbolConfiguration(config) ?? symbol
        }
        iconView.contentTintColor = tintColor
        iconBadge.addSubview(iconView)

        titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.maximumNumberOfLines = 1
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        bodyLabel.font = .systemFont(ofSize: 11.5, weight: .regular)
        bodyLabel.textColor = NSColor(calibratedWhite: 1.0, alpha: 0.76)
        bodyLabel.maximumNumberOfLines = 3
        bodyLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        bodyLabel.translatesAutoresizingMaskIntoConstraints = false

        let textStack = NSStackView(views: [titleLabel, bodyLabel])
        textStack.orientation = .vertical
        textStack.alignment = .leading
        textStack.spacing = 2.5
        textStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(iconBadge)
        addSubview(textStack)

        NSLayoutConstraint.activate([
            iconBadge.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            iconBadge.topAnchor.constraint(equalTo: topAnchor, constant: 11),
            iconBadge.widthAnchor.constraint(equalToConstant: 32),
            iconBadge.heightAnchor.constraint(equalToConstant: 32),

            iconView.centerXAnchor.constraint(equalTo: iconBadge.centerXAnchor),
            iconView.centerYAnchor.constraint(equalTo: iconBadge.centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 20),
            iconView.heightAnchor.constraint(equalToConstant: 20),

            textStack.leadingAnchor.constraint(equalTo: iconBadge.trailingAnchor, constant: 11),
            textStack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -12),
            textStack.topAnchor.constraint(equalTo: topAnchor, constant: 10),
            textStack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -10)
        ])
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

/// Sleek hover-aware pill button used for live quick-actions and primary CTA inside the welcome HUD.
private final class WelcomePillButton: NSButton {
    enum Style {
        case secondary
        case primary
    }

    private let buttonStyle: Style
    private var isHovered = false { didSet { updateAppearance() } }
    private var trackingAreaRef: NSTrackingArea?

    init(style: Style, target: AnyObject?, action: Selector?) {
        self.buttonStyle = style
        super.init(frame: .zero)
        self.target = target
        self.action = action
        translatesAutoresizingMaskIntoConstraints = false
        isBordered = false
        wantsLayer = true
        imagePosition = .imageLeading
        imageHugsTitle = true
        lineBreakMode = .byTruncatingTail
        setButtonType(.momentaryChange)
        layer?.cornerRadius = (style == .primary) ? 10 : 9
        font = .systemFont(ofSize: style == .primary ? 13 : 12, weight: .semibold)
        updateAppearance()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        let base = super.intrinsicContentSize
        let h: CGFloat = (buttonStyle == .primary) ? 36 : 32
        return NSSize(width: base.width + 20, height: max(h, base.height + 8))
    }

    func setStyledTitle(_ text: String, symbolName: String? = nil) {
        let color: NSColor = (buttonStyle == .primary)
            ? NSColor(calibratedRed: 0.08, green: 0.11, blue: 0.04, alpha: 1.0)
            : .white
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byTruncatingTail
        attributedTitle = NSAttributedString(
            string: text,
            attributes: [
                .font: font ?? NSFont.systemFont(ofSize: 12.5, weight: .semibold),
                .foregroundColor: color,
                .paragraphStyle: paragraph
            ]
        )
        if let symbolName, let img = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil) {
            let cfg = NSImage.SymbolConfiguration(pointSize: buttonStyle == .primary ? 12.5 : 11.5, weight: .semibold)
            image = img.withSymbolConfiguration(cfg) ?? img
            contentTintColor = color
        } else {
            image = nil
        }
    }

    private func updateAppearance() {
        switch buttonStyle {
        case .primary:
            let bg = isHovered
                ? NSColor(calibratedRed: 0.84, green: 0.98, blue: 0.36, alpha: 1.0)
                : NSColor(calibratedRed: 0.78, green: 0.95, blue: 0.28, alpha: 0.96)
            layer?.backgroundColor = bg.cgColor
            layer?.borderWidth = 0
        case .secondary:
            let bgAlpha: CGFloat = isHovered ? 0.19 : 0.11
            let borderAlpha: CGFloat = isHovered ? 0.28 : 0.16
            layer?.backgroundColor = NSColor(calibratedWhite: 1.0, alpha: bgAlpha).cgColor
            layer?.borderWidth = 1
            layer?.borderColor = NSColor(calibratedWhite: 1.0, alpha: borderAlpha).cgColor
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let existing = trackingAreaRef {
            removeTrackingArea(existing)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        trackingAreaRef = area
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .pointingHand)
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
    }
}

/// Borderless vibrant floating panel supporting keyboard Return / Escape dismissal.
private final class WelcomeGuidePanel: NSPanel {
    var onEscapeDismiss: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onEscapeDismiss?()
    }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // Escape
            onEscapeDismiss?()
            return
        }
        super.keyDown(with: event)
    }
}

/// First-launch & on-demand Quick Guide floating HUD controller.
/// Teaches right-click companion/settings switching, Solo & Duo (`搭档模式`) switching
/// with live interactive controls, and everyday petting/drag/festive desk interactions.
final class WelcomeGuideWindowController: NSObject, NSWindowDelegate {
    static let shared = WelcomeGuideWindowController()

    private static let featuredCoats: [CatCoatTheme] = [
        .silverShaded,
        .silverWuhua,
        .tabbyMittens,
        .tabbyNaonao,
        .exoticMimi,
        .chinchillaYige,
        .munchkinDobby,
        .goldenDatou,
        .ragdollTagore
    ]
    private static let classicCoats: [CatCoatTheme] = [
        .classicBlack,
        .siamese,
        .shorthair,
        .orangeWhite
    ]

    private var panel: WelcomeGuidePanel?
    private var settings: CatSettings = .shared
    private var onChanged: (() -> Void)?

    private var titleLabel: NSTextField?
    private var subtitleLabel: NSTextField?
    private var cards: [WelcomeTipCardView] = []
    private var duoToggleButton: WelcomePillButton?
    private var switchCatButton: WelcomePillButton?
    private var startButton: WelcomePillButton?
    private var isAnimatingOut = false

    var isVisible: Bool { panel?.isVisible ?? false }

    private override init() {
        super.init()
    }

    func show(
        settings: CatSettings = .shared,
        avoidingFrame: NSRect? = nil,
        onChanged: @escaping () -> Void
    ) {
        self.settings = settings
        self.onChanged = onChanged
        self.isAnimatingOut = false

        let win = ensurePanel()
        refreshCopy()
        positionOnActiveScreen(win, avoidingFrame: avoidingFrame)
        win.alphaValue = 0.0
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.20
            win.animator().alphaValue = 1.0
        }
    }

    func closeIfOpen() {
        guard let win = panel, win.isVisible else { return }
        dismissPanel(markShown: false, notifyChanged: false)
    }

    func refreshLanguage() {
        guard panel != nil else { return }
        refreshCopy()
    }

    func windowWillClose(_ notification: Notification) {
        settings.hasShownWelcomeGuide = true
    }

    private func ensurePanel() -> WelcomeGuidePanel {
        if let existing = panel {
            return existing
        }

        let panelSize = NSSize(width: 408, height: 434)
        let win = WelcomeGuidePanel(
            contentRect: NSRect(origin: .zero, size: panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        win.delegate = self
        win.isOpaque = false
        win.backgroundColor = .clear
        win.hasShadow = true
        win.isMovableByWindowBackground = true
        win.hidesOnDeactivate = false
        win.level = .floating
        win.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        win.isReleasedWhenClosed = false
        win.onEscapeDismiss = { [weak self] in
            self?.dismissPanel(markShown: true, notifyChanged: false)
        }

        let effect = NSVisualEffectView(frame: NSRect(origin: .zero, size: panelSize))
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.appearance = NSAppearance(named: .vibrantDark)
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 18
        effect.layer?.masksToBounds = true
        effect.layer?.borderWidth = 1
        effect.layer?.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.16).cgColor
        win.contentView = effect

        // Playful paw + sparkle hero badge
        let badgeContainer = NSView()
        badgeContainer.translatesAutoresizingMaskIntoConstraints = false
        badgeContainer.wantsLayer = true
        badgeContainer.layer?.cornerRadius = 12
        badgeContainer.layer?.backgroundColor = NSColor(calibratedRed: 0.78, green: 0.95, blue: 0.28, alpha: 0.16).cgColor
        badgeContainer.layer?.borderWidth = 1
        badgeContainer.layer?.borderColor = NSColor(calibratedRed: 0.78, green: 0.95, blue: 0.28, alpha: 0.36).cgColor

        let pawIcon = NSImageView()
        pawIcon.translatesAutoresizingMaskIntoConstraints = false
        if let paw = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: nil) {
            let cfg = NSImage.SymbolConfiguration(pointSize: 19, weight: .semibold)
            pawIcon.image = paw.withSymbolConfiguration(cfg) ?? paw
        }
        pawIcon.contentTintColor = NSColor(calibratedRed: 0.82, green: 0.97, blue: 0.36, alpha: 1.0)
        badgeContainer.addSubview(pawIcon)

        let sparkleIcon = NSImageView()
        sparkleIcon.translatesAutoresizingMaskIntoConstraints = false
        if let sparkle = NSImage(systemSymbolName: "sparkles", accessibilityDescription: nil) {
            let cfg = NSImage.SymbolConfiguration(pointSize: 10, weight: .bold)
            sparkleIcon.image = sparkle.withSymbolConfiguration(cfg) ?? sparkle
        }
        sparkleIcon.contentTintColor = NSColor(calibratedRed: 0.98, green: 0.84, blue: 0.36, alpha: 0.95)
        badgeContainer.addSubview(sparkleIcon)

        let title = NSTextField(labelWithString: "")
        title.font = .systemFont(ofSize: 17.5, weight: .bold)
        title.textColor = .white
        title.lineBreakMode = .byTruncatingTail
        title.maximumNumberOfLines = 1
        title.translatesAutoresizingMaskIntoConstraints = false

        let subtitle = NSTextField(wrappingLabelWithString: "")
        subtitle.font = .systemFont(ofSize: 12, weight: .regular)
        subtitle.textColor = NSColor(calibratedWhite: 1.0, alpha: 0.74)
        subtitle.maximumNumberOfLines = 2
        subtitle.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        subtitle.translatesAutoresizingMaskIntoConstraints = false

        let headerTextStack = NSStackView(views: [title, subtitle])
        headerTextStack.orientation = .vertical
        headerTextStack.alignment = .leading
        headerTextStack.spacing = 2.5
        headerTextStack.translatesAutoresizingMaskIntoConstraints = false

        let closeButton = NSButton(title: "✕", target: self, action: #selector(closeTapped))
        closeButton.bezelStyle = .inline
        closeButton.isBordered = false
        closeButton.font = .systemFont(ofSize: 12, weight: .bold)
        closeButton.contentTintColor = NSColor(calibratedWhite: 0.72, alpha: 1.0)
        closeButton.wantsLayer = true
        closeButton.layer?.cornerRadius = 11
        closeButton.layer?.backgroundColor = NSColor(calibratedWhite: 1.0, alpha: 0.08).cgColor
        closeButton.translatesAutoresizingMaskIntoConstraints = false

        // 3 translucent tip cards
        let card1 = WelcomeTipCardView(
            symbolName: "cursorarrow.click.2",
            tintColor: NSColor(calibratedRed: 0.44, green: 0.89, blue: 0.67, alpha: 1.0)
        )
        let card2 = WelcomeTipCardView(
            symbolName: "person.2.fill",
            tintColor: NSColor(calibratedRed: 0.97, green: 0.79, blue: 0.36, alpha: 1.0)
        )
        let card3 = WelcomeTipCardView(
            symbolName: "hand.tap.fill",
            tintColor: NSColor(calibratedRed: 1.0, green: 0.56, blue: 0.62, alpha: 1.0)
        )
        cards = [card1, card2, card3]

        let cardsStack = NSStackView(views: cards)
        cardsStack.orientation = .vertical
        cardsStack.alignment = .leading
        cardsStack.spacing = 9
        cardsStack.translatesAutoresizingMaskIntoConstraints = false
        for card in cards {
            card.widthAnchor.constraint(equalTo: cardsStack.widthAnchor).isActive = true
        }

        let divider = NSView()
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.wantsLayer = true
        divider.layer?.backgroundColor = NSColor(calibratedWhite: 1.0, alpha: 0.11).cgColor

        // Live interactive quick-action row + Primary CTA
        let duoBtn = WelcomePillButton(style: .secondary, target: self, action: #selector(toggleDuoTapped))
        let catBtn = WelcomePillButton(style: .secondary, target: self, action: #selector(switchCatTapped(_:)))
        let startBtn = WelcomePillButton(style: .primary, target: self, action: #selector(startTapped))
        startBtn.keyEquivalent = "\r"

        let quickRow = NSStackView(views: [duoBtn, catBtn])
        quickRow.orientation = .horizontal
        quickRow.distribution = .fillEqually
        quickRow.spacing = 9
        quickRow.translatesAutoresizingMaskIntoConstraints = false

        effect.addSubview(badgeContainer)
        effect.addSubview(headerTextStack)
        effect.addSubview(closeButton)
        effect.addSubview(cardsStack)
        effect.addSubview(divider)
        effect.addSubview(quickRow)
        effect.addSubview(startBtn)

        NSLayoutConstraint.activate([
            badgeContainer.topAnchor.constraint(equalTo: effect.topAnchor, constant: 18),
            badgeContainer.leadingAnchor.constraint(equalTo: effect.leadingAnchor, constant: 18),
            badgeContainer.widthAnchor.constraint(equalToConstant: 42),
            badgeContainer.heightAnchor.constraint(equalToConstant: 42),

            pawIcon.centerXAnchor.constraint(equalTo: badgeContainer.centerXAnchor, constant: -1),
            pawIcon.centerYAnchor.constraint(equalTo: badgeContainer.centerYAnchor, constant: 1),

            sparkleIcon.topAnchor.constraint(equalTo: badgeContainer.topAnchor, constant: 4),
            sparkleIcon.trailingAnchor.constraint(equalTo: badgeContainer.trailingAnchor, constant: -4),

            headerTextStack.leadingAnchor.constraint(equalTo: badgeContainer.trailingAnchor, constant: 12),
            headerTextStack.trailingAnchor.constraint(equalTo: closeButton.leadingAnchor, constant: -8),
            headerTextStack.topAnchor.constraint(equalTo: effect.topAnchor, constant: 16),

            closeButton.topAnchor.constraint(equalTo: effect.topAnchor, constant: 14),
            closeButton.trailingAnchor.constraint(equalTo: effect.trailingAnchor, constant: -14),
            closeButton.widthAnchor.constraint(equalToConstant: 22),
            closeButton.heightAnchor.constraint(equalToConstant: 22),

            cardsStack.topAnchor.constraint(equalTo: headerTextStack.bottomAnchor, constant: 14),
            cardsStack.leadingAnchor.constraint(equalTo: effect.leadingAnchor, constant: 18),
            cardsStack.trailingAnchor.constraint(equalTo: effect.trailingAnchor, constant: -18),

            divider.topAnchor.constraint(greaterThanOrEqualTo: cardsStack.bottomAnchor, constant: 12),
            divider.leadingAnchor.constraint(equalTo: effect.leadingAnchor, constant: 18),
            divider.trailingAnchor.constraint(equalTo: effect.trailingAnchor, constant: -18),
            divider.heightAnchor.constraint(equalToConstant: 1),

            quickRow.topAnchor.constraint(equalTo: divider.bottomAnchor, constant: 12),
            quickRow.leadingAnchor.constraint(equalTo: effect.leadingAnchor, constant: 18),
            quickRow.trailingAnchor.constraint(equalTo: effect.trailingAnchor, constant: -18),
            quickRow.heightAnchor.constraint(equalToConstant: 32),

            startBtn.topAnchor.constraint(equalTo: quickRow.bottomAnchor, constant: 9),
            startBtn.leadingAnchor.constraint(equalTo: effect.leadingAnchor, constant: 18),
            startBtn.trailingAnchor.constraint(equalTo: effect.trailingAnchor, constant: -18),
            startBtn.heightAnchor.constraint(equalToConstant: 36),
            startBtn.bottomAnchor.constraint(equalTo: effect.bottomAnchor, constant: -16)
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
        for (idx, pair) in pairs.enumerated() where idx < cards.count {
            cards[idx].titleLabel.stringValue = pair.0
            cards[idx].bodyLabel.stringValue = pair.1
        }

        if settings.duoMode {
            duoToggleButton?.setStyledTitle(L10n.welcomeActionSwitchToSolo, symbolName: "person.fill")
        } else {
            duoToggleButton?.setStyledTitle(L10n.welcomeActionSwitchToDuo, symbolName: "person.2.fill")
        }
        switchCatButton?.setStyledTitle(L10n.welcomeActionSwitchCat, symbolName: "pawprint.fill")
        startButton?.setStyledTitle(L10n.welcomeActionStart, symbolName: "sparkles")
    }

    private func positionOnActiveScreen(_ win: NSPanel, avoidingFrame: NSRect?) {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let size = win.frame.size
        var origin = CGPoint(
            x: visible.midX - size.width * 0.5,
            y: visible.minY + (visible.height - size.height) * 0.46
        )

        if let avoid = avoidingFrame {
            let proposed = NSRect(origin: origin, size: size)
            if proposed.intersects(avoid.insetBy(dx: -12, dy: -12)) {
                let aboveY = avoid.maxY + 18
                if aboveY + size.height <= visible.maxY - 12 {
                    origin.y = aboveY
                } else {
                    origin.y = max(visible.minY + 16, visible.maxY - size.height - 24)
                }
            }
        }

        origin.x = max(visible.minX + 12, min(visible.maxX - size.width - 12, origin.x))
        origin.y = max(visible.minY + 12, min(visible.maxY - size.height - 12, origin.y))
        win.setFrameOrigin(origin)
    }

    private func dismissPanel(markShown: Bool, notifyChanged: Bool) {
        if markShown {
            settings.hasShownWelcomeGuide = true
        }
        guard let win = panel else {
            if notifyChanged { onChanged?() }
            return
        }
        guard win.isVisible, !isAnimatingOut else {
            if notifyChanged { onChanged?() }
            return
        }
        isAnimatingOut = true
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.16
            win.animator().alphaValue = 0.0
        }, completionHandler: { [weak self] in
            guard let self else { return }
            win.orderOut(nil)
            self.isAnimatingOut = false
            if notifyChanged {
                self.onChanged?()
            }
        })
    }

    @objc private func toggleDuoTapped() {
        settings.duoMode.toggle()
        refreshCopy()
        onChanged?()
    }

    @objc private func switchCatTapped(_ sender: NSButton) {
        let menu = NSMenu()
        for coat in Self.featuredCoats {
            let item = NSMenuItem(
                title: L10n.buddyName(coat),
                action: #selector(selectQuickGuideCoat(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = coat.rawValue
            item.state = (settings.coatTheme == coat) ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(.separator())
        for coat in Self.classicCoats {
            let item = NSMenuItem(
                title: L10n.buddyName(coat),
                action: #selector(selectQuickGuideCoat(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = coat.rawValue
            item.state = (settings.coatTheme == coat) ? .on : .off
            menu.addItem(item)
        }
        let anchor = NSPoint(x: 0, y: sender.bounds.height + 4)
        menu.popUp(positioning: nil, at: anchor, in: sender)
    }

    @objc private func selectQuickGuideCoat(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let coat = CatCoatTheme(rawValue: raw) else { return }
        settings.coatTheme = coat
        settings.eyeTheme = coat.defaultEyeTheme
        onChanged?()
    }

    @objc private func startTapped() {
        dismissPanel(markShown: true, notifyChanged: true)
    }

    @objc private func closeTapped() {
        dismissPanel(markShown: true, notifyChanged: false)
    }
}
