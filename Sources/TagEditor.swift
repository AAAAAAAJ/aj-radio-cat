import AppKit

final class NameTagButton: NSButton {
    var plate: TagLayout?
    private var over = false
    private var tracking: NSTrackingArea?
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: .pointingHand)
    }
    override func updateTrackingAreas() {
        if let a = tracking { removeTrackingArea(a) }
        let a = NSTrackingArea(
            rect: bounds, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect], owner: self)
        tracking = a
        addTrackingArea(a)
        super.updateTrackingAreas()
    }
    override func mouseEntered(with event: NSEvent) {
        over = true
        needsDisplay = true
    }
    override func mouseExited(with event: NSEvent) {
        over = false
        needsDisplay = true
    }
    override func draw(_ dirtyRect: NSRect) { plate?.draw(in: bounds, hover: over, pressed: isHighlighted) }
    override func rightMouseDown(with event: NSEvent) { (superview as? Cat)?.desk?.menu() }
    func configure(_ value: CatProfile, coat: Coat, width: N) {
        let layout = TagLayout(value, coat: coat, width: width)
        plate = layout
        let f = layout.frame(width)
        if frame != f { frame = f }
        let help = value.text + " · 点这里编辑猫名、主人和字体"
        toolTip = help
        setAccessibilityLabel(help)
        needsDisplay = true
    }
}

final class TagPreview: NSView {
    var profile = CatProfile()
    var coat: Coat = .orange
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        let tag = TagLayout(profile, coat: coat, width: 166)
        rr(0, 0, bounds.width, bounds.height, 15, 0xF7F2E5)
        group(8, 5, 0, 0.49) { coat.draw(0, false, false, 0) }
        let x: N = 108
        let bodyWidth = bounds.width - x
        tag.draw(in: NSRect(x: x + (bodyWidth - tag.width) / 2, y: 34, width: tag.width, height: tag.height))
    }
}

final class TagForm: NSView {
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) {
        NSColor.windowBackgroundColor.setFill()
        dirtyRect.fill()
    }
}

