import Foundation
import AppKit
import CoreGraphics

/// Draggable app-bundle card that writes `Bundle.main.bundleURL` (`public.file-url`)
/// onto the dragging pasteboard so the user can drag `KKcat.app` directly into
/// macOS System Settings -> Privacy & Security -> Input Monitoring.
private final class DraggableAppWellView: NSView, NSDraggingSource {
    private let iconView = NSImageView()
    private let nameLabel = NSTextField(labelWithString: "KKcat.app")
    private let hintBadge = NSTextField(labelWithString: "按住拖入上方列表 ↗")
    private var mouseDownEvent: NSEvent?
    private var mouseDownPoint: CGPoint = .zero
    private var isHovered = false { didSet { needsDisplay = true } }
    private var isPressed = false { didSet { needsDisplay = true } }
    private var trackingAreaRef: NSTrackingArea?

    var onNudgeBounce: (() -> Void)?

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
        hintBadge.stringValue = isEnglish ? "Drag into list above ↗" : "按住拖入上方列表 ↗"
    }

    private func setupSubviews() {
        let appIcon = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
        appIcon.size = NSSize(width: 52, height: 52)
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
        textStack.spacing = 3
        textStack.translatesAutoresizingMaskIntoConstraints = false

        addSubview(iconView)
        addSubview(textStack)

        NSLayoutConstraint.activate([
            iconView.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 12),
            iconView.centerYAnchor.constraint(equalTo: centerYAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 52),
            iconView.heightAnchor.constraint(equalToConstant: 52),

            textStack.leadingAnchor.constraint(equalTo: iconView.trailingAnchor, constant: 10),
            textStack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -12),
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
        guard hypot(pt.x - mouseDownPoint.x, pt.y - mouseDownPoint.y) >= 2.5 else { return }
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
/// so the user can drag `KKcat.app` directly into the Input Monitoring list.
final class PermissionGuideWindow: NSPanel {
    var onResetStaleCache: (() -> Void)?
    var onRelaunchApp: (() -> Void)?

    private let dragWell = DraggableAppWellView(frame: .zero)
    private let titleLabel = NSTextField(labelWithString: "")
    private let subtitleLabel = NSTextField(labelWithString: "")
    private let revealButton = NSButton(title: "", target: nil, action: nil)
    private let resetButton = NSButton(title: "", target: nil, action: nil)
    private let closeButton = NSButton(title: "✕", target: nil, action: nil)
    private var isClosingWithSuccess = false

    init() {
        let panelSize = NSSize(width: 470, height: 108)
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
        level = .statusBar
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]

        buildUI(size: panelSize)
        refreshCopy()
    }

    override var canBecomeKey: Bool { true }

    private func buildUI(size: NSSize) {
        let effect = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.appearance = NSAppearance(named: .vibrantDark)
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 16
        effect.layer?.masksToBounds = true
        effect.layer?.borderWidth = 1
        effect.layer?.borderColor = NSColor(calibratedWhite: 1.0, alpha: 0.16).cgColor
        contentView = effect

        dragWell.translatesAutoresizingMaskIntoConstraints = false
        dragWell.onNudgeBounce = { [weak self] in
            self?.animateDragNudge()
        }

        titleLabel.font = .systemFont(ofSize: 13.5, weight: .semibold)
        titleLabel.textColor = .white
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        subtitleLabel.font = .systemFont(ofSize: 11.5, weight: .regular)
        subtitleLabel.textColor = NSColor(calibratedWhite: 0.82, alpha: 1.0)
        subtitleLabel.maximumNumberOfLines = 2
        subtitleLabel.cell?.wraps = true
        subtitleLabel.translatesAutoresizingMaskIntoConstraints = false

        styleSmallButton(revealButton, target: self, action: #selector(revealInFinder))
        styleSmallButton(resetButton, target: self, action: #selector(resetStaleTapped))

        closeButton.bezelStyle = .inline
        closeButton.isBordered = false
        closeButton.font = .systemFont(ofSize: 12, weight: .bold)
        closeButton.contentTintColor = NSColor(calibratedWhite: 0.72, alpha: 1.0)
        closeButton.target = self
        closeButton.action = #selector(closeTapped)
        closeButton.translatesAutoresizingMaskIntoConstraints = false

        let buttonRow = NSStackView(views: [revealButton, resetButton])
        buttonRow.orientation = .horizontal
        buttonRow.spacing = 8
        buttonRow.translatesAutoresizingMaskIntoConstraints = false

        let rightStack = NSStackView(views: [titleLabel, subtitleLabel, buttonRow])
        rightStack.orientation = .vertical
        rightStack.alignment = .leading
        rightStack.spacing = 5
        rightStack.translatesAutoresizingMaskIntoConstraints = false

        effect.addSubview(dragWell)
        effect.addSubview(rightStack)
        effect.addSubview(closeButton)

        NSLayoutConstraint.activate([
            dragWell.leadingAnchor.constraint(equalTo: effect.leadingAnchor, constant: 14),
            dragWell.centerYAnchor.constraint(equalTo: effect.centerYAnchor),
            dragWell.widthAnchor.constraint(equalToConstant: 194),
            dragWell.heightAnchor.constraint(equalToConstant: 78),

            rightStack.leadingAnchor.constraint(equalTo: dragWell.trailingAnchor, constant: 14),
            rightStack.trailingAnchor.constraint(equalTo: closeButton.leadingAnchor, constant: -6),
            rightStack.centerYAnchor.constraint(equalTo: effect.centerYAnchor),

            closeButton.topAnchor.constraint(equalTo: effect.topAnchor, constant: 10),
            closeButton.trailingAnchor.constraint(equalTo: effect.trailingAnchor, constant: -10),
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
            ? "Drag KKcat into Input Monitoring"
            : "把左侧图标拖进「输入监控」列表"
        subtitleLabel.stringValue = en
            ? "Drop onto the System Settings list above and make sure the switch is ON."
            : "直接拖入上方系统设置列表并确认开关打开即可生效。"
        revealButton.title = en ? "Show in Finder" : "在访达显示"
        resetButton.title = en ? "Reset Old Grant" : "已开启仍无效？重置"
    }

    func presentNearSystemSettings() {
        isClosingWithSuccess = false
        refreshCopy()
        positionBelowSystemSettingsOrBottomCenter()
        alphaValue = 0.0
        orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.18
            animator().alphaValue = 1.0
        }
        // Re-snap once System Settings finishes opening/animating its window
        for delay in [0.35, 0.85] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self, self.isVisible, !self.isClosingWithSuccess else { return }
                self.positionBelowSystemSettingsOrBottomCenter(animated: true)
            }
        }
    }

    func dismissOnAuthorized() {
        guard isVisible, !isClosingWithSuccess else { return }
        isClosingWithSuccess = true
        let en = CatSettings.shared.isEnglish
        titleLabel.stringValue = en ? "✅ Input Monitoring Active!" : "✅ 键盘监听已成功开启！"
        subtitleLabel.stringValue = en ? "All set — closing helper..." : "已实时生效，小猫可以正常打字啦！"
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) { [weak self] in
            guard let self else { return }
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.20
                self.animator().alphaValue = 0.0
            }, completionHandler: {
                self.orderOut(nil)
                self.isClosingWithSuccess = false
            })
        }
    }

    private func positionBelowSystemSettingsOrBottomCenter(animated: Bool = false) {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let size = frame.size
        var targetOrigin = CGPoint(
            x: visible.midX - size.width * 0.5,
            y: visible.minY + 34
        )

        if let settingsRect = Self.findSystemSettingsWindowAppKitRect() {
            let centeredX = max(visible.minX + 16, min(visible.maxX - size.width - 16, settingsRect.midX - size.width * 0.5))
            let belowY = settingsRect.minY - size.height - 12
            if belowY >= visible.minY + 10 {
                targetOrigin = CGPoint(x: centeredX, y: belowY)
            } else {
                // Overlap slightly below the bottom rim of System Settings without covering its list rows
                targetOrigin = CGPoint(x: centeredX, y: max(visible.minY + 14, settingsRect.minY - 22))
            }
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

    @objc private func closeTapped() {
        InputEngine.shared.isPermissionGuideVisible = false
        orderOut(nil)
    }
}
