import AppKit
import CoreText

enum TagFace: String, Codable, CaseIterable {
    case round = "KNMaiyuan-Regular"
    case bold = "KNBobohei-Bold"
    case playful = "ZCOOLKuaiLe-Regular"
    var label: String {
        switch self {
        case .round: return "荆南麦圆体"
        case .bold: return "荆南波波黑"
        case .playful: return "站酷快乐体"
        }
    }
    static func register() {
        guard let dir = Bundle.main.resourceURL else { return }
        for face in allCases where NSFont(name: face.rawValue, size: 15) == nil {
            let file = dir.appendingPathComponent("TagFonts/" + face.rawValue + "/" + face.rawValue + ".ttf")
            CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil)
        }
    }
    func font(_ n: N) -> NSFont {
        NSFont(name: rawValue, size: n) ?? .systemFont(ofSize: n, weight: .semibold)
    }
}

struct CatProfile: Equatable, Codable {
    let owner: String
    let nickname: String
    let face: TagFace
    static func clean(_ raw: String) -> String {
        let words = raw.components(separatedBy: .controlCharacters.union(.whitespacesAndNewlines)).filter {
            !$0.isEmpty
        }
        return String(words.joined(separator: " ").prefix(32))
    }
    init(owner: String = "", nickname: String = "", face: TagFace = .round) {
        self.owner = Self.clean(owner)
        self.nickname = Self.clean(nickname)
        self.face = face
    }
    var text: String {
        guard !owner.isEmpty else { return nickname.isEmpty ? "电台猫" : nickname }
        let last = owner.unicodeScalars.last
        let space = (last?.isASCII == true) ? " " : ""
        return owner + space + "家的" + (nickname.isEmpty ? "猫" : nickname)
    }
}
extension Coat {
    var initialProfile: CatProfile {
        switch self {
        case .orange: return CatProfile(nickname: "奶黄包")
        case .ragdoll: return CatProfile(nickname: "云朵")
        case .calico: return CatProfile(nickname: "眨眨")
        case .silver: return CatProfile(nickname: "银耳")
        case .devon: return CatProfile(nickname: "卷卷")
        case .classic: return CatProfile(nickname: "墨豆")
        }
    }
    var tagColor: Int {
        switch self {
        case .orange: return 0xDB652F
        case .ragdoll: return 0x4488A8
        case .calico: return 0xD85A4E
        case .silver: return 0x398870
        case .devon: return 0xB37238
        case .classic: return 0x465355
        }
    }
}
extension CatChoice {
    private func key(_ cat: Coat) -> String { "pet.name." + cat.rawValue }
    func profile(_ cat: Coat) -> CatProfile {
        guard let data = store.data(forKey: key(cat)),
            let value = try? JSONDecoder().decode(CatProfile.self, from: data)
        else { return cat.initialProfile }
        return value
    }
    var tagVisible: Bool {
        get { !store.bool(forKey: "pet.hideTags") }
        set { store.set(!newValue, forKey: "pet.hideTags") }
    }
    func save(_ value: CatProfile, for cat: Coat) {
        if value == cat.initialProfile {
            store.removeObject(forKey: key(cat))
            return
        }
        if let data = try? JSONEncoder().encode(value) { store.set(data, forKey: key(cat)) }
    }
    func menuLabel(_ cat: Coat) -> String {
        let p = profile(cat)
        let label = p.text
        let title = label.count > 27 ? String(label.prefix(26)) + "…" : label
        return title + "    ·    " + cat.name
    }
    func windowHeight(_ width: N) -> N { width * 0.88 + (tagVisible ? TagLayout.extra(width) : 0) }
}

struct TagLayout {
    static func extra(_ w: N) -> N { w < 135 ? 25 : (w < 195 ? 29 : 34) }
    let width: N, height: N, marker: N, text: NSAttributedString
    let accent: Int
    var size: NSSize { NSSize(width: width, height: height) }
    init(_ profile: CatProfile, coat: Coat, width available: N) {
        let x: N = available < 135 ? 13 : (available < 195 ? 15.5 : 18)
        let icon = x * 0.85
        let space = max(32, available - 6 - icon - 19)
        func title(_ name: String, _ n: N) -> NSAttributedString {
            NSAttributedString(
                string: name, attributes: [.font: profile.face.font(n), .foregroundColor: rgb(0x173E34)])
        }
        var point = x
        var value = title(profile.text, point)
        while value.size().width > space && point > 11.5 {
            point -= 0.5
            value = title(profile.text, point)
        }
        if value.size().width > space {
            // Preserve both ends, so even a long group handle and the cat name can be recognised.
            let s = profile.text
            var count = s.count - 1
            while count > 1 && value.size().width > space {
                value = title(String(s.prefix((count + 1) / 2)) + "…" + String(s.suffix(count / 2)), point)
                count -= 1
            }
        }
        accent = coat.tagColor
        text = value
        marker = icon
        width = min(available - 2, ceil(value.size().width + icon + 19))
        height = Self.extra(available) - 1
    }
    func frame(_ available: N) -> NSRect {
        rect(((available - width) / 2).rounded(.down), available * 0.88, width, height)
    }
    private func printPaw(_ x: N, _ y: N) {
        group(x, y, -13, marker / 14) {
            path(
                [
                    [-5, 3], [-4, 1.4, -2, -1, 0, -1], [2, -1, 4, 1.4, 5, 3], [6, 5, 4.4, 6.4, 2.8, 6],
                    [0, 5.1, -0.7, 5.1, -2.8, 6], [-4.4, 6.4, -6, 5, -5, 3], [],
                ], accent)
            for (cx, cy, a) in [(-5.3, -1.8, -25.0), (-2, -4.7, -10.0), (2, -4.7, 10.0), (5.3, -1.8, 25.0)] {
                group(cx, cy, a) { oval(-1.5, -2, 3, 4, accent) }
            }
        }
    }
    func draw(in box: NSRect, hover: Bool = false, pressed: Bool = false) {
        let w = width
        let h = height
        group(box.midX - w / 2, box.midY - h / 2 + (pressed ? 0.8 : 0)) {
            rr(1, 2.4, w - 2, h - 3.4, (h - 3.4) / 2, 0xB98952, 0.9, 0x724F33)
            rr(1, 0.9, w - 2, h - 3.5, (h - 3.5) / 2, hover ? 0xFFE5AD : 0xFFF6DF, 1, 0x855E38)
            rr(2.3, 2.2, w - 4.6, h - 6.1, (h - 6.1) / 2, hover ? 0xFFE8BA : 0xFFF8E8, 0.8, 0xF1D098)
            let left = (w - text.size().width - marker - 4) / 2
            printPaw(left + marker / 2, h / 2 - 0.6)
            let line = CTLineCreateWithAttributedString(text)
            let ink = CTLineGetBoundsWithOptions(line, [.useGlyphPathBounds])
            let y = (h / 2 - 0.8 + ink.midY).rounded()
            if let ctx = NSGraphicsContext.current?.cgContext {
                ctx.saveGState()
                ctx.translateBy(x: left + marker + 4, y: y)
                ctx.scaleBy(x: 1, y: -1)
                ctx.textMatrix = .identity
                ctx.textPosition = .zero
                CTLineDraw(line, ctx)
                ctx.restoreGState()
            }
        }
    }
}
