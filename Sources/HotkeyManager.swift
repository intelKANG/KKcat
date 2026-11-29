import Foundation
import AppKit
import Carbon

// MARK: - HotkeyCombo

struct HotkeyCombo: Equatable {
    let keyCode: UInt16
    let modifiers: NSEvent.ModifierFlags

    static let relevantModifierMask: NSEvent.ModifierFlags = [.control, .option, .shift, .command]

    /// Default global hotkey: ⌃⌥P (Control + Option + P, keyCode 35 = kVK_ANSI_P)
    static let defaultToggleVisibility = HotkeyCombo(
        keyCode: UInt16(kVK_ANSI_P),
        modifiers: [.control, .option]
    )

    init(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) {
        self.keyCode = keyCode
        self.modifiers = modifiers.intersection(Self.relevantModifierMask)
    }

    var carbonModifiers: UInt32 {
        var result: UInt32 = 0
        if modifiers.contains(.command) { result |= UInt32(cmdKey) }
        if modifiers.contains(.option)  { result |= UInt32(optionKey) }
        if modifiers.contains(.control) { result |= UInt32(controlKey) }
        if modifiers.contains(.shift)   { result |= UInt32(shiftKey) }
        return result
    }

    var displayString: String {
        var s = ""
        if modifiers.contains(.control) { s += "⌃" }
        if modifiers.contains(.option)  { s += "⌥" }
        if modifiers.contains(.shift)   { s += "⇧" }
        if modifiers.contains(.command) { s += "⌘" }
        s += Self.displayKeyName(for: keyCode)
        return s
    }

    var menuKeyEquivalent: String {
        Self.menuKeyEquivalent(for: keyCode)
    }

    var menuKeyEquivalentModifierMask: NSEvent.ModifierFlags {
        modifiers.intersection(Self.relevantModifierMask)
    }

    static func isModifierKeyCode(_ keyCode: UInt16) -> Bool {
        switch Int(keyCode) {
        case kVK_Command, kVK_RightCommand,
             kVK_Shift, kVK_RightShift,
             kVK_Option, kVK_RightOption,
             kVK_Control, kVK_RightControl,
             kVK_CapsLock, kVK_Function:
            return true
        default:
            return false
        }
    }

    static func displayKeyName(for keyCode: UInt16) -> String {
        switch Int(keyCode) {
        case kVK_ANSI_A: return "A"
        case kVK_ANSI_B: return "B"
        case kVK_ANSI_C: return "C"
        case kVK_ANSI_D: return "D"
        case kVK_ANSI_E: return "E"
        case kVK_ANSI_F: return "F"
        case kVK_ANSI_G: return "G"
        case kVK_ANSI_H: return "H"
        case kVK_ANSI_I: return "I"
        case kVK_ANSI_J: return "J"
        case kVK_ANSI_K: return "K"
        case kVK_ANSI_L: return "L"
        case kVK_ANSI_M: return "M"
        case kVK_ANSI_N: return "N"
        case kVK_ANSI_O: return "O"
        case kVK_ANSI_P: return "P"
        case kVK_ANSI_Q: return "Q"
        case kVK_ANSI_R: return "R"
        case kVK_ANSI_S: return "S"
        case kVK_ANSI_T: return "T"
        case kVK_ANSI_U: return "U"
        case kVK_ANSI_V: return "V"
        case kVK_ANSI_W: return "W"
        case kVK_ANSI_X: return "X"
        case kVK_ANSI_Y: return "Y"
        case kVK_ANSI_Z: return "Z"

        case kVK_ANSI_0: return "0"
        case kVK_ANSI_1: return "1"
        case kVK_ANSI_2: return "2"
        case kVK_ANSI_3: return "3"
        case kVK_ANSI_4: return "4"
        case kVK_ANSI_5: return "5"
        case kVK_ANSI_6: return "6"
        case kVK_ANSI_7: return "7"
        case kVK_ANSI_8: return "8"
        case kVK_ANSI_9: return "9"

        case kVK_ANSI_Minus:        return "-"
        case kVK_ANSI_Equal:        return "="
        case kVK_ANSI_LeftBracket:  return "["
        case kVK_ANSI_RightBracket: return "]"
        case kVK_ANSI_Backslash:    return "\\"
        case kVK_ANSI_Semicolon:    return ";"
        case kVK_ANSI_Quote:        return "'"
        case kVK_ANSI_Comma:        return ","
        case kVK_ANSI_Period:       return "."
        case kVK_ANSI_Slash:        return "/"
        case kVK_ANSI_Grave:        return "`"

        case kVK_Space:         return "Space"
        case kVK_Return:        return "↩"
        case kVK_Tab:           return "⇥"
        case kVK_Delete:        return "⌫"
        case kVK_ForwardDelete: return "⌦"
        case kVK_Escape:        return "⎋"

        case kVK_LeftArrow:  return "←"
        case kVK_RightArrow: return "→"
        case kVK_UpArrow:    return "↑"
        case kVK_DownArrow:  return "↓"
        case kVK_Home:       return "↖"
        case kVK_End:        return "↘"
        case kVK_PageUp:     return "⇞"
        case kVK_PageDown:   return "⇟"

        case kVK_F1:  return "F1"
        case kVK_F2:  return "F2"
        case kVK_F3:  return "F3"
        case kVK_F4:  return "F4"
        case kVK_F5:  return "F5"
        case kVK_F6:  return "F6"
        case kVK_F7:  return "F7"
        case kVK_F8:  return "F8"
        case kVK_F9:  return "F9"
        case kVK_F10: return "F10"
        case kVK_F11: return "F11"
        case kVK_F12: return "F12"
        case kVK_F13: return "F13"
        case kVK_F14: return "F14"
        case kVK_F15: return "F15"
        case kVK_F16: return "F16"
        case kVK_F17: return "F17"
        case kVK_F18: return "F18"
        case kVK_F19: return "F19"
        case kVK_F20: return "F20"

        default:
            return "Key\(keyCode)"
        }
    }

