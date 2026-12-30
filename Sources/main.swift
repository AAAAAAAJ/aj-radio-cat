import AVFoundation
import AppKit
import SwiftUI

class PetWindow: NSPanel {
    // A window shadow follows every strand in a transparent portrait. Disable
    // it on the cutout itself, while keeping the separate player panel elevated.
    func configureCutout() {
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
    }
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
// Only the visible title, art and text act as handles. Sliders remain native.
struct Grip: NSViewRepresentable {
    func makeNSView(context: Context) -> Handle { Handle(frame: .zero) }
    func updateNSView(_ view: Handle, context: Context) {}
    final class Handle: NSView {
        private var start = NSPoint.zero
        private var anchor = NSPoint.zero
        private var moved = false
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override var mouseDownCanMoveWindow: Bool { false }
        override func resetCursorRects() {
            super.resetCursorRects()
            addCursorRect(bounds, cursor: .openHand)
            toolTip = "拖动电台面板"
        }
        override func mouseDown(with event: NSEvent) {
            guard let w = window else { return }
            start = w.convertPoint(toScreen: event.locationInWindow)
            anchor = w.frame.origin
            moved = false
            w.orderFrontRegardless()
            NSCursor.closedHand.set()
        }
        override func mouseDragged(with event: NSEvent) {
            guard let w = window as? PlayerWindow else { return }
            let p = w.convertPoint(toScreen: event.locationInWindow)
            let dx = p.x - start.x
            let dy = p.y - start.y
            if !moved && hypot(dx, dy) < 2 { return }
            moved = true
            w.setFrameOrigin(pt(anchor.x + dx, anchor.y + dy))
            NSCursor.closedHand.set()
        }
        override func mouseUp(with event: NSEvent) {
            if moved { (window as? PlayerWindow)?.savePlace() }
            moved = false
            NSCursor.openHand.set()
            window?.invalidateCursorRects(for: self)
        }
    }
}
// A transparent hit region around the borderless panel. Coordinates in screen
// space keep motion stable while the hosting view changes size under the cursor.
struct Stretch: NSViewRepresentable {
    let x: Int, y: Int
    init(_ x: Int, _ y: Int) {
        self.x = x
        self.y = y
    }
    func makeNSView(context: Context) -> Edge {
        let e = Edge(frame: .zero)
        e.x = x
        e.y = y
        return e
    }
    func updateNSView(_ e: Edge, context: Context) {}
    final class Edge: NSView {
        var x = 0, y = 0
        var seed = NSPoint.zero, box = NSRect.zero, area = NSRect.zero
        var holding = false
        var pointer: NSCursor { x == 0 ? .resizeUpDown : y == 0 ? .resizeLeftRight : .crosshair }
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        override var mouseDownCanMoveWindow: Bool { false }
        override func resetCursorRects() {
            super.resetCursorRects()
            addCursorRect(bounds, cursor: pointer)
            toolTip = "拖动调整窗口大小，双击恢复标准尺寸"
        }
        override func mouseDown(with event: NSEvent) {
            guard let w = window as? PlayerWindow, let frame = (w.screen ?? NSScreen.main)?.visibleFrame
            else { return }
            w.orderFrontRegardless()
            if event.clickCount == 2 {
                holding = false
                w.resetSize()
                return
            }
            seed = w.convertPoint(toScreen: event.locationInWindow)
            box = w.frame
            area = frame.insetBy(dx: 7, dy: 7)
            holding = true
        }
        override func mouseDragged(with event: NSEvent) {
            guard holding, let w = window as? PlayerWindow else { return }
            let p = w.convertPoint(toScreen: event.locationInWindow)
            let width = clamp(box.width + (p.x - seed.x) * CGFloat(x), 360, min(740, area.width))
            let height = clamp(box.height + (p.y - seed.y) * CGFloat(y), min(550, area.height), area.height)
            let left = clamp(x < 0 ? box.maxX - width : box.minX, area.minX, area.maxX - width)
            let bottom = clamp(y < 0 ? box.maxY - height : box.minY, area.minY, area.maxY - height)
            w.setFrame(
                NSRect(
                    x: left.rounded(), y: bottom.rounded(), width: width.rounded(), height: height.rounded()),
                display: true, animate: false)
            pointer.set()
        }
        override func mouseUp(with event: NSEvent) {
            if holding { (window as? PlayerWindow)?.saveSizing() }
            holding = false
            window?.invalidateCursorRects(for: self)
        }
    }
}
struct SizingBorder: View {
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                Stretch(0, 1).frame(height: 9)
                Spacer(minLength: 0)
                Capsule().fill(ink.opacity(0.30)).frame(width: 48, height: 4)
                    .frame(maxWidth: .infinity).frame(height: 16).overlay { Stretch(0, -1) }
            }
            HStack(spacing: 0) {
                Stretch(-1, 0).frame(width: 9)
                Spacer(minLength: 0)
                Stretch(1, 0).frame(width: 9)
            }.padding(.vertical, 16)
            VStack(spacing: 0) {
                HStack {
                    Stretch(-1, 1).frame(width: 22, height: 17)
                    Spacer()
                    Stretch(1, 1).frame(width: 22, height: 17)
                }
                Spacer(minLength: 0)
                HStack {
                    Stretch(-1, -1).frame(width: 22, height: 20)
                    Spacer()
                    Stretch(1, -1).frame(width: 22, height: 20)
                }
            }
        }.accessibilityHidden(true)
    }
}
class PlayerWindow: NSPanel {
    func saveSizing() {
        defaults.set(NSStringFromSize(frame.size), forKey: "panelSize")
        savePlace()
    }
    func resetSize() {
        setFrame(rect(frame.minX, frame.maxY - 550, 360, 550), display: true, animate: false)
        saveSizing()
    }
    func fitBounds(_ a: NSRect) {
        let width = min(frame.width, a.width - 14)
        let height = min(frame.height, a.height - 14)
        if frame.width != width || frame.height != height {
            setFrame(rect(frame.minX, frame.maxY - height, width, height), display: true)
        }
    }
    func savePlace() {
        constrainPlace(frame.origin)
        defaults.set(NSStringFromPoint(frame.origin), forKey: "panelAnchor")
    }
    func constrainPlace(_ p: NSPoint) {
        let box = NSRect(origin: p, size: frame.size)
        func area(_ screen: NSScreen) -> CGFloat {
            let r = box.intersection(screen.visibleFrame)
            return r.isNull ? 0 : r.width * r.height
        }
        guard let candidate = NSScreen.screens.max(by: { area($0) < area($1) }),
            let a = (area(candidate) > 0 ? candidate : NSScreen.main)?.visibleFrame
        else { return }
        fitBounds(a)
        let padX = min(7, max(0, (a.width - frame.width) / 2))
        let padY = min(7, max(0, (a.height - frame.height) / 2))
        setFrameOrigin(
            pt(
                clamp(p.x, a.minX + padX, a.maxX - frame.width - padX),
                min(a.maxY - frame.height - padY, max(a.minY + padY, p.y))))
    }
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
final class Hotspot: NSButton {
    override func draw(_ dirtyRect: NSRect) {}
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func accessibilityPerformPress() -> Bool {
        guard let a = action else { return false }
        return sendAction(a, to: target)
    }
}
final class Cat: NSView {
    let face = Hotspot(frame: .zero), dial = Hotspot(frame: .zero)
    let cycleButton = CycleCatButton(frame: .zero)
    let nameTag = NameTagButton(frame: .zero)
    var choice = CatChoice()
    var coat: Coat { choice.current }
    func applyCoat(_ coat: Coat) {
        choice.select(coat)
        refreshButtons()
        desk?.update()
    }
    @objc func nextCat() { applyCoat(coat.next) }
    func refreshButtons() {
        let tip = "换只猫 · 下一只" + choice.profile(coat.next).text
        cycleButton.toolTip = tip
        cycleButton.setAccessibilityLabel(tip)
        face.setAccessibilityLabel(choice.profile(coat).text + " · 打开或收起歌单")
        nameTag.isHidden = !choice.tagVisible
        needsLayout = true
        needsDisplay = true
    }
    func installButtons() {
        for (b, title, action) in [
            (face, "打开或收起歌单", #selector(pressFace)), (dial, "播放或暂停", #selector(pressDial)),
        ] {
            b.title = ""
            b.isBordered = false
            b.setAccessibilityLabel(title)
            b.target = self
            b.action = action
            b.setAccessibilityElement(true)
            b.setAccessibilityRole(.button)
            addSubview(b)
        }
        cycleButton.title = ""
        cycleButton.isBordered = false
        cycleButton.setButtonType(.momentaryChange)
        cycleButton.target = self
        cycleButton.action = #selector(nextCat)
        cycleButton.setAccessibilityElement(true)
        cycleButton.setAccessibilityRole(.button)
        addSubview(cycleButton)
        nameTag.title = ""
        nameTag.isBordered = false
        nameTag.setButtonType(.momentaryChange)
        nameTag.target = self
        nameTag.action = #selector(pressTag)
        nameTag.setAccessibilityElement(true)
        nameTag.setAccessibilityRole(.button)
        addSubview(nameTag)
        refreshButtons()
    }
    override func layout() {
        super.layout()
        let z = bounds.width / 200
        face.frame = NSRect(x: 39 * z, y: 12 * z, width: 121 * z, height: 80 * z)
        let d = coat.dial
        let r = coat.reach
        dial.frame = NSRect(x: (d.x - r) * z, y: (d.y - r) * z, width: 2 * r * z, height: 2 * r * z)
        cycleButton.frame = CycleCatButton.target(bounds.width)
        if !nameTag.isHidden {
            nameTag.configure(choice.profile(coat), coat: coat, width: bounds.width)
        }
    }
    @objc func pressTag() { desk?.editTag() }
    @objc func pressFace() {
        grin = ProcessInfo.processInfo.systemUptime + 0.34
        desk?.togglePane()
    }
    @objc func pressDial() {
        grin = ProcessInfo.processInfo.systemUptime + 0.34
        desk?.radio.toggle()
    }

    weak var desk: Desk?
    var clock: Timer?
    var hover = false, dragged = false
    var start = NSPoint.zero, origin = NSPoint.zero, look: CGFloat = 0
    var last: TimeInterval = 0, grin: TimeInterval = 0
    var area: NSTrackingArea?
    override var isFlipped: Bool { true }
    override var isOpaque: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func updateTrackingAreas() {
        if let a = area { removeTrackingArea(a) }
        let a = NSTrackingArea(
            rect: bounds, options: [.activeAlways, .mouseEnteredAndExited, .mouseMoved, .inVisibleRect],
            owner: self)
        area = a
        addTrackingArea(a)
        super.updateTrackingAreas()
    }
    func animate() {
        let fast = (desk?.radio.playing ?? false) || hover
        let interval: TimeInterval = fast ? 1 / 24 : 1 / 8
        if clock?.timeInterval == interval { return }
        clock?.invalidate()
        clock = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            guard let self = self, self.window?.isVisible == true else { return }
            self.needsDisplay = true
        }
        clock?.tolerance = interval * 0.25
    }
    override func draw(_ dirtyRect: NSRect) {
        guard let r = desk?.radio else { return }
        NSGraphicsContext.current?.cgContext.clear(bounds)
        let t = ProcessInfo.processInfo.systemUptime
        group(0, 0, 0, bounds.width / 200) {
            coat.draw(
                NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? 0 : t, r.playing, hover, r.pulse,
                look, t < grin, r.fresh)
        }
    }
    override func mouseEntered(with e: NSEvent) {
        hover = true
        animate()
    }
    override func mouseExited(with e: NSEvent) {
        hover = false
        look = 0
        animate()
    }
    override func mouseMoved(with e: NSEvent) {
        let p = convert(e.locationInWindow, from: nil)
        look = max(-2, min(2, (p.x / bounds.width - 0.5) * 5))
    }
    override func mouseDown(with e: NSEvent) {
        if e.modifierFlags.contains(.control) {
            desk?.menu()
            return
        }
        start = NSEvent.mouseLocation
        origin = window?.frame.origin ?? .zero
        dragged = false
    }
    override func mouseDragged(with e: NSEvent) {
        let now = NSEvent.mouseLocation
        let dx = now.x - start.x
        let dy = now.y - start.y
        if abs(dx) + abs(dy) > 3 { dragged = true }
        if dragged {
            if defaults.object(forKey: "panelAnchor") != nil { defaults.removeObject(forKey: "panelAnchor") }
            window?.setFrameOrigin(pt(origin.x + dx, origin.y + dy))
            desk?.locate()
        }
    }
    override func mouseUp(with e: NSEvent) {
        if dragged {
            desk?.keepVisible()
            desk?.remember()
            return
        }
        let p = convert(e.locationInWindow, from: nil)
        let z = bounds.width / 200
        grin = ProcessInfo.processInfo.systemUptime + 0.34
        if coat.hitsDial(pt(p.x / z, p.y / z)) {
            pressDial()
        } else if p.y < bounds.width * 0.88 && e.clickCount == 1 {
            pressFace()
        }
    }
    override func rightMouseDown(with e: NSEvent) { desk?.menu() }
}
func clamp(_ v: N, _ low: N, _ high: N) -> N { max(low, min(high, v)) }
class Desk: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let radio = Radio()
    var pet: PetWindow!, panel: PlayerWindow!, cat: Cat!
    var item: NSStatusItem!
    var size: N = 166
    var keepFront = true
    var popup = NSMenu()
    var editor: NameEditor?
    func applicationDidFinishLaunching(_ n: Notification) {
        TagFace.register()
        if CommandLine.arguments.contains("--self-test") {
            selfTest()
            NSApp.terminate(nil)
            return
        }
        if NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "")
            .count > 1
        {
            NSApp.terminate(nil)
            return
        }
        size = N(defaults.object(forKey: "size") as? Double ?? 166)
        keepFront = defaults.object(forKey: "front") as? Bool ?? true
        let chosen = CatChoice(store: defaults)
        pet = PetWindow(
            contentRect: rect(0, 0, size, chosen.windowHeight(size)),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        let wanted = NSSizeFromString(defaults.string(forKey: "panelSize") ?? "{360, 550}")
        panel = PlayerWindow(
            contentRect: rect(0, 0, clamp(wanted.width, 360, 740), max(550, wanted.height)),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        for w in [pet as NSPanel, panel as NSPanel] {
            w.isOpaque = false
            w.backgroundColor = .clear
            w.hidesOnDeactivate = false
            w.isReleasedWhenClosed = false
            w.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            w.level = .floating
            w.isFloatingPanel = true
            w.hasShadow = (w === panel)
            w.animationBehavior = .none
        }
        pet.configureCutout()
        pet.title = "AJ 电台猫"
        panel.title = "AJ 电台猫"
        pet.level = keepFront ? .floating : .normal
        cat = Cat(frame: pet.contentLayoutRect)
        cat.choice = chosen
        cat.desk = self
        cat.setAccessibilityElement(false)
        cat.installButtons()
        pet.contentView = cat
        pet.acceptsMouseMovedEvents = true
        let player = NSHostingView(
            rootView: Pane(
                r: radio, close: { [weak self] in self?.panel.orderOut(nil) },
                actions: { [weak self] in self?.menu() }))
        player.sizingOptions = []
        player.frame = panel.contentLayoutRect
        player.autoresizingMask = [.width, .height]
        panel.contentView = player
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        item.button?.image = NSImage(systemSymbolName: "radio", accessibilityDescription: "AJ 电台猫")
        item.button?.target = self
        item.button?.action = #selector(tray)
        item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        radio.needsUI = { [weak self] in self?.update() }
        radio.start()
        if let p = defaults.string(forKey: "location") {
            var point = NSPointFromString(p)
            if !defaults.bool(forKey: "placedTag") && chosen.tagVisible { point.y -= TagLayout.extra(size) }
            pet.setFrameOrigin(point)
            keepVisible()
        } else {
            home()
        }
        remember()
        pet.orderFrontRegardless()
        cat.animate()
        NotificationCenter.default.addObserver(
            self, selector: #selector(keepVisible), name: NSApplication.didChangeScreenParametersNotification,
            object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
        if !defaults.bool(forKey: "seen-1.1") || CommandLine.arguments.contains("--show") {
            showPane()
            defaults.set(true, forKey: "seen-1.1")
        }
    }
    func update() {
        let title = radio.current?.title ?? "AJ 电台猫"
        let current = cat.map { $0.choice.profile($0.coat).text } ?? "电台猫"
        let help = title + " · " + current + " · 点右下角双箭头换猫，点播放键播放或暂停，点猫看歌单，右键选猫或设置"
        cat?.toolTip = help
        item?.button?.toolTip = help
        cat?.animate()
    }
    @objc func tray() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            menu()
            return
        }
        if !pet.isVisible {
            pet.orderFrontRegardless()
            showPane()
        } else {
            togglePane()
        }
    }
    @objc func wake() {
        keepVisible()
        radio.rescan()
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if pet != nil {
            pet.orderFrontRegardless()
            keepVisible()
            showPane()
        }
        return true
    }
    func applicationWillTerminate(_ n: Notification) {
        if pet != nil {
            radio.save()
            remember()
        }
    }
    func remember() {
        defaults.set(NSStringFromPoint(pet.frame.origin), forKey: "location")
        defaults.set(true, forKey: "placedTag")
    }
    func home() {
        defaults.removeObject(forKey: "panelAnchor")
        guard let a = NSScreen.main?.visibleFrame else { return }
        pet.setFrameOrigin(pt(a.maxX - size - 24, a.minY + 28))
        locate()
    }
    @objc func keepVisible() {
        guard let a = (pet.screen ?? NSScreen.main)?.visibleFrame else { return }
        let p = pet.frame
        pet.setFrameOrigin(
            pt(clamp(p.minX, a.minX, a.maxX - p.width), clamp(p.minY, a.minY, a.maxY - p.height)))
        locate()
    }
    func locate() {
        if let point = defaults.string(forKey: "panelAnchor") {
            panel.constrainPlace(NSPointFromString(point))
            return
        }
        guard let a = (pet.screen ?? NSScreen.main)?.visibleFrame else { return }
        panel.fitBounds(a)
        let b = pet.frame
        let w = panel.frame.width
        let h = panel.frame.height
        let x = b.midX > a.midX ? b.minX - w - 5 : b.maxX + 5
        let y = b.midY - h * 0.5
        panel.setFrameOrigin(pt(clamp(x, a.minX + 8, a.maxX - w - 8), clamp(y, a.minY + 12, a.maxY - h - 12)))
    }
    func togglePane() { if panel.isVisible { panel.orderOut(nil) } else { showPane() } }
    func showPane() {
        radio.rescan()
        locate()
        panel.orderFrontRegardless()
        panel.makeKey()
    }
    func menu() {
        let m = NSMenu()
        func add(_ t: String, _ tag: Int, _ checked: Bool = false, _ enabled: Bool = true) {
            let a = NSMenuItem(title: t, action: enabled ? #selector(act(_:)) : nil, keyEquivalent: "")
            a.tag = tag
            a.target = self
            a.state = checked ? .on : .off
            m.addItem(a)
        }
        add("AJ 电台猫  ·  " + (radio.current?.title ?? ""), 0, false, false)
        add(radio.playing ? "暂停" : "播放", 1)
        add("下一首", 2)
        add(panel.isVisible ? "收起歌单" : "展开歌单", 3)
        add("在访达中显示这首歌", 4, false, radio.current != nil)
        add("打开 AJ 音乐电台网页", 17)
        m.addItem(.separator())
        add("导入本地音乐…", 5)
        add("打开曲库文件夹", 7)
        add("刷新电台曲库", 8)
        m.addItem(.separator())
        add("HappyShrimp · " + radio.actionTitle, 6, false, !radio.busy)
        if radio.pending != nil { add("查看或清除任务编号…", 24, false, !radio.busy) }
        add("每天一首歌…", 26, false, !radio.busy)
        add("每天 22:30 提醒", 27, radio.remind)
        add("复制每日写歌提示词", 28)
        add("复制给 Agent", 22)
        add("开通 HappyShrimp CLI", 23)
        add("制歌教程与常见问题", 25)
        m.addItem(.separator())
        let picker = NSMenuItem(
            title: "换只猫  ·  " + cat.choice.menuLabel(cat.coat), action: nil, keyEquivalent: "")
        let choices = NSMenu(title: "换只猫")
        for (i, coat) in Coat.allCases.enumerated() {
            if coat == .classic { choices.addItem(.separator()) }
            let a = NSMenuItem(
                title: cat.choice.menuLabel(coat), action: #selector(act(_:)), keyEquivalent: "")
            a.tag = 100 + i
            a.target = self
            a.state = coat == cat.coat ? .on : .off
            choices.addItem(a)
        }
        picker.submenu = choices
        m.addItem(picker)
        add("编辑猫咪名牌…", 20)
        add("显示名牌", 21, cat.choice.tagVisible)
        m.addItem(.separator())
        for (i, s) in ["迷你", "标准", "大号"].enumerated() {
            add(s + "电台猫", 10 + i, Int(size) == [116, 166, 224][i])
        }
        add("恢复标准面板大小", 19)
        add("面板贴回猫旁边", 18)
        add("保持置顶", 13, keepFront)
        add("移回主屏右下角", 14)
        add(pet.isVisible ? "隐藏桌宠" : "显示桌宠", 15)
        m.addItem(.separator())
        add("退出电台猫", 16)
        m.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }
    @objc func act(_ a: NSMenuItem) {
        switch a.tag {
        case 100..<(100 + Coat.allCases.count): cat.applyCoat(Coat.allCases[a.tag - 100])
        case 20: editTag()
        case 21: toggleTags()
        case 1: radio.toggle()
        case 2: radio.step()
        case 3: togglePane()
        case 4: if let u = radio.current?.audio { NSWorkspace.shared.activateFileViewerSelecting([u]) }
        case 5:
            showPane()
            radio.importFiles()
        case 6:
            showPane()
            radio.requestSong()
        case 26:
            showPane()
            radio.today()
        case 27: radio.remind.toggle()
        case 28: radio.copyDaily()
        case 22: radio.copyGuide()
        case 23: NSWorkspace.shared.open(cliURL)
        case 24: radio.forgetTask()
        case 25: NSWorkspace.shared.open(guideURL)
        case 7: radio.openLibrary()
        case 8:
            radio.rescan()
            showPane()
        case 10...12:
            size = [116, 166, 224][a.tag - 10]
            defaults.set(Double(size), forKey: "size")
            let b = pet.frame
            pet.setFrame(rect(b.midX - size / 2, b.minY, size, cat.choice.windowHeight(size)), display: true)
            cat.needsLayout = true
            cat.needsDisplay = true
            keepVisible()
            remember()
        case 13:
            keepFront.toggle()
            pet.level = keepFront ? .floating : .normal
            defaults.set(keepFront, forKey: "front")
        case 14:
            home()
            pet.orderFrontRegardless()
            remember()
        case 15:
            if pet.isVisible {
                pet.orderOut(nil)
                panel.orderOut(nil)
            } else {
                pet.orderFrontRegardless()
            }
        case 19:
            panel.resetSize()
            showPane()
        case 18:
            defaults.removeObject(forKey: "panelAnchor")
            showPane()
        case 16: NSApp.terminate(nil)
        case 17: NSWorkspace.shared.open(URL(string: "https://www.waytoagi.com/p/aj-radio/")!)
        default: break
        }
    }
    func selfTest() {
        guard let name = testSuite else { return }
        defer {
            defaults.removePersistentDomain(forName: name)
            try? files.removeItem(at: library)
        }
        do {
            try testLibrary()
            testCatSwitching()
            print("ALL TESTS PASSED")
        } catch {
            print("Test failed", error)
            exit(2)
        }
    }
}
let app = NSApplication.shared
let delegate = Desk()
app.setActivationPolicy(.accessory)
app.delegate = delegate
app.run()
