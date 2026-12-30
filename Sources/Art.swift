import AppKit
import SwiftUI

typealias N = CGFloat
func rgb(_ x: Int, _ a: N = 1) -> NSColor {
    NSColor(srgbRed: N(x >> 16 & 255) / 255, green: N(x >> 8 & 255) / 255, blue: N(x & 255) / 255, alpha: a)
}
func c(_ x: Int) -> Color { Color(nsColor: rgb(x)) }
let black = 0x20232B
let dark = 0x30333D
let paper = 0xFFF5D9
let orange = 0xFF693C
let apricot = 0xFFA061
let teal = 0x7ACCB0
let sea = 0x479A86
let sun = 0xFFCB58
func pt(_ x: N, _ y: N) -> NSPoint { NSPoint(x: x, y: y) }
func rect(_ x: N, _ y: N, _ w: N, _ h: N) -> NSRect { NSRect(x: x, y: y, width: w, height: h) }
func group(_ x: N = 0, _ y: N = 0, _ deg: N = 0, _ size: N = 1, draw: () -> Void) {
    NSGraphicsContext.saveGraphicsState()
    let m = NSAffineTransform()
    m.translateX(by: x, yBy: y)
    m.rotate(byDegrees: deg)
    m.scale(by: size)
    m.concat()
    draw()
    NSGraphicsContext.restoreGraphicsState()
}
func paint(_ p: NSBezierPath, _ fill: Int?, _ w: N = 0, _ edge: Int = black) {
    if let f = fill {
        rgb(f).setFill()
        p.fill()
    }
    if w > 0 {
        p.lineWidth = w
        p.lineCapStyle = .round
        p.lineJoinStyle = .round
        rgb(edge).setStroke()
        p.stroke()
    }
}
func oval(_ x: N, _ y: N, _ w: N, _ h: N, _ f: Int, _ s: N = 0, _ edge: Int = black) {
    paint(NSBezierPath(ovalIn: rect(x, y, w, h)), f, s, edge)
}
func rr(_ x: N, _ y: N, _ w: N, _ h: N, _ r: N, _ f: Int, _ s: N = 0, _ edge: Int = black) {
    paint(NSBezierPath(roundedRect: rect(x, y, w, h), xRadius: r, yRadius: r), f, s, edge)
}
func path(_ list: [[N]], _ f: Int?, _ w: N = 0, _ edge: Int = black) {
    let b = NSBezierPath()
    for (i, a) in list.enumerated() {
        if i == 0 {
            b.move(to: pt(a[0], a[1]))
        } else if a.count == 6 {
            b.curve(to: pt(a[4], a[5]), controlPoint1: pt(a[0], a[1]), controlPoint2: pt(a[2], a[3]))
        } else if a.count == 2 {
            b.line(to: pt(a[0], a[1]))
        } else {
            b.close()
        }
    }
    paint(b, f, w, edge)
}
func line(_ a: N, _ b: N, _ x: N, _ y: N, _ w: N, _ color: Int) { path([[a, b], [x, y]], nil, w, color) }
func label(_ s: String, _ x: N, _ y: N, _ size: N, _ ink: Int, _ weight: NSFont.Weight = .heavy) {
    let f = NSFont.systemFont(ofSize: size, weight: weight)
    let font = f.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: size) } ?? f
    (s as NSString).draw(at: pt(x, y), withAttributes: [.foregroundColor: rgb(ink), .font: font])
}
func star(_ x: N, _ y: N, _ r: N, _ ink: Int, _ edge: N = 0) {
    group(x, y, 0, r / 10) {
        path([[0, -10], [2, -3], [8, 0], [2, 2], [0, 10], [-2, 2], [-8, 0], [-2, -3], []], ink, edge)
    }
}
// All coordinates use a 200 × 176 artboard. Each ear, paw, cable, and control is drawn independently.
func drawPet(
    _ t: N, _ playing: Bool, _ hover: Bool, _ pulse: N, _ look: N = 0, _ smile: Bool = false,
    _ fresh: Bool = false
) {
    let beat = playing ? sin(t * 10.4) : 0
    let breathe = sin(t * 2.2)
    let tap = playing ? (beat + 1) * 1.6 + pulse * 2 : 0
    let bob = breathe * 1.35 - tap - (hover ? 3 : 0)
    let blink = t.truncatingRemainder(dividingBy: 4.9) > 4.68 || smile
    let tail = sin(t * (playing ? 4 : 1.4)) * 6
    let shadow = NSBezierPath(ovalIn: rect(22, 154, 154, 15))
    rgb(black, 0.17).setFill()
    shadow.fill()
    // Tail curls around the case.
    let tailLine: [[N]] = [
        [144, 137], [186, 150, 191, 109, 181 + tail, 99], [171 + tail, 90, 165 + tail, 101, 171 + tail, 109],
    ]
    path(tailLine, nil, 19, black)
    path(tailLine, nil, 12, dark)
    path([[181 + tail, 99], [172 + tail, 91, 165 + tail, 101, 171 + tail, 109]], nil, 11, paper)
    line(178 + tail * 0.45, 130, 185 + tail * 0.45, 134, 3, 0x757784)
    // Feet and outer shell.
    for x in [44, 134] as [N] { rr(x, 148, 20, 14, 5, black) }
    rr(29, 89, 141, 68, 18, sea, 4)
    rr(29, 86, 141, 65, 17, teal, 3.6)
    path([[34, 105], [34, 94, 41, 91, 50, 91], [154, 91]], nil, 3.5, 0xC9ECC4)
    rr(37, 100, 125, 43, 11, 0xAADFC0, 1.6, 0x4A9F8A)
    // Speaker slots.
    for i in 0..<5 {
        let x = N(i) * 5.1 + 44
        let v = abs(N(i) - 2)
        line(x, 108 + v * v * 1.7, x, 135 - v * v * 1.7, 3, 0x28514B)
    }
    // A backlit FM tuner.
    rr(74, 106, 47, 30, 5, 0x2D3836, 2.3)
    label("AJ", 79, 107, 14, paper)
    label("FM", 99, 111, 8.8, teal)
    for i in 0..<10 {
        let x = N(i) * 3.9 + 80
        let h = playing ? 1 + abs(sin(t * 6 + N(i) * 2.2)) * 5 + pulse * 2 : (i % 3 == 0 ? 4 : 2)
        line(x, 131 - h, x, 131, 1.75, i == 6 ? orange : sun)
    }
    // Raised orange play button.
    oval(124, 104, 35, 35, black)
    oval(125, 103.5, 33, 32, orange, 2.7)
    path([[129, 117], [131, 110, 137, 107, 143, 107]], nil, 2.2, 0xFFB47D)
    if playing {
        for x in [135, 144] as [N] { rr(x, 113, 4.6, 13.5, 1.7, paper) }
    } else {
        path([[138, 112], [148, 119.5], [138, 127], []], paper, 1.5, paper)
    }
    if fresh { oval(151, 100, 10, 10, sun, 2) }
    // Turntable cat, cropped white bib and two spots of rouge.
    group(96, 67 + bob, beat * 3.2 + breathe * 1.6) {
        group(-96, -67) {
            path([[45, 65], [43, 5, 137, -12, 148, 57]], nil, 12, black)
            path([[45, 65], [43, 5, 137, -12, 148, 57]], nil, 5, orange)
            path(
                [
                    [48, 56], [47, 45, 43, 14, 50, 12], [56, 9, 77, 27, 80, 29], [89, 26, 107, 26, 115, 29],
                    [118, 27, 138, 9, 144, 13], [149, 16, 146, 44, 145, 54], [155, 88, 133, 98, 97, 98],
                    [60, 98, 35, 88, 48, 56], [],
                ], dark, 3.5)
            path(
                [
                    [54, 43], [53, 30, 51, 20, 54, 20], [59, 21, 69, 29, 71, 33], [65, 35, 59, 39, 54, 43],
                    [],
                ], 0xFF9778)
            path(
                [
                    [124, 33], [130, 27, 138, 19, 140, 21], [141, 23, 140, 37, 139, 44],
                    [135, 40, 130, 36, 124, 33], [],
                ], 0xFF9778)
            path(
                [
                    [52, 73], [62, 63, 79, 77, 88, 64], [92, 59, 94, 52, 97, 52],
                    [101, 52, 101, 61, 107, 66], [114, 76, 134, 63, 142, 75], [140, 90, 122, 96, 97, 96],
                    [74, 96, 57, 90, 52, 73], [],
                ], paper)
            for (i, x) in ([73, 120] as [N]).enumerated() {
                group(x, 56, i == 0 ? -3 : 3) {
                    if blink {
                        path([[-9, 1], [-5, -5, 5, -5, 9, 1]], nil, 3.4, paper)
                    } else {
                        oval(-11.7, -12.4, 23.4, 25.4, 0xFFDC79, 2.2)
                        oval(-6 + look, -10, 13.8, 20.8, black)
                        oval(-3 + look, -7, 4.7, 5.2, 0xFFFBE8)
                        oval(2.3 + look, 3.3, 1.9, 2, paper)
                    }
                }
                oval(x - 7, 72, 12, 5.6, 0xFFAB86)
            }
            path([[93, 68], [100, 68], [97, 72], []], 0xEE664D, 2)
            path([[97, 72], [97, 81, 87, 81, 86, 76]], nil, 2.4)
            path([[97, 72], [97, 81, 106, 81, 107, 76]], nil, 2.4)
            for k in [0, 1] as [N] {
                line(62, 75 + k * 5, 40, 71 + k * 11, 1.8, black)
                line(132, 75 + k * 5, 153, 71 + k * 11, 1.8, black)
            }
            for side in [-1, 1] as [N] {
                group(97 + side * 51, 62, side * 10) {
                    rr(-11, -20, 22, 40, 10, 0xDD5536, 3)
                    rr(-9 + side * 4, -17, 18, 34, 8, orange, 2.3)
                    line(side * 4, -10, side * 4, 0, 3, 0xFFD19A)
                    oval(side * 4 - 2, 5, 4, 4, paper)
                }
            }
            path([[87, 34], [86, 39], [86, 40]], nil, 3.2, 0x5A5D69)
            line(96, 33, 95, 40, 3, 0x5A5D69)
            line(104, 34, 103, 38, 2.6, 0x5A5D69)
        }
    }
    // Front paws overlap the radio lip.
    for (i, x) in ([59, 132] as [N]).enumerated() {
        let dy = i == 1 ? -tap * 0.91 : 0
        group(x, 90 + dy, i == 0 ? -6 : 6) {
            path(
                [
                    [-12, 6], [-14, -6, -6, -10, 0, -9], [12, -9, 15, 2, 11, 8], [7, 14, -10, 14, -12, 6], [],
                ], paper, 3)
            for k in [-4, 3] as [N] { line(k, 7, k, 11, 1.5, black) }
        }
    }
    if playing {
        for i in 0...1 {
            let f = (t * 0.85 + N(i) * 0.5).truncatingRemainder(dividingBy: 1)
            group(
                i == 0 ? 15 + sin(t * 3) * 3 : 181 + cos(t * 4) * 3, 80 - f * 52, 12 + f * 14,
                0.65 + sin(f * 3.14) * 0.45
            ) {
                oval(-7, 1, 10, 7, sun, 2.3)
                line(2, 3, 2, -10, 2.7, black)
                path([[2, -10], [8, -9, 9, -5, 9, -4]], nil, 2.8)
            }
        }
    } else if hover || smile {
        star(24, 60, 9, sun, 1.9)
        star(168, 32, 6, sun, 2)
    }
}
func imageArt(_ width: Int, _ height: Int, _ scale: Int = 2, _ paint: () -> Void) -> NSImage {
    let size = NSSize(width: width, height: height)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: width * scale, pixelsHigh: height * scale, bitsPerSample: 8,
        samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
        bitsPerPixel: 0)!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    let ctx = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx.cgContext, flipped: true)
    ctx.cgContext.translateBy(x: 0, y: N(height))
    ctx.cgContext.scaleBy(x: 1, y: -1)
    paint()
    NSGraphicsContext.restoreGraphicsState()
    let im = NSImage(size: size)
    im.addRepresentation(rep)
    return im
}
func png(_ im: NSImage, _ file: String) {
    guard let r = im.representations.first as? NSBitmapImageRep else { return }
    try! r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: file))
}
func recordArt(_ seed: Int) -> NSImage {
    let palette = [0x144B59, 0x323C68, 0x2A5143, 0x4D375B, 0x974E36]
    return imageArt(240, 240, 3) {
        rr(0, 0, 240, 240, 0, palette[seed % 5])
        oval(40, 35, 159, 159, 0xFFD985)
        for i in 0..<19 {
            let a = N((i * 137 + 17) % 230)
            let b = N((i * 33 + 9) % 139)
            if hypot(a - 120, b - 114) > 85 { star(a, b, i % 2 == 0 ? 3 : 5, paper) }
        }
        for i in 0..<4 {
            let y = N(i) * 18 + 147
            let inks = [0x4CA996, 0x296779, 0x134856, 0x182F3D]
            path([[0, y], [53, y - 42, 148, y + 16, 240, y - 20], [240, 240], [0, 240], []], inks[i])
        }
        group(119, 107, -11, 1.1) {
            path([[-60, 4], [-82, -24], [-82, 22], [-60, 4]], orange, 3)
            path([[-61, 4], [-30, -46, 35, -31, 62, 3], [39, 25, -20, 53, -61, 4], []], orange, 3)
            path(
                [
                    [10, -24], [-2, -11, -1, 10, 13, 27], [3, 30, -8, 32, -16, 30],
                    [-37, 0, -24, -20, -21, -22], [-8, -26, 3, -26, 10, -24], [],
                ], paper, 2)
            path([[-13, 5], [-35, -5, -38, 3, -34, 14], [-26, 12, -21, 9, -13, 5], []], sun, 2)
            oval(25, -13, 16, 17, paper, 2.3)
            oval(32, -10, 8, 9, black)
            path([[50, 5], [53, 7, 56, 7, 59, 5]], nil, 2.5)
            for i in 0..<3 { oval(66 + N(i) * 7, -8 - N(i) * 10, N(i) * 2 + 4, N(i) * 2 + 4, paper, 1.4) }
        }
        label("A J    /    R A D I O", 17, 211, 11, paper, .bold)
        star(214, 219, 7, sun)
    }
}
