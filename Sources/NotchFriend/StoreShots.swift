import AppKit
import SwiftUI

/// `NotchFriend --store <folder>` draws the App Store screenshots (2880 x 1800) from the app's real views.
@MainActor enum StoreShots {
    private static let suite = "NotchFriend.store"
    private static let store = UserDefaults(suiteName: suite)!

    static func start(saving folder: String) {
        let dir = URL(fileURLWithPath: folder)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        Task { @MainActor in
            let teal = Color.hex(0x8fd0cb), peach = Color.hex(0xffcfa8), night = Color.hex(0x24505c), rose = Color.hex(0xf6b9b0), sky = Color.hex(0xb5d6f2)
            let ink = Color.hex(0x18343a)
            save(Shot(title: "A cat or dog\nfor your notch", ground: teal, ink: ink) {
                notch(model(.cat, .left, .mood), 2.6)
                HStack(alignment: .bottom, spacing: 90) {
                    PetView(kind: .cat, coat: 0, pose: .sit, width: 380, still: true)
                    PetView(kind: .dog, coat: 0, pose: .sit, width: 380, still: true)
                }.padding(.top, 180)
            }, dir, "1-hello.png")
            save(Shot(title: "Feed it, play with it,\nor let it nap", ground: peach, ink: Color.hex(0x4a2410)) {
                notch(model(.cat, .left, .mood) { $0.isOpen = true }, 2.6)
            }, dir, "2-care.png")
            let dog = model(.dog, .right, .toy)
            if let settings = await capture(dog) {
                save(Shot(title: nil, ground: sky, ink: ink) {
                    notch(dog, 1.5)
                    HStack(spacing: 70) {
                        Text("Make it\nyours").font(.system(size: 84, weight: .heavy, design: .rounded)).foregroundStyle(ink)
                        settings.clipShape(RoundedRectangle(cornerRadius: 18)).shadow(color: .black.opacity(0.25), radius: 30, y: 14)
                    }.padding(.top, 130)
                }, dir, "3-settings.png")
            }
            save(Shot(title: "Focus while\nyour friend sleeps", ground: night, ink: .white) {
                notch(model(.dog, .left, .timer) { $0.toggleFocus() }, 2.6)
                PetView(kind: .dog, coat: 0, pose: .sleep, width: 520, still: true).padding(.top, 175)
            }, dir, "4-focus.png")
            save(Shot(title: nil, ground: rose, ink: Color.hex(0x4a1c1c)) {
                VStack(spacing: 34) {
                    ForEach([("Left", Place.left, PetKind.cat), ("Below", .below, .dog), ("Right", .right, .cat)], id: \.0) { name, place, kind in
                        ZStack(alignment: .top) {
                            Color.white.opacity(0.45)
                            notch(model(kind, place, .mood) { if kind == .cat { $0.coats["cat"] = place == .left ? 1 : 2 } }, 1.7)
                        }.frame(width: 960, height: 172, alignment: .top).clipShape(RoundedRectangle(cornerRadius: 24))
                            .overlay(alignment: .bottomLeading) { Text(name).font(.system(size: 30, weight: .bold, design: .rounded)).padding(22) }
                    }
                    Text("Sits where you like").font(.system(size: 72, weight: .heavy, design: .rounded)).padding(.top, 16)
                }.foregroundStyle(Color.hex(0x4a1c1c)).padding(.top, 60)
            }, dir, "5-position.png")
            store.removePersistentDomain(forName: suite)
            exit(0)
        }
    }

    private static func model(_ k: PetKind, _ p: Place, _ o: OtherSide, _ change: (PetModel) -> Void = { _ in }) -> PetModel {
        store.removePersistentDomain(forName: suite)
        let m = PetModel(store: store)
        m.notch = CGSize(width: 208, height: 37); m.kind = k; m.place = p; m.other = o; m.activity = .peek
        change(m); return m
    }
    /// The real notch view, drawn at high resolution so it stays sharp when enlarged.
    private static func notch(_ m: PetModel, _ zoom: CGFloat) -> some View {
        let r = ImageRenderer(content: NotchView(model: m, still: true).frame(width: 540, height: 200))
        r.scale = zoom * 2
        return Image(decorative: r.cgImage!, scale: zoom * 2).resizable().frame(width: 540 * zoom, height: 200 * zoom)
    }
    /// Native controls only draw in a real window, so Settings is captured from one off screen.
    private static func capture(_ m: PetModel) async -> Image? {
        let host = NSHostingView(rootView: SettingsView(model: m).background(Color(nsColor: .windowBackgroundColor)).environment(\.colorScheme, .light))
        let w = NSWindow(contentRect: CGRect(origin: CGPoint(x: -4000, y: -4000), size: host.fittingSize), styleMask: [.titled], backing: .buffered, defer: false)
        w.appearance = NSAppearance(named: .aqua); w.contentView = host; NSApp.activate(ignoringOtherApps: true); w.makeKeyAndOrderFront(nil); w.makeFirstResponder(nil)
        try? await Task.sleep(for: .seconds(1))
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: rep); w.orderOut(nil)
        return rep.cgImage.map { Image(decorative: $0, scale: CGFloat(rep.pixelsWide) / host.bounds.width) }
    }
    private static func save<V: View>(_ v: V, _ dir: URL, _ name: String) {
        let r = ImageRenderer(content: v.frame(width: 1440, height: 900).environment(\.colorScheme, .light)); r.scale = 2
        // The App Store refuses pictures with transparency, so flatten to an opaque bitmap.
        guard let img = r.cgImage, let c = CGContext(data: nil, width: 2880, height: 1800, bitsPerComponent: 8, bytesPerRow: 0,
              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { print("Could not draw \(name)"); exit(1) }
        c.draw(img, in: CGRect(x: 0, y: 0, width: 2880, height: 1800))
        try? NSBitmapImageRep(cgImage: c.makeImage()!).representation(using: .png, properties: [:])?.write(to: dir.appendingPathComponent(name))
        print("saved", name)
    }
    private struct Shot<C: View>: View {
        let title: String?, ground: Color, ink: Color
        @ViewBuilder let content: C
        var body: some View {
            ZStack(alignment: .top) {
                ground
                content
                if let title {
                    Text(title).font(.system(size: 96, weight: .heavy, design: .rounded)).foregroundStyle(ink)
                        .multilineTextAlignment(.center).lineSpacing(-4).frame(maxHeight: .infinity, alignment: .bottom).padding(.bottom, 64)
                }
            }.clipped()
        }
    }
}
