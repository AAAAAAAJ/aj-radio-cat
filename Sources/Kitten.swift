import AppKit
import ImageIO

// Measurements are in each original photograph, from the top left. A single
// mapping keeps the button, click target and accessibility frame in sync.
enum Coat: String, CaseIterable {
    case orange, ragdoll, calico, silver, devon, classic
    static let rotation = allCases.filter { $0 != .classic }
    var name: String {
        switch self {
        case .orange: return "笑眯眯小橘"
        case .ragdoll: return "蓝眼布偶"
        case .calico: return "眨眼三花"
        case .silver: return "银渐层"
        case .devon: return "德文卷毛猫"
        case .classic: return "经典黑猫"
        }
    }
    var next: Coat {
        let options = Self.rotation
        let index = options.firstIndex(of: self) ?? -1
        return options[(index + 1) % options.count]
    }
    var layout: (w: N, h: N, x: N, y: N, base: N) {
        switch self {
        case .orange: return (1086, 1448, 720, 1275, 1427)
        case .ragdoll: return (1086, 1448, 730, 1281, 1426)
        case .calico: return (1122, 1402, 728, 1199, 1341)
        case .silver: return (1086, 1448, 702, 1262, 1414)
        case .devon: return (1086, 1448, 723, 1263, 1422)
        case .classic: return (200, 176, 141, 120, 176)
        }
    }
    var frame: NSRect {
        let m = layout
        let scale: N = self == .classic ? 1 : 167 / m.base
        return rect(100 - m.w * scale / 2, self == .classic ? 0 : 4, m.w * scale, m.h * scale)
    }
    var dial: NSPoint {
        let f = frame
        let m = layout
        return pt(f.minX + f.width * m.x / m.w, f.minY + f.height * m.y / m.h)
    }
    var reach: N { self == .classic ? 24 : 19 }
    func hitsDial(_ p: NSPoint) -> Bool { hypot(p.x - dial.x, p.y - dial.y) <= reach }

    private static let images = NSCache<NSString, NSImage>()
    var image: NSImage? {
        if self == .classic { return nil }
        let key = rawValue as NSString
        if let value = Self.images.object(forKey: key) { return value }
        let bundle = Bundle.main
        let url: URL
        if bundle.bundleURL.pathExtension == "app" {
            guard let asset = bundle.url(forResource: rawValue, withExtension: "png", subdirectory: "Kittens")
            else { return nil }
            url = asset
        } else {
            url = URL(fileURLWithPath: FileManager.default.currentDirectoryPath).appendingPathComponent(
                "Resources/Kittens/" + rawValue + ".png")
        }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: 640, kCGImageSourceShouldCacheImmediately: true,
        ]
        guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
            let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, options as CFDictionary)
        else { return nil }
        let pic = NSImage(cgImage: cg, size: frame.size)
        pic.cacheMode = .bySize
        Self.images.setObject(pic, forKey: key)
        return pic
    }
    func draw(
        _ t: N, _ playing: Bool, _ hover: Bool, _ pulse: N, _ look: N = 0, _ pressed: Bool = false,
        _ fresh: Bool = false
    ) {
        guard let image = image else {
            drawPet(t, playing, hover, pulse, look, pressed, fresh)
            return
        }
        let strength = playing ? min(1, max(0, pulse)) : 0
        let beat: N = t > 0 && playing ? (1 - cos(t * 8.5)) * 0.5 : 0
        let lift: N = t > 0 ? (hover ? 0.7 : 0) + strength * beat * 1.65 : 0
        group(0, -lift) {
            NSGraphicsContext.current?.imageInterpolation = .high
            image.draw(
                in: frame, from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            group(dial.x, dial.y, 0, pressed ? 0.90 : 1) {
                // Inlaid playback symbol, centred on the real brass knob.
                let glow: N = hover ? 0.22 : 0.07 + 0.16 * strength * beat
                rgb(0xFFF2C0, glow).setFill()
                NSBezierPath(ovalIn: rect(-7, -7, 14, 14)).fill()
                let ink = 0x33291C
                if playing {
                    for x in [-3.45, 1.0] as [N] { rr(x, -3.8, 2.45, 7.6, 0.8, ink) }
                } else {
                    path([[-2.3, -3.65], [3.8, 0], [-2.3, 3.65], []], ink, 1, ink)
                }
            }
            if fresh { oval(dial.x + 5, dial.y - 12, 7.25, 7.25, sun, 1, 0x633715) }
            if t > 0 && playing {
                for i in 0...1 {
                    let u = (t * 0.62 + N(i) * 0.5).truncatingRemainder(dividingBy: 1)
                    let s = (0.64 + strength * 0.3) * sin(u * N.pi)
                    if s < 0.05 { continue }
                    group((i == 0 ? 19 : 180) + 3 * sin(u * 5), 99 - u * 65, i == 0 ? -12 : 16, s) {
                        oval(-5, 0, 8, 6, sun, 1.1)
                        line(2, 1, 2, -10, 2.9, black)
                        line(2, 1, 2, -10, 1.3, sun)
                        path([[2, -10], [8, -8, 9, -5, 9, -3], [6, -5], [2, -5], []], sun, 1, black)
                    }
                }
            }
        }
    }
}