    static func menuKeyEquivalent(for keyCode: UInt16) -> String {
        switch Int(keyCode) {
        case kVK_ANSI_A: return "a"
        case kVK_ANSI_B: return "b"
        case kVK_ANSI_C: return "c"
        case kVK_ANSI_D: return "d"
        case kVK_ANSI_E: return "e"
        case kVK_ANSI_F: return "f"
        case kVK_ANSI_G: return "g"
        case kVK_ANSI_H: return "h"
        case kVK_ANSI_I: return "i"
        case kVK_ANSI_J: return "j"
        case kVK_ANSI_K: return "k"
        case kVK_ANSI_L: return "l"
        case kVK_ANSI_M: return "m"
        case kVK_ANSI_N: return "n"
        case kVK_ANSI_O: return "o"
        case kVK_ANSI_P: return "p"
        case kVK_ANSI_Q: return "q"
        case kVK_ANSI_R: return "r"
        case kVK_ANSI_S: return "s"
        case kVK_ANSI_T: return "t"
        case kVK_ANSI_U: return "u"
        case kVK_ANSI_V: return "v"
        case kVK_ANSI_W: return "w"
        case kVK_ANSI_X: return "x"
        case kVK_ANSI_Y: return "y"
        case kVK_ANSI_Z: return "z"

        case kVK_ANSI_0: return "0"
        case kVK_ANSI_1: return "1"
        case kVK_ANSI_2: return "2"
        case kVK_ANSI_3: return "3"
        case kVK_ANSI_4: return "4"
        case kVK_ANSI_5: return "5"
        case kVK_ANSI_6: return "6"
        case kVK_ANSI_7: return "7"
        case kVK_ANSI_8: return "8"
        case kVK_ANSI_9: return "9"

        case kVK_ANSI_Minus:        return "-"
        case kVK_ANSI_Equal:        return "="
        case kVK_ANSI_LeftBracket:  return "["
        case kVK_ANSI_RightBracket: return "]"
        case kVK_ANSI_Backslash:    return "\\"
        case kVK_ANSI_Semicolon:    return ";"
        case kVK_ANSI_Quote:        return "'"
        case kVK_ANSI_Comma:        return ","
        case kVK_ANSI_Period:       return "."
        case kVK_ANSI_Slash:        return "/"
        case kVK_ANSI_Grave:        return "`"

        case kVK_Space:         return " "
        case kVK_Return:        return "\r"
        case kVK_Tab:           return "\t"
        case kVK_Delete:        return String(UnicodeScalar(NSBackspaceCharacter)!)
        case kVK_ForwardDelete: return String(UnicodeScalar(NSDeleteFunctionKey)!)
        case kVK_LeftArrow:     return String(UnicodeScalar(NSLeftArrowFunctionKey)!)
        case kVK_RightArrow:    return String(UnicodeScalar(NSRightArrowFunctionKey)!)
        case kVK_UpArrow:       return String(UnicodeScalar(NSUpArrowFunctionKey)!)
        case kVK_DownArrow:     return String(UnicodeScalar(NSDownArrowFunctionKey)!)
        case kVK_Home:          return String(UnicodeScalar(NSHomeFunctionKey)!)
        case kVK_End:           return String(UnicodeScalar(NSEndFunctionKey)!)
        case kVK_PageUp:        return String(UnicodeScalar(NSPageUpFunctionKey)!)
        case kVK_PageDown:      return String(UnicodeScalar(NSPageDownFunctionKey)!)

        case kVK_F1:  return String(UnicodeScalar(NSF1FunctionKey)!)
        case kVK_F2:  return String(UnicodeScalar(NSF2FunctionKey)!)
        case kVK_F3:  return String(UnicodeScalar(NSF3FunctionKey)!)
        case kVK_F4:  return String(UnicodeScalar(NSF4FunctionKey)!)
        case kVK_F5:  return String(UnicodeScalar(NSF5FunctionKey)!)
        case kVK_F6:  return String(UnicodeScalar(NSF6FunctionKey)!)
        case kVK_F7:  return String(UnicodeScalar(NSF7FunctionKey)!)
        case kVK_F8:  return String(UnicodeScalar(NSF8FunctionKey)!)
        case kVK_F9:  return String(UnicodeScalar(NSF9FunctionKey)!)
        case kVK_F10: return String(UnicodeScalar(NSF10FunctionKey)!)
        case kVK_F11: return String(UnicodeScalar(NSF11FunctionKey)!)
        case kVK_F12: return String(UnicodeScalar(NSF12FunctionKey)!)
        case kVK_F13: return String(UnicodeScalar(NSF13FunctionKey)!)
        case kVK_F14: return String(UnicodeScalar(NSF14FunctionKey)!)
        case kVK_F15: return String(UnicodeScalar(NSF15FunctionKey)!)
        case kVK_F16: return String(UnicodeScalar(NSF16FunctionKey)!)
        case kVK_F17: return String(UnicodeScalar(NSF17FunctionKey)!)
        case kVK_F18: return String(UnicodeScalar(NSF18FunctionKey)!)
        case kVK_F19: return String(UnicodeScalar(NSF19FunctionKey)!)
        case kVK_F20: return String(UnicodeScalar(NSF20FunctionKey)!)

        default:
            return ""
        }
    }
}

