import SwiftUI

enum PetKind: String, CaseIterable { case cat, dog }
enum Pose { case sit, peek, walk, sleep
    /// Visible part of the 120-wide drawing.
    var box: CGRect {
        switch self {
        case .peek: return CGRect(x: 0, y: 0, width: 120, height: 71)
        case .sleep: return CGRect(x: 0, y: 30, width: 120, height: 70)
        default: return CGRect(x: 0, y: 0, width: 120, height: 100)
        }
    }
    func height(_ width: CGFloat) -> CGFloat { width * box.height / 120 }
}

struct Coat {
    let name: String, main: Color, dark: Color, light: Color
    static func all(_ kind: PetKind) -> [Coat] {
        kind == .cat
        ? [Coat(name: "Ginger", main: .hex(0xf29a45), dark: .hex(0xcf6f24), light: .hex(0xfff0dc)),
           Coat(name: "Silver", main: .hex(0xa9b4c2), dark: .hex(0x74808f), light: .hex(0xf5f7fa)),
           Coat(name: "Cream", main: .hex(0xf3dcb8), dark: .hex(0xcda878), light: .hex(0xfffaf0))]
        : [Coat(name: "Golden", main: .hex(0xe5ab55), dark: .hex(0xb87831), light: .hex(0xfff0d6)),
           Coat(name: "Chocolate", main: .hex(0xa86b45), dark: .hex(0x754327), light: .hex(0xf3dcc4)),
           Coat(name: "Husky", main: .hex(0x98a5b5), dark: .hex(0x667386), light: .white)]
    }
}

extension Color {
    static func hex(_ v: UInt32) -> Color {
        Color(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255)
    }
}

/// Builds a path from absolute M, L, C and Z commands, as used in the mockup's SVG.
/// Parsed once and kept, since the same few drawings repeat on every frame. Main thread only.
private var pathCache: [String: Path] = [:]
func svgPath(_ d: String) -> Path {
    if let hit = pathCache[d] { return hit }
    let p = parsePath(d); pathCache[d] = p; return p
}
private func parsePath(_ d: String) -> Path {
    var p = Path(), nums: [CGFloat] = [], cmd: Character = "M"
    func flush() {
        func pt(_ i: Int) -> CGPoint { CGPoint(x: nums[i], y: nums[i + 1]) }
        switch cmd {
        case "M" where nums.count >= 2: p.move(to: pt(0))
        case "L": for i in stride(from: 0, to: nums.count - 1, by: 2) { p.addLine(to: pt(i)) }
        case "C": for i in stride(from: 0, to: nums.count - 5, by: 6) { p.addCurve(to: pt(i + 4), control1: pt(i), control2: pt(i + 2)) }
        default: break
        }
        nums = []
    }
    var token = ""
    func endToken() { if let n = Double(token) { nums.append(CGFloat(n)) }; token = "" }
    for ch in d {
        if "MLCZ".contains(ch) {
            endToken(); flush(); cmd = ch
            if ch == "Z" { p.closeSubpath() }
        } else if ch == " " { endToken() } else { token.append(ch) }
    }
    endToken(); flush()
    return p
}