final class NameEditor: NSPanel, NSTextFieldDelegate {
    let coat: Coat
    let preview = TagPreview()
    let nickname = NSTextField()
    let owner = NSTextField()
    let fontPicker = NSPopUpButton(frame: .zero, pullsDown: false)
    let saveButton = NSButton(title: "保存", target: nil, action: nil)
    let note = NSTextField(labelWithString: "")
    var onSave: ((CatProfile) -> Void)?
    override var canBecomeKey: Bool { true }
    init(coat: Coat, profile: CatProfile, onSave: @escaping (CatProfile) -> Void) {
        self.coat = coat
        self.onSave = onSave
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 344, height: 347), styleMask: [.titled, .closable],
            backing: .buffered, defer: false)
        title = "编辑猫咪名牌"
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        isFloatingPanel = true
        level = .floating
        collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        let form = TagForm(frame: NSRect(x: 0, y: 0, width: 344, height: 347))
        contentView = form
        func add(_ item: NSView, _ x: N, _ y: N, _ w: N, _ h: N) {
            item.frame = NSRect(x: x, y: y, width: w, height: h)
            form.addSubview(item)
        }
        func caption(_ str: String, _ y: N) {
            let f = NSTextField(labelWithString: str)
            f.font = NSFont.systemFont(ofSize: 13, weight: .medium)
            add(f, 21, y, 60, 20)
        }
        preview.coat = coat
        add(preview, 20, 15, 304, 96)
        caption("猫名", 134)
        caption("主人", 176)
        caption("字体", 218)
        for (i, pair) in [(nickname, "猫咪的昵称"), (owner, "你的昵称（选填）")].enumerated() {
            let (f, s) = pair
            f.delegate = self
            f.placeholderString = s
            f.bezelStyle = .roundedBezel
            f.font = NSFont.systemFont(ofSize: 14)
            f.usesSingleLineMode = true
            f.lineBreakMode = .byTruncatingTail
            f.setAccessibilityLabel(s)
            add(f, 78, N(126 + 42 * i), 246, 30)
        }
        for face in TagFace.allCases { fontPicker.addItem(withTitle: face.label) }
        fontPicker.target = self
        fontPicker.action = #selector(refresh)
        fontPicker.setAccessibilityLabel("这只猫的名牌字体")
        add(fontPicker, 76, 210, 251, 32)
        note.textColor = .secondaryLabelColor
        note.font = NSFont.systemFont(ofSize: 12)
        add(note, 21, 249, 303, 35)
        note.maximumNumberOfLines = 2
        note.lineBreakMode = .byWordWrapping
        let cancel = NSButton(title: "取消", target: self, action: #selector(cancelEdit))
        let reset = NSButton(title: "恢复默认", target: self, action: #selector(resetProfile))
        saveButton.target = self
        saveButton.action = #selector(saveProfile)
        for b in [reset, cancel, saveButton] { b.bezelStyle = .rounded }
        saveButton.keyEquivalent = "\r"
        cancel.keyEquivalent = "\u{1b}"
        add(reset, 14, 296, 96, 32)
        add(cancel, 174, 296, 72, 32)
        add(saveButton, 249, 296, 81, 32)
        defaultButtonCell = saveButton.cell as? NSButtonCell
        nickname.nextKeyView = owner
        owner.nextKeyView = fontPicker
        fontPicker.nextKeyView = saveButton
        saveButton.nextKeyView = nickname
        setFields(profile)
    }
    func setFields(_ profile: CatProfile) {
        nickname.stringValue = profile.nickname
        owner.stringValue = profile.owner
        fontPicker.selectItem(at: TagFace.allCases.firstIndex(of: profile.face) ?? 0)
        refresh()
    }
    var value: CatProfile {
        let face = TagFace.allCases[max(0, fontPicker.indexOfSelectedItem)]
        return CatProfile(owner: owner.stringValue, nickname: nickname.stringValue, face: face)
    }
    func controlTextDidChange(_ note: Notification) { refresh() }
    @objc func refresh() {
        let p = value
        preview.profile = p
        preview.needsDisplay = true
        let long = owner.stringValue.count > 32 || nickname.stringValue.count > 32
        let empty = p.owner.isEmpty && p.nickname.isEmpty
        saveButton.isEnabled = !long && !empty
        if empty {
            note.stringValue = "猫名和主人至少填一项。"
        } else if long {
            note.stringValue = "猫名和主人各最多 32 个字。"
        } else if p.text.count > 9 {
            note.stringValue = "名字较长时，鼠标停在名牌上就能看全。"
        } else {
            note.stringValue = "可以只填主人。名牌保存在这台 Mac 上。"
        }
    }
    @objc func resetProfile() {
        makeFirstResponder(nil)
        setFields(coat.initialProfile)
    }
    @objc func cancelEdit() { close() }
    @objc func saveProfile() {
        makeFirstResponder(nil)
        refresh()
        guard saveButton.isEnabled else { return }
        onSave?(value)
        close()
    }
    override func cancelOperation(_ sender: Any?) { cancelEdit() }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        // An accessory application has no Edit menu for standard field shortcuts.
        if event.modifierFlags.intersection(.deviceIndependentFlagsMask) == [.command],
            let input = firstResponder as? NSTextView
        {
            switch event.charactersIgnoringModifiers {
            case "a":
                input.selectAll(nil)
                return true
            case "c":
                input.copy(nil)
                return true
            case "v":
                input.paste(nil)
                return true
            case "x":
                input.cut(nil)
                return true
            case "z":
                input.undoManager?.undo()
                return true
            case "w":
                close()
                return true
            default: break
            }
        }
        return super.performKeyEquivalent(with: event)
    }
    func present(near pet: NSWindow) {
        if let safe = pet.screen?.visibleFrame {
            let p = pet.frame
            let dx: N = p.midX > safe.midX ? p.minX - frame.width - 10 : p.maxX + 10
            let x = clamp(dx, safe.minX + 6, safe.maxX - frame.width - 6)
            let y = clamp(p.midY - frame.height / 2, safe.minY + 6, safe.maxY - frame.height - 6)
            setFrameOrigin(pt(x, y))
        } else {
            center()
        }
        NSApp.activate(ignoringOtherApps: true)
        makeKeyAndOrderFront(nil)
        makeFirstResponder(nickname)
        nickname.selectText(nil)
    }
}

extension Desk {
    @objc func editTag() {
        if let old = editor, old.isVisible {
            old.makeKeyAndOrderFront(nil)
            return
        }
        let target = cat.coat
        let new = NameEditor(coat: target, profile: cat.choice.profile(target)) { [weak self] value in
            guard let self = self else { return }
            self.cat.choice.save(value, for: target)
            self.cat.refreshButtons()
            self.update()
        }
        editor = new
        new.present(near: pet)
    }
    func toggleTags() {
        let previous = pet.frame
        cat.choice.tagVisible.toggle()
        let h = cat.choice.windowHeight(size)
        pet.setFrame(rect(previous.minX, previous.maxY - h, size, h), display: true)
        cat.refreshButtons()
        keepVisible()
        remember()
        update()
    }
}
