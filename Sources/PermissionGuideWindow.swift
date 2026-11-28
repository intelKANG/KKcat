import Foundation
import AppKit
import CoreGraphics

/// Draggable app-bundle card that writes `Bundle.main.bundleURL` (`public.file-url`)
/// onto the dragging pasteboard so the user can drag `kkPaw.app` directly into
/// macOS System Settings -> Privacy & Security -> Input Monitoring.
private final class DraggableAppWellView: NSView, NSDraggingSource {
    private let iconView = NSImageView()
    private let nameLabel = NSTextField(labelWithString: "kkPaw.app")
    private let hintBadge = NSTextField(labelWithString: "按住拖入上方 ↗")
    private var mouseDownEvent: NSEvent?
    private var mouseDownPoint: CGPoint = .zero
    private var isHovered = false { didSet { needsDisplay = true } }
    private var isPressed = false { didSet { needsDisplay = true } }
    private var trackingAreaRef: NSTrackingArea?

    var onNudgeBounce: (() -> Void)?
    var onDropAccepted: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 12
        setupSubviews()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        layer?.cornerRadius = 12
        setupSubviews()
    }

    func updateLanguage(isEnglish: Bool) {
        hintBadge.stringValue = isEnglish ? "Drag above ↗" : "按住拖入上方 ↗"
    }

    private func setupSubviews() {
        let appIcon = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
        appIcon.size = NSSize(width: 44, height: 44)
        iconView.image = appIcon
        iconView.imageScaling = .scaleProportionallyUpOrDown
        iconView.translatesAutoresizingMaskIntoConstraints = false
        // Prevent NSImageView from intercepting mouse events meant for our drag source
        iconView.unregisterDraggedTypes()

        nameLabel.font = .systemFont(ofSize: 12.5, weight: .semibold)
        nameLabel.textColor = .white
        nameLabel.translatesAutoresizingMaskIntoConstraints = false

        hintBadge.font = .systemFont(ofSize: 11, weight: .medium)
        hintBadge.textColor = NSColor(calibratedRed: 0.78, green: 0.96, blue: 0.34, alpha: 0.95)
        hintBadge.translatesAutoresizingMaskIntoConstraints = false

        let textStack = NSStackView(views: [nameLabel, hintBadge])
        textStack.orientation = .vertical
        textStack.alignment = .leading
        textStack.spacing = 2
        textStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(iconView)
        addSubview(textStack)

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            iconView.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 44),
            iconView.heightAnchor.constraint(equalToConstant: 44),

            textStack.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 9),
            textStack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -10),
            textStack.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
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
        addCursorRect(bounds, cursor: isPressed ? .closedHand : .openHand)
    }

    override func mouseEntered(with event: NSEvent) {
        isHovered = true
        NSCursor.openHand.set()
    }

    override func mouseExited(with event: NSEvent) {
        isHovered = false
        if !isPressed { NSCursor.arrow.set() }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        frame.contains(point) ? self : nil
    }

    override var mouseDownCanMoveWindow: Bool { false }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool {
        true
    }

    override func mouseDown(with event: NSEvent) {
        mouseDownEvent = event
        mouseDownPoint = convert(event.locationInWindow, from: nil)
        isPressed = true
        window?.invalidateCursorRects(for: self)
        NSCursor.closedHand.set()
    }

    override func mouseDragged(with event: NSEvent) {
        guard let startEvent = mouseDownEvent else { return }
        let pt = convert(event.locationInWindow, from: nil)
        guard hypot(pt.x - mouseDownPoint.x, pt.y - mouseDownPoint.y) >= 2.0 else { return }
        mouseDownEvent = nil

        let bundleURL = Bundle.main.bundleURL.standardizedFileURL as NSURL
        let dragItem = NSDraggingItem(pasteboardWriter: bundleURL)

        let dragSize = NSSize(width: 56, height: 56)
        let dragImage = NSImage(size: dragSize, flipped: false) { rect in
            let icon = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
            icon.draw(in: rect)
            return true
        }
        dragItem.setDraggingFrame(NSRect(origin: iconView.frame.origin, size: dragSize), contents: dragImage)

        beginDraggingSession(with: [dragItem], event: startEvent, source: self)
    }

    override func mouseUp(with event: NSEvent) {
        let wasSimpleClick = (mouseDownEvent != nil)
        mouseDownEvent = nil
        isPressed = false
        window?.invalidateCursorRects(for: self)
        NSCursor.openHand.set()
        if wasSimpleClick {
            onNudgeBounce?()
        }
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        context == .outsideApplication ? [.copy, .link, .generic] : [.generic]
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        isPressed = false
        window?.invalidateCursorRects(for: self)
        InputEngine.shared.boostPermissionPolling()
        if operation != [] {
            onDropAccepted?()
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let inset = bounds.insetBy(dx: 1, dy: 1)
        let path = CGPath(roundedRect: inset, cornerWidth: 11, cornerHeight: 11, transform: nil)

        let fillAlpha: CGFloat = isPressed ? 0.24 : (isHovered ? 0.18 : 0.12)
        ctx.addPath(path)
        ctx.setFillColor(NSColor(calibratedWhite: 1.0, alpha: fillAlpha).cgColor)
        ctx.fillPath()

        ctx.saveGState()
        ctx.addPath(path)
        ctx.setLineWidth(1.3)
        ctx.setLineDash(phase: 0, lengths: [5, 3.5])
        let borderColor = isHovered || isPressed
            ? NSColor(calibratedRed: 0.79, green: 0.96, blue: 0.28, alpha: 0.92)
            : NSColor(calibratedWhite: 1.0, alpha: 0.34)
        ctx.setStrokeColor(borderColor.cgColor)
        ctx.strokePath()
        ctx.restoreGState()
    }
}