final class CatChoice {
    let store: UserDefaults
    private static let key = "radioCatCoat"
    private(set) var current: Coat
    init(store: UserDefaults = .standard) {
        self.store = store
        let wanted = Coat(rawValue: store.string(forKey: Self.key) ?? "") ?? .orange
        current = wanted == .classic || wanted.image != nil ? wanted : .classic
    }
    func select(_ coat: Coat) {
        guard coat == .classic || coat.image != nil else { return }
        current = coat
        store.set(coat.rawValue, forKey: Self.key)
    }
}

// A real button, with a generous target even when the mini pet is selected.
final class CycleCatButton: NSButton {
    private var hovering = false
    private var tracking: NSTrackingArea?
    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() {
        super.resetCursorRects()
        addCursorRect(bounds, cursor: .pointingHand)
    }
    override func updateTrackingAreas() {
        if let t = tracking { removeTrackingArea(t) }
        let t = NSTrackingArea(
            rect: bounds, options: [.activeAlways, .mouseEnteredAndExited, .inVisibleRect], owner: self)
        tracking = t
        addTrackingArea(t)
        super.updateTrackingAreas()
    }
    override func mouseEntered(with event: NSEvent) {
        hovering = true
        needsDisplay = true
    }
    override func mouseExited(with event: NSEvent) {
        hovering = false
        needsDisplay = true
    }
    override func draw(_ dirtyRect: NSRect) {
        Self.badge(in: bounds, over: hovering, down: isHighlighted)
    }
    static func target(_ width: N) -> NSRect {
        let z = width / 200
        let side = max(24, 36 * z)
        let cx = min(width - side / 2 - 0.5, 174 * z)
        return NSRect(x: cx - side / 2, y: 145 * z - side / 2, width: side, height: side)
    }
    static func badge(in box: NSRect, over: Bool = false, down: Bool = false) {
        let s = box.width / 36 * (down ? 0.91 : over ? 1.08 : 1)
        group(box.midX, box.midY, 0, s) {
            let color = over ? 0x226F5B : 0x193D36
            oval(-14, -13, 28, 28, 0x61452A, 0.8, 0x61452A)
            oval(-14, -14, 28, 28, color, 1.5, 0xFDE5B6)
            let ivory = 0xFFF7DF
            for angle: N in [0, 180] {
                group(0, 0, angle) {
                    path([[-8, -1], [-7, -8, -0.7, -10, 5.4, -6.1]], nil, 2.3, ivory)
                    path([[5.8, -9.3], [6.7, -4.2], [1.7, -3.7]], nil, 2.2, ivory)
                }
            }
        }
    }
}