// MARK: - HotkeyManager

final class HotkeyManager {
    static let shared = HotkeyManager()

    private static let enabledKey   = "toggleVisibilityHotkeyEnabled"
    private static let keyCodeKey   = "toggleVisibilityHotkeyKeyCode"
    private static let modifiersKey = "toggleVisibilityHotkeyModifiers"

    private static let hotKeySignature: OSType = 0x4B4B5057 // 'KKPW'
    private static let hotKeyID: UInt32 = 1

    var onToggleVisibility: (() -> Void)?

    private var eventHandlerRef: EventHandlerRef?
    private var hotKeyRef: EventHotKeyRef?
    private var isSuspendedForRecording = false

    private(set) var currentHotkey: HotkeyCombo?

    private init() {
        loadFromDefaults()
    }

    private func loadFromDefaults() {
        let d = UserDefaults.standard
        if d.object(forKey: Self.enabledKey) == nil {
            currentHotkey = .defaultToggleVisibility
            return
        }
        guard d.bool(forKey: Self.enabledKey) else {
            currentHotkey = nil
            return
        }
        let code = d.object(forKey: Self.keyCodeKey) != nil
            ? UInt16(d.integer(forKey: Self.keyCodeKey))
            : HotkeyCombo.defaultToggleVisibility.keyCode
        let modsRaw: UInt
        if let num = d.object(forKey: Self.modifiersKey) as? NSNumber {
            modsRaw = num.uintValue
        } else {
            modsRaw = HotkeyCombo.defaultToggleVisibility.modifiers.rawValue
        }
        let mods = NSEvent.ModifierFlags(rawValue: modsRaw).intersection(HotkeyCombo.relevantModifierMask)
        if mods.intersection([.command, .option, .control]).isEmpty {
            currentHotkey = .defaultToggleVisibility
        } else {
            currentHotkey = HotkeyCombo(keyCode: code, modifiers: mods)
        }
    }

