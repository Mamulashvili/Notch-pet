import AppKit
import SwiftUI

/// `NotchFriend --render <folder>` draws the app icon and every state to PNG files, for the build script and visual checks.
@MainActor enum Snapshots {
    static func write(to folder: String) {
        let dir = URL(fileURLWithPath: folder)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        save(Icon(), dir.appendingPathComponent("icon.png"), scale: 1)

        let suite = "NotchFriend.render"
        let store = UserDefaults(suiteName: suite)!
        store.removePersistentDomain(forName: suite)
        func model(_ k: PetKind, _ a: Activity, _ p: Place, _ o: OtherSide = .mood, _ s: PetSize = .medium, _ change: (PetModel) -> Void = { _ in }) -> PetModel {
            let m = PetModel(store: store)
            m.notch = CGSize(width: 208, height: 37)
            m.kind = k; m.activity = a; m.place = p; m.other = o; m.size = s; change(m); return m
        }
        let all: [(String, PetModel)] = [
            ("Cat left, mood", model(.cat, .peek, .left)), ("Dog right, toy", model(.dog, .peek, .right, .toy)),
            ("Cat walking left", model(.cat, .walk, .left, .toy)), ("Dog walking right", model(.dog, .walk, .right)),
            ("Cat asleep right", model(.cat, .sleep, .right)), ("Dog focus timer", model(.dog, .peek, .left, .timer) { $0.toggleFocus() }),
            ("Cat below", model(.cat, .peek, .below)), ("Dog walking below", model(.dog, .walk, .below)),
            ("Cat left, nothing", model(.cat, .peek, .left, .nothing)), ("Dog large, hungry", model(.dog, .peek, .left, .mood, .large) { $0.play() }),
            ("Cat small timer", model(.cat, .walk, .right, .timer, .small)), ("Dog large walking", model(.dog, .walk, .left, .mood, .large)),
            ("Cat open", model(.cat, .peek, .left) { $0.isOpen = true }), ("Dog open with timer", model(.dog, .peek, .left, .timer) { $0.isOpen = true })
        ]
        let sheet = LazyVGrid(columns: [GridItem(.fixed(600)), GridItem(.fixed(600))], spacing: 10) {
            ForEach(all, id: \.0) { item in
                ZStack(alignment: .top) {
                    Color.hex(0x8fd0cb)
                    Color.white.opacity(0.5).frame(height: 38)
                    NotchView(model: item.1, still: true)
                    Text(item.0).font(.system(size: 13)).foregroundStyle(.black).frame(maxHeight: .infinity, alignment: .bottom).padding(4)
                }.frame(width: 600, height: 190).clipped()
            }
        }.padding(10).background(.white)
        save(sheet, dir.appendingPathComponent("states.png"), scale: 1)
        store.removePersistentDomain(forName: suite)
    }
    private static func save<V: View>(_ v: V, _ url: URL, scale: CGFloat) {
        let r = ImageRenderer(content: v); r.scale = scale
        guard let cg = r.cgImage, let png = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:]) else {
            FileHandle.standardError.write(Data("Could not render \(url.lastPathComponent)\n".utf8)); return
        }
        try? png.write(to: url)
    }
    private struct Icon: View {
        var body: some View {
            ZStack(alignment: .top) {
                Color.hex(0x8fd0cb)
                UnevenRoundedRectangle(bottomLeadingRadius: 120, bottomTrailingRadius: 120).fill(.black).frame(width: 640, height: 590)
                PetView(kind: .cat, coat: 0, pose: .peek, width: 600, still: true).padding(.top, 590 - Pose.peek.height(600))
            }
            .frame(width: 824, height: 824).clipShape(RoundedRectangle(cornerRadius: 185, style: .continuous)).padding(100)
        }
    }
}
