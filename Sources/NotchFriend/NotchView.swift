import SwiftUI

/// Redraws only its content when the eyes move.
struct Following<Content: View>: View {
    @ObservedObject var gaze: Gaze
    @ViewBuilder let content: (CGPoint) -> Content
    var body: some View { content(gaze.point) }
}

struct NotchView: View {
    @ObservedObject var model: PetModel
    var still = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let l = model.layout
        let r: CGFloat = l.height > model.notch.height + 20 ? 22 : 11
        ZStack(alignment: .topLeading) {
            Color.black
            if l.open { panel(l) } else { closed(l) }
        }
        .frame(width: l.width, height: l.height, alignment: .topLeading)
        .clipShape(UnevenRoundedRectangle(bottomLeadingRadius: r, bottomTrailingRadius: r, style: .continuous))
        .contentShape(Rectangle())
        .onTapGesture { if !l.open { model.isOpen = true } }
        .offset(x: l.offset)
        .animation(reduceMotion || still ? nil : .spring(response: 0.36, dampingFraction: 0.78), value: l)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
    }

    private func closed(_ l: NotchLayout) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            Following(gaze: model.gaze) { look in
                PetView(kind: model.kind, coat: model.coat(model.kind), pose: model.pose, look: look,
                        width: l.petWidth, area: l.petArea, walkStart: model.walkStart, still: still)
            }
                .padding(.bottom, model.pose == .peek ? 0 : model.place == .below ? 6 : 3)
                .frame(width: model.place == .below ? l.width : l.petArea, height: l.height, alignment: .bottom)
                .offset(x: l.petX)
            if l.hasOther {
                OtherSideView(model: model, still: still)
                    .frame(width: l.petArea, height: model.notch.height)
                    .offset(x: l.otherX)
            }
        }
    }

    private func panel(_ l: NotchLayout) -> some View {
        HStack(alignment: .bottom, spacing: 14) {
            Following(gaze: model.gaze) { look in
                PetView(kind: model.kind, coat: model.coat(model.kind), pose: model.pose == .sleep ? .sleep : .sit,
                        look: look, width: 112, hopping: model.action == "Zoomies!", still: still)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(model.name).font(.system(size: 18, weight: .bold)).lineLimit(1)
                Text(model.moodText).font(.system(size: 13)).foregroundStyle(Color.hex(0xc9c4bf)).lineLimit(1)
                HStack(spacing: 6) {
                    Button("Feed", action: model.feed)
                    Button("Play", action: model.play).disabled(model.focusEnd != nil)
                    Button("Nap", action: model.nap)
                    if model.other == .timer {
                        Button(action: model.toggleFocus) { Image(systemName: model.focusEnd == nil ? "timer" : "stop.fill") }
                            .help(model.focusEnd == nil ? "Start 25 minutes of focus" : "Stop the timer")
                            .accessibilityLabel(model.focusEnd == nil ? "Start focus timer" : "Stop focus timer")
                    }
                }
                .buttonStyle(PillButton()).padding(.top, 8)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 18).padding(.bottom, 14)
        .frame(width: l.width, height: l.height, alignment: .bottom)
    }
}

struct PillButton: ButtonStyle {
    @Environment(\.isEnabled) private var enabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
            .padding(.horizontal, 13).frame(height: 32)
            .background(Color.hex(configuration.isPressed ? 0x55504c : 0x33302e), in: RoundedRectangle(cornerRadius: 10))
            .opacity(enabled ? 1 : 0.45)
    }
}

struct OtherSideView: View {
    @ObservedObject var model: PetModel
    var still = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        switch model.other {
        case .nothing: EmptyView()
        case .mood: icon(model.mood).frame(width: 24, height: 24)
        case .toy:
            let frozen = still || reduceMotion || model.pose == .sleep
            TimelineView(.animation(minimumInterval: 1 / 20, paused: frozen)) { tl in
                art(model.kind == .cat ? yarn : bone, model.kind == .cat ? "Yarn ball" : "Bone")
                    .frame(width: 24, height: 24)
                    .rotationEffect(.degrees(frozen ? 0 : 25 * sin(tl.date.timeIntervalSinceReferenceDate * .pi / 1.2)))
            }
        case .timer:
            HStack(spacing: 5) {
                ZStack {
                    Circle().stroke(Color.hex(0x4a4643), lineWidth: 2.5)
                    Circle().trim(from: 0, to: model.onBreak ? 0 : model.focusLeft / PetModel.focusLength)
                        .stroke(Color.hex(0x5fd0c5), lineWidth: 2.5).rotationEffect(.degrees(-90))
                }.frame(width: 14, height: 14)
                Text(model.focusText).font(.system(size: 13, weight: .semibold)).monospacedDigit().foregroundStyle(.white).fixedSize()
            }
            .accessibilityElement(children: .ignore).accessibilityLabel("Focus timer, \(model.focusText)")
        }
    }

    private typealias Layer = (d: String, color: Color, line: CGFloat)   // line 0 = filled
    private func art(_ layers: [Layer], _ label: String) -> some View {
        Canvas { g, size in
            g.scaleBy(x: size.width / 28, y: size.height / 28)
            for l in layers {
                l.line == 0 ? g.fill(svgPath(l.d), with: .color(l.color))
                    : g.stroke(svgPath(l.d), with: .color(l.color), style: StrokeStyle(lineWidth: l.line, lineCap: .round))
            }
        }.accessibilityElement().accessibilityLabel(label)
    }
    private func icon(_ mood: Mood) -> some View {
        switch mood {
        case .happy: return art([("M14 24 C4 17 3 12 3 9.5 C3 3.5 11 2.5 14 8 C17 2.5 25 3.5 25 9.5 C25 12 24 17 14 24Z", .hex(0xff6b57), 0), ("M7 10 C7 8 8 7 10 7", .hex(0xffc9c0), 2)], "Happy")
        case .hungry: return art([("M7 13 C8 7 20 7 21 13Z", .hex(0xc98a4b), 0), ("M3 13 L25 13 L22 23 L6 23Z", .hex(0x4fb8c4), 0), ("M3 13 L25 13 L24.4 15.5 L3.6 15.5Z", .hex(0x8fdbe3), 0)], "Hungry")
        case .asleep: return art([("M18 4 C9 5 7 17 14 22 C18 25 23 23 25 19 C16 21 12 11 18 4Z", .hex(0xffe08a), 0)], "Asleep")
        case .playful: return art([("M14 3 L17.3 10.2 L25 11 L19.2 16.2 L21 24 L14 19.8 L7 24 L8.8 16.2 L3 11 L10.7 10.2Z", .hex(0xffc94d), 0)], "Playful")
        }
    }
    // A zero-length stroke with round caps draws a dot.
    private var yarn: [Layer] { [("M14 14 L14.01 14", .hex(0xff7f6b), 20), ("M6 10 C12 9 19 13 22 19 M5 15 C10 14 15 17 18 22 M10 5 C16 7 21 10 23 14", .hex(0xc9402d), 1.8)] }
    private var bone: [Layer] { [("M8 20 L20 8", .hex(0xfff3df), 6), ("M5.5 18.5 L5.51 18.5 M9.5 22.5 L9.51 22.5 M18.5 5.5 L18.51 5.5 M22.5 9.5 L22.51 9.5", .hex(0xfff3df), 7.2)] }
}