    private func saveToDefaults() {
        let d = UserDefaults.standard
        if let combo = currentHotkey {
            d.set(true, forKey: Self.enabledKey)
            d.set(Int(combo.keyCode), forKey: Self.keyCodeKey)
            d.set(combo.modifiers.rawValue, forKey: Self.modifiersKey)
        } else {
            d.set(false, forKey: Self.enabledKey)
        }
    }

    func setHotkey(_ combo: HotkeyCombo) {
        currentHotkey = combo
        saveToDefaults()
        if !isSuspendedForRecording {
            reregisterHotKey()
        }
    }

    func clearHotkey() {
        currentHotkey = nil
        saveToDefaults()
        unregisterHotKeyOnly()
    }

    func resetToDefault() {
        setHotkey(.defaultToggleVisibility)
    }

    func suspendForRecording() {
        isSuspendedForRecording = true
        unregisterHotKeyOnly()
    }

    func resumeAfterRecording() {
        isSuspendedForRecording = false
        reregisterHotKey()
    }

    func register() {
        installEventHandlerIfNeeded()
        if !isSuspendedForRecording {
            reregisterHotKey()
        }
    }

    func unregister() {
        unregisterHotKeyOnly()
        if let handler = eventHandlerRef {
            RemoveEventHandler(handler)
            eventHandlerRef = nil
        }
    }

    private func installEventHandlerIfNeeded() {
        guard eventHandlerRef == nil else { return }

        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let callback: EventHandlerUPP = { _, event, _ in
            guard let event else { return noErr }
            var hkID = EventHotKeyID()
            let status = GetEventParameter(
                event,
                EventParamName(kEventParamDirectObject),
                EventParamType(typeEventHotKeyID),
                nil,
                MemoryLayout<EventHotKeyID>.size,
                nil,
                &hkID
            )
            if status == noErr,
               hkID.signature == HotkeyManager.hotKeySignature,
               hkID.id == HotkeyManager.hotKeyID {
                DispatchQueue.main.async {
                    HotkeyManager.shared.handleHotKeyPressed()
                }
            }
            return noErr
        }

        InstallEventHandler(
            GetApplicationEventTarget(),
            callback,
            1,
            &eventSpec,
            nil,
            &eventHandlerRef
        )
    }

    private func unregisterHotKeyOnly() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
    }

    private func reregisterHotKey() {
        unregisterHotKeyOnly()
        guard let combo = currentHotkey else { return }
        installEventHandlerIfNeeded()
        let hkID = EventHotKeyID(signature: Self.hotKeySignature, id: Self.hotKeyID)
        RegisterEventHotKey(
            UInt32(combo.keyCode),
            combo.carbonModifiers,
            hkID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }

    fileprivate func handleHotKeyPressed() {
        guard !isSuspendedForRecording else { return }
        onToggleVisibility?()
    }
}

// MARK: - HotkeyRecorderPanel

final class HotkeyRecorderPanel: NSPanel, NSWindowDelegate {
    private let promptLabel = NSTextField(labelWithString: "")
    private let shortcutBox = NSView()
    private let shortcutLabel = NSTextField(labelWithString: "")
    private let clearButton = NSButton(title: "", target: nil, action: nil)
    private let resetButton = NSButton(title: "", target: nil, action: nil)
    private let cancelButton = NSButton(title: "", target: nil, action: nil)