/// Small drawing helper over GraphicsContext, in the mockup's coordinates.
private struct Pen {
    var g: GraphicsContext
    let coat: Coat, t: Double, look: CGPoint
    let ink = Color.hex(0x2b1d18), pink = Color.hex(0xf0a0a0), nose = Color.hex(0xd8646a)
    let red = Color.hex(0xd63b2f), eye = Color.hex(0xf7ec9a), tongue = Color.hex(0xee7f86)

    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ c: Color) {
        g.fill(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)), with: .color(c))
    }
    func fill(_ d: String, _ c: Color) { g.fill(svgPath(d), with: .color(c)) }
    func line(_ d: String, _ c: Color, _ w: CGFloat) {
        g.stroke(svgPath(d), with: .color(c), style: StrokeStyle(lineWidth: w, lineCap: .round))
    }
    func turned(_ degrees: Double, around p: CGPoint) -> Pen {
        var n = self
        n.g.translateBy(x: p.x, y: p.y); n.g.rotate(by: .degrees(degrees)); n.g.translateBy(x: -p.x, y: -p.y)
        return n
    }
    func squashed(_ y: CGFloat, at line: CGFloat) -> Pen {
        var n = self
        n.g.translateBy(x: 0, y: line); n.g.scaleBy(x: 1, y: y); n.g.translateBy(x: 0, y: -line)
        return n
    }
    func looking() -> Pen { var n = self; n.g.translateBy(x: look.x * 3, y: look.y * 2); return n }

    func tail(_ d: String, _ w: CGFloat, _ unit: UnitPoint) {
        let b = svgPath(d).boundingRect
        let p = CGPoint(x: b.minX + b.width * unit.x, y: b.minY + b.height * unit.y)
        turned(1 + 8 * sin(t * .pi / 0.7), around: p).line(d, coat.dark, w)
    }
    var blink: CGFloat {
        let p = (t / 5).truncatingRemainder(dividingBy: 1)
        return p < 0.94 ? 1 : 0.1 + 0.9 * CGFloat(abs(p - 0.97) / 0.03)
    }
    func paws() { oval(38, 65, 9, 6, coat.light); oval(82, 65, 9, 6, coat.light) }

    func catFront(_ peeking: Bool) {
        tail("M82 90 C110 92 110 64 100 56", 9, .bottomLeading)
        fill("M36 100 C34 72 44 58 60 58 C76 58 86 72 84 100Z", coat.main); oval(60, 84, 12, 16, coat.light)
        fill("M31 36 L33 5 L56 20Z", coat.main); fill("M89 36 L87 5 L64 20Z", coat.main)
        fill("M37 25 L38 13 L48 20Z", pink); fill("M83 25 L82 13 L72 20Z", pink)
        oval(60, 40, 32, 26, coat.main)
        line("M60 15 L60 25 M51 17 L53 25 M69 17 L67 25", coat.dark, 4)
        let e = squashed(blink, at: 40), l = e.looking()
        e.oval(46, 40, 7.5, 8, eye); e.oval(74, 40, 7.5, 8, eye)
        l.oval(46, 40, 3.2, 6, ink); l.oval(74, 40, 3.2, 6, ink)
        oval(60, 53, 12, 8, coat.light); fill("M56 48 L64 48 L60 53Z", nose)
        line("M60 53 C59 58 54 58 53 55 M60 53 C61 58 66 58 67 55", ink, 2)
        line("M42 52 L24 49 M42 56 L25 58 M78 52 L96 49 M78 56 L95 58", .white.opacity(0.8), 1.4)
        oval(49, 96, 8, 5, coat.light); oval(71, 96, 8, 5, coat.light)
        if peeking { paws() }
    }
    func dogFront(_ peeking: Bool) {
        tail("M82 88 C100 88 106 74 102 64", 9, .bottomLeading)
        fill("M35 100 C33 72 44 58 60 58 C76 58 87 72 85 100Z", coat.main); oval(60, 88, 13, 14, coat.light)
        line("M42 68 C52 76 68 76 78 68", red, 6); oval(60, 77, 4.5, 4.5, .hex(0xf6c945))
        oval(60, 38, 30, 28, coat.main); fill("M60 10 C52 16 52 34 54 44 L66 44 C68 34 68 16 60 10Z", coat.light)
        fill("M38 16 C16 14 10 46 21 58 C33 60 38 40 42 26Z", coat.dark)
        fill("M82 16 C104 14 110 46 99 58 C87 60 82 40 78 26Z", coat.dark)
        let e = squashed(blink, at: 36), l = e.looking()
        e.oval(47, 36, 6, 6.5, .white); e.oval(73, 36, 6, 6.5, .white)
        l.oval(47, 36, 4, 4.6, ink); l.oval(73, 36, 4, 4.6, ink)
        fill("M55 58 L65 58 L65 64 C65 71 55 71 55 64Z", tongue)
        oval(60, 51, 16, 10, coat.light); oval(60, 46, 6.5, 4.6, ink)
        line("M60 50 L60 55 C58 60 51 59 50 55 M60 55 C62 60 69 59 70 55", ink, 2)
        oval(48, 96, 9, 5, coat.light); oval(72, 96, 9, 5, coat.light)
        if peeking { paws() }
    }
    func leg(_ x: CGFloat, _ c: Color, _ dir: Double) {
        turned(dir * 20 * sin(t * .pi / 0.42), around: CGPoint(x: x, y: 66)).line("M\(x) 66 L\(x) 92", c, 10)
    }
    func body() {
        leg(42, coat.dark, 1); leg(82, coat.dark, -1)
        g.fill(Path(roundedRect: CGRect(x: 24, y: 44, width: 70, height: 30), cornerRadius: 15), with: .color(coat.main))
        oval(58, 70, 22, 5, coat.light)
        leg(33, coat.main, -1); leg(74, coat.main, 1)
    }
    func catSide() {
        tail("M30 54 C10 52 8 30 18 18", 8, .bottomTrailing); body()
        line("M46 45 L46 54 M56 45 L56 56 M66 45 L66 54", coat.dark, 4)
        fill("M77 30 L78 8 L92 20Z", coat.main); fill("M92 20 L104 8 L107 30Z", coat.main); fill("M96 20 L102 14 L103 24Z", pink)
        oval(92, 36, 19, 17, coat.main); oval(104, 42, 8, 6, coat.light)
        let e = squashed(blink, at: 33); e.oval(98, 33, 4, 5, eye); e.oval(99, 33, 2, 4, ink)
        fill("M108 37 L113 38 L110 42Z", nose)
        line("M100 44 L88 46 M100 46 L89 50", .white, 1.3)
    }
    func dogSide() {
        tail("M30 52 C18 46 16 34 20 26", 9, .bottomTrailing); body()
        oval(88, 34, 18, 18, coat.main)
        g.fill(Path(roundedRect: CGRect(x: 92, y: 33, width: 24, height: 16), cornerRadius: 8), with: .color(coat.light))
        oval(113, 37, 5, 4, ink); squashed(blink, at: 29).oval(97, 29, 3.4, 4, ink)
        fill("M82 17 C68 18 66 44 76 50 C86 48 90 32 90 22Z", coat.dark)
        line("M80 53 C86 58 94 57 98 53", red, 5)
        fill("M103 48 L111 48 L111 53 C111 58 103 58 103 53Z", tongue)
    }
    func curled(_ kind: PetKind) {
        let b = squashed(1.025 + 0.025 * CGFloat(sin(t * .pi / 1.8)), at: 99)
        b.oval(66, 76, 42, 23, coat.main)
        if kind == .cat { b.line("M70 54 L70 64 M82 56 L81 66 M93 61 L90 69", coat.dark, 4) }
        line("M104 80 C102 98 66 98 48 93", coat.dark, 9)
        if kind == .cat {
            fill("M21 68 L20 46 L37 56Z", coat.main); fill("M59 68 L60 46 L43 56Z", coat.main)
            oval(40, 73, 22, 18, coat.main); oval(40, 82, 8, 5, coat.light); fill("M37 78 L43 78 L40 82Z", nose)
        } else {
            oval(40, 72, 21, 18, coat.main)
            fill("M25 56 C10 58 8 82 18 88 C28 86 30 70 31 62Z", coat.dark)
            fill("M55 56 C70 58 72 82 62 88 C52 86 50 70 49 62Z", coat.dark)
            oval(40, 83, 12, 8, coat.light); oval(40, 79, 5, 3.6, ink)
        }
        line("M27 74 C29 78 34 78 36 74 M44 74 C46 78 51 78 53 74", ink, 2)
        for (i, z) in [(CGPoint(x: 82, y: 46), 13.0), (CGPoint(x: 95, y: 39), 17.0)].enumerated() {
            var c = g; c.opacity = 0.65 + 0.35 * sin(t * 1.6 - Double(i))
            c.draw(Text("z").font(.system(size: z.1, weight: .bold)).foregroundColor(.white), at: z.0)
        }
    }
}