/// Compact floating companion panel positioned right below macOS System Settings
/// so the user can drag `kkPaw.app` directly into the Input Monitoring list.
final class PermissionGuideWindow: NSPanel {
    var onResetStaleCache: (() -> Void)?
    var onRelaunchApp: (() -> Void)?

    private let dragWell = DraggableAppWellView(frame: .zero)
    private let titleLabel = NSTextField(labelWithString: "")
    private let revealButton = NSButton(title: "", target: nil, action: nil)
    private let resetButton = NSButton(title: "", target: nil, action: nil)
    private let closeButton = NSButton(title: "✕", target: nil, action: nil)
    private let buttonRow = NSStackView()
    private var isClosingWithSuccess = false
    private var dismissGeneration: Int = 0

    init() {
        let panelSize = NSSize(width: 416, height: 82)
        super.init(
            contentRect: NSRect(origin: .zero, size: panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )

        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        isMovableByWindowBackground = true
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]

        buildUI(size: panelSize)
        refreshCopy()
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    private func buildUI(size: NSSize) {
        let effect = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.appearance = NSAppearance(named: .vibrantDark)
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 15
        effect.layer?.masksToBounds = true
        effect.layer?.borderWidth = 1
        effect.layer?.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.16).cgColor
        contentView = effect

        dragWell.translatesAutoresizingMaskIntoConstraints = false
        dragWell.onNudgeBounce = { [weak self] in
            self?.animateDragNudge()
        }
        dragWell.onDropAccepted = { [weak self] in
            self?.hideForAuthenticationPrompt()
        }

        titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.maximumNumberOfLines = 1
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        styleSmallButton(revealButton, target: self, action: #selector(revealInFinder))
        styleSmallButton(resetButton, target: self, action: #selector(resetStaleTapped))

        closeButton.bezelStyle = .inline
        closeButton.isBordered = false
        closeButton.font = .systemFont(ofSize: 12, weight: .bold)
        closeButton.contentTintColor = NSColor(calibratedWhite: 0.72, alpha: 1.0)
        closeButton.target = self
        closeButton.action = #selector(closeTapped)
        closeButton.translatesAutoresizingMaskIntoConstraints = false

        buttonRow.setViews([revealButton, resetButton], in: .leading)
        buttonRow.orientation = .horizontal
        buttonRow.spacing = 8
        buttonRow.translatesAutoresizingMaskIntoConstraints = false

        let rightStack = NSStackView(views: [titleLabel, buttonRow])
        rightStack.orientation = .vertical
        rightStack.alignment = .leading
        rightStack.spacing = 8
        rightStack.translatesAutoresizingMaskIntoConstraints = false

        effect.addSubview(dragWell)
        effect.addSubview(rightStack)
        effect.addSubview(closeButton)

        NSLayoutConstraint.activate([
            dragWell.leadingAnchor.constraint(equalTo: effect.leadingAnchor, constant: 10),
            dragWell.centerYAnchor.constraint(equalTo: effect.centerYAnchor),
            dragWell.widthAnchor.constraint(equalToConstant: 166),
            dragWell.heightAnchor.constraint(equalToConstant: 62),

            rightStack.leadingAnchor.constraint(equalTo: dragWell.trailingAnchor, constant: 10),
            rightStack.trailingAnchor.constraint(equalTo: closeButton.leadingAnchor, constant: -6),
            rightStack.centerYAnchor.constraint(equalTo: effect.centerYAnchor),

            closeButton.topAnchor.constraint(equalTo: effect.topAnchor, constant: 8),
            closeButton.trailingAnchor.constraint(equalTo: effect.trailingAnchor, constant: -8),
            closeButton.widthAnchor.constraint(equalToConstant: 22),
            closeButton.heightAnchor.constraint(equalToConstant: 22)
        ])
    }

    private func styleSmallButton(_ btn: NSButton, target: AnyObject, action: Selector) {
        btn.bezelStyle = .recessed
        btn.controlSize = .small
        btn.font = .systemFont(ofSize: 11, weight: .medium)
        btn.target = target
        btn.action = action
        btn.translatesAutoresizingMaskIntoConstraints = false
    }

    func refreshCopy() {
        guard !isClosingWithSuccess else { return }
        let en = CatSettings.shared.isEnglish
        dragWell.updateLanguage(isEnglish: en)
        titleLabel.stringValue = en
            ? "Drag kkPaw.app into Input Monitoring"
            : "拖左侧图标到上方「输入监控」列表"
        revealButton.title = en ? "Show in Finder" : "在访达显示"
        resetButton.title = en ? "Reset Cache" : "重置旧缓存"
    }

    func presentNearSystemSettings() {
        dismissGeneration += 1
        isClosingWithSuccess = false
        buttonRow.isHidden = false
        InputEngine.shared.isPermissionGuideVisible = true
        refreshCopy()
        positionBelowSystemSettingsOrBottomCenter()
        alphaValue = 0.0
        orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            animator().alphaValue = 1.0
        }
        // Re-snap and keep visible above System Settings once it finishes opening/animating
        let gen = dismissGeneration
        for delay in [0.35, 0.85] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, self.dismissGeneration == gen, self.isVisible, !self.isClosingWithSuccess else { return }
                self.positionBelowSystemSettingsOrBottomCenter(animated: true)
                self.orderFrontRegardless()
            }
        }
    }

    func dismissOnAuthorized() {
        guard isVisible, !isClosingWithSuccess else { return }
        guard !InputEngine.shared.status.needsAttention else { return }
        isClosingWithSuccess = true
        let gen = dismissGeneration
        let en = CatSettings.shared.isEnglish
        titleLabel.stringValue = en ? "✅ Input Monitoring Active" : "✅ 键盘监听已开启"
        buttonRow.isHidden = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) { [weak self] in
            guard let self, self.dismissGeneration == gen, self.isClosingWithSuccess else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.20
                self.animator().alphaValue = 0.0
            }, completionHandler: { [weak self] in
                guard let self, self.dismissGeneration == gen, self.isClosingWithSuccess else { return }
                InputEngine.shared.isPermissionGuideVisible = false
                self.orderOut(nil)
                self.isClosingWithSuccess = false
            })
        }
    }

    private func positionBelowSystemSettingsOrBottomCenter(animated: Bool = false) {
        let defaultScreen = NSScreen.main ?? NSScreen.screens.first
        let defaultVisible = defaultScreen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let size = frame.size
        var targetOrigin = CGPoint(
            x: defaultVisible.midX - size.width * 0.5,
            y: defaultVisible.minY + 34
        )

        if let settingsRect = Self.findSystemSettingsWindowAppKitRect() {
            let screen = NSScreen.screens.first(where: { $0.frame.intersects(settingsRect) }) ?? defaultScreen
            let visible = screen?.visibleFrame ?? defaultVisible
            let rightPaneMinX = settingsRect.minX + 224
            let rightPaneWidth = max(size.width, settingsRect.width - 224)
            let rawX = rightPaneMinX + (rightPaneWidth - size.width) * 0.5
            let targetX = max(visible.minX + 12, min(visible.maxX - size.width - 12, rawX))
            let rawY = settingsRect.minY + 26
            let targetY = max(visible.minY + 12, min(visible.maxY - size.height - 12, rawY))
            targetOrigin = CGPoint(x: targetX, y: targetY)
        }

        if animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.18
                animator().setFrameOrigin(targetOrigin)
            }
        } else {
            setFrameOrigin(targetOrigin)
        }
    }

    private static func findSystemSettingsWindowAppKitRect() -> CGRect? {
        guard let primaryHeight = NSScreen.screens.first?.frame.height,
              let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else {
            return nil
        }
        let settingsApps = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.systempreferences")
            + NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Settings")
        let pids = Set(settingsApps.map(\.processIdentifier))
        guard !pids.isEmpty else { return nil }

        for w in list {
            guard let pid = w[kCGWindowOwnerPID as String] as? pid_t, pids.contains(pid),
                  let layer = w[kCGWindowLayer as String] as? Int, layer == 0,
                  let boundsDict = w[kCGWindowBounds as String] as? [String: Any],
                  let cgRect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary),
                  cgRect.width >= 420, cgRect.height >= 320 else { continue }
            // Convert CoreGraphics top-left Y to AppKit bottom-left Y
            let appKitY = primaryHeight - cgRect.origin.y - cgRect.height
            return CGRect(x: cgRect.origin.x, y: appKitY, width: cgRect.width, height: cgRect.height)
        }
        return nil
    }

    private func animateDragNudge() {
        guard let layer = dragWell.layer else { return }
        let startY = layer.position.y
        let anim = CAKeyframeAnimation(keyPath: "position.y")
        anim.values = [startY, startY + 7, startY - 2, startY + 3, startY]
        anim.duration = 0.36
        layer.add(anim, forKey: "nudge")
    }

    @objc private func revealInFinder() {
        NSWorkspace.shared.activateFileViewerSelecting([Bundle.main.bundleURL])
    }

    @objc private func resetStaleTapped() {
        onResetStaleCache?()
    }

    private func hideForAuthenticationPrompt() {
        dismissGeneration += 1
        isClosingWithSuccess = false
        InputEngine.shared.isPermissionGuideVisible = false
        orderOut(nil)
    }

    @objc private func closeTapped() {
        dismissGeneration += 1
        isClosingWithSuccess = false
        InputEngine.shared.isPermissionGuideVisible = false
        orderOut(nil)
    }
}