    private var keyMonitor: Any?
    private var isFinishing = false

    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 320, height: 142),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        delegate = self

        setupUI()
        refreshCopy()
    }

    private func setupUI() {
        let content = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 142))
        contentView = content

        promptLabel.alignment = .center
        promptLabel.font = NSFont.systemFont(ofSize: 12.5, weight: .regular)
        promptLabel.textColor = .secondaryLabelColor
        promptLabel.lineBreakMode = .byTruncatingTail
        promptLabel.frame = NSRect(x: 16, y: 108, width: 288, height: 20)
        content.addSubview(promptLabel)

        shortcutBox.wantsLayer = true
        shortcutBox.layer?.cornerRadius = 8
        shortcutBox.layer?.borderWidth = 1.5
        shortcutBox.layer?.borderColor = NSColor.controlAccentColor.withAlphaComponent(0.7).cgColor
        shortcutBox.layer?.backgroundColor = NSColor.textBackgroundColor.withAlphaComponent(0.6).cgColor
        shortcutBox.frame = NSRect(x: 24, y: 56, width: 272, height: 42)
        content.addSubview(shortcutBox)

        shortcutLabel.alignment = .center
        shortcutLabel.font = NSFont.systemFont(ofSize: 18, weight: .semibold)
        shortcutLabel.textColor = .labelColor
        shortcutLabel.frame = NSRect(x: 8, y: 9, width: 256, height: 24)
        shortcutBox.addSubview(shortcutLabel)

        clearButton.bezelStyle = .rounded
        clearButton.controlSize = .regular
        clearButton.target = self
        clearButton.action = #selector(handleClear)

        resetButton.bezelStyle = .rounded
        resetButton.controlSize = .regular
        resetButton.target = self
        resetButton.action = #selector(handleReset)

        cancelButton.bezelStyle = .rounded
        cancelButton.controlSize = .regular
        cancelButton.target = self
        cancelButton.action = #selector(handleCancel)

        let stack = NSStackView(views: [clearButton, resetButton, cancelButton])
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.distribution = .gravityAreas
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        content.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: content.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: content.trailingAnchor, constant: -14),
            stack.centerXAnchor.constraint(equalTo: content.centerXAnchor),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -14),
            stack.heightAnchor.constraint(equalToConstant: 28)
        ])
    }

    func refreshCopy() {
        title = L10n.hotkeyRecorderTitle
        promptLabel.stringValue = L10n.hotkeyRecorderPrompt
        promptLabel.textColor = .secondaryLabelColor
        shortcutLabel.stringValue = HotkeyManager.shared.currentHotkey?.displayString ?? L10n.hotkeyNone
        clearButton.title = L10n.hotkeyClear
        resetButton.title = L10n.hotkeyResetDefault
        cancelButton.title = L10n.cancel
    }

    func present() {
        isFinishing = false
        refreshCopy()
        HotkeyManager.shared.suspendForRecording()
        installKeyMonitor()
        center()
        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
    }

    private func installKeyMonitor() {
        removeKeyMonitor()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.isVisible, !self.isFinishing else { return event }
            return self.handleRecordedKeyEvent(event) ? nil : event
        }
    }

    private func removeKeyMonitor() {
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
    }

    private func handleRecordedKeyEvent(_ event: NSEvent) -> Bool {
        let code = event.keyCode
        let mods = event.modifierFlags.intersection(HotkeyCombo.relevantModifierMask)

        if Int(code) == kVK_Escape && mods.isEmpty {
            handleCancel()
            return true
        }

        if HotkeyCombo.isModifierKeyCode(code) {
            return true
        }

        // Require at least one of Command, Option, or Control so plain typing is never hijacked
        if mods.intersection([.command, .option, .control]).isEmpty {
            promptLabel.stringValue = L10n.hotkeyRecorderModifierHint
            promptLabel.textColor = .systemOrange
            NSSound.beep()
            return true
        }

        let combo = HotkeyCombo(keyCode: code, modifiers: mods)
        isFinishing = true
        shortcutLabel.stringValue = combo.displayString
        promptLabel.stringValue = L10n.hotkeyRecorderSaved
        promptLabel.textColor = .systemGreen
        HotkeyManager.shared.setHotkey(combo)
        removeKeyMonitor()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22) { [weak self] in
            self?.close()
        }
        return true
    }

    @objc private func handleClear() {
        isFinishing = true
        HotkeyManager.shared.clearHotkey()
        close()
    }

    @objc private func handleReset() {
        isFinishing = true
        HotkeyManager.shared.resetToDefault()
        close()
    }

    @objc private func handleCancel() {
        isFinishing = true
        close()
    }

    func windowWillClose(_ notification: Notification) {
        removeKeyMonitor()
        HotkeyManager.shared.resumeAfterRecording()
    }
}