struct PetView: View {
    let kind: PetKind, coat: Int, pose: Pose
    var look: CGPoint = .zero
    var width: CGFloat = 116
    var area: CGFloat = 0          // space to pace in while walking
    var walkStart: Date = .distantPast
    var hopping = false
    var still = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let frozen = still || reduceMotion
        TimelineView(.animation(minimumInterval: pose == .sleep ? 1 / 8 : pose == .walk || hopping ? 1 / 30 : 1 / 15, paused: frozen)) { tl in
            let t = frozen ? 0.4 : tl.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 100_000)
            let step = pace(tl.date, frozen)
            Canvas { g, size in
                let k = size.width / 120
                g.scaleBy(x: k, y: k); g.translateBy(x: 0, y: -pose.box.minY)
                let pen = Pen(g: g, coat: Coat.all(kind)[coat], t: t, look: look)
                switch (pose, kind) {
                case (.walk, .cat): pen.catSide()
                case (.walk, .dog): pen.dogSide()
                case (.sleep, _): pen.curled(kind)
                case (_, .cat): pen.catFront(pose == .peek)
                case (_, .dog): pen.dogFront(pose == .peek)
                }
            }
            .frame(width: width, height: pose.height(width))
            .clipped()
            .scaleEffect(x: step.flip ? -1 : 1)
            .offset(x: step.x, y: hopping && !frozen ? -12 * abs(sin(t * .pi / 0.9)) : 0)
        }
        .accessibilityElement()
        .accessibilityLabel(kind == .cat ? "Cat" : "Dog")
    }

    /// Back and forth every 9 seconds, starting and ending in the middle.
    private func pace(_ now: Date, _ frozen: Bool) -> (x: CGFloat, flip: Bool) {
        guard pose == .walk, !frozen else { return (0, false) }
        let reach = max(0, (area - width) / 2)
        let p = (max(0, now.timeIntervalSince(walkStart)) / 9 + 0.25).truncatingRemainder(dividingBy: 1)
        return p < 0.5 ? (reach * (4 * p - 1), false) : (reach * (3 - 4 * p), true)
    }
}
