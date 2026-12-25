import AppKit
import SwiftUI

/// Sits above the menu bar and is allowed to cover the notch area.
final class NotchPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}
final class NotchHost: NSHostingView<NotchView> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let model: PetModel
    let store: UserDefaults
    var pointer: () -> CGPoint = { NSEvent.mouseLocation }   // replaced by --check
    init(store: UserDefaults = .standard) { self.store = store; model = PetModel(store: store) }
    private let canvas = CGSize(width: 760, height: 220)
    private(set) var panel: NotchPanel!
    private var status: NSStatusItem!
    private(set) var settings: NSWindow?
    private var timer: Timer?
    private var lastSecond = 0
    private var wasOpen = false, waitForExit = false
    private var hoverSince: Date?, awaySince: Date?

    func applicationDidFinishLaunching(_ n: Notification) {
        panel = NotchPanel(contentRect: CGRect(origin: .zero, size: canvas), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.backgroundColor = .clear; panel.isOpaque = false; panel.hasShadow = false
        panel.hidesOnDeactivate = false; panel.isReleasedWhenClosed = false; panel.ignoresMouseEvents = true
        let host = NotchHost(rootView: NotchView(model: model))
        host.sizingOptions = []; host.safeAreaRegions = []
        panel.contentView = host
        placePanel(); panel.orderFrontRegardless()
        NotificationCenter.default.addObserver(self, selector: #selector(placePanel), name: NSApplication.didChangeScreenParametersNotification, object: nil)

        makeMenus()
        let t = Timer(timeInterval: 1 / 20, repeats: true) { [weak self] _ in self?.poll() }
        t.tolerance = 0.02; RunLoop.main.add(t, forMode: .common); timer = t

        if !store.bool(forKey: "launchedBefore") {
            store.set(true, forKey: "launchedBefore"); showSettings()
        }
    }
    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool { showSettings(); return true }

    /// Uses the display with a notch; other displays get a notch-sized shape at the top.
    @objc private func placePanel() {
        guard let s = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? NSScreen.screens.first else { return }
        var size = CGSize(width: 200, height: max(24, s.frame.maxY - s.visibleFrame.maxY)), mid = s.frame.midX
        if s.safeAreaInsets.top > 0, let l = s.auxiliaryTopLeftArea, let r = s.auxiliaryTopRightArea {
            size = CGSize(width: r.minX - l.maxX, height: s.safeAreaInsets.top); mid = (l.maxX + r.minX) / 2
        }
        if model.notch != size { model.notch = size }
        panel.setFrame(CGRect(x: mid - canvas.width / 2, y: s.frame.maxY - canvas.height, width: canvas.width, height: canvas.height), display: true)
    }

    private func poll() {
        let now = Date(), mouse = pointer()
        let second = Int(now.timeIntervalSinceReferenceDate)
        if second != lastSecond {
            lastSecond = second
            model.tick(now, idle: CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!))
        }
        guard panel.isVisible else { return }
        let l = model.layout, f = panel.frame
        let shape = CGRect(x: f.midX + l.offset - l.width / 2, y: f.maxY - l.height, width: l.width, height: l.height + 2)
        let inside = shape.contains(mouse)
        // Clicks outside the black shape go to whatever is underneath.
        if panel.ignoresMouseEvents == inside { panel.ignoresMouseEvents = !inside }
        // Closed from inside (Nap): stay closed until the pointer leaves.
        if wasOpen, !model.isOpen, inside { waitForExit = true }
        if inside {
            awaySince = nil
            if hoverSince == nil { hoverSince = now }
            if model.hoverOpens, !model.isOpen, !waitForExit, now.timeIntervalSince(hoverSince!) > 0.15 { model.isOpen = true }
        } else {
            hoverSince = nil; waitForExit = false
            if awaySince == nil { awaySince = now }
            if model.isOpen, now.timeIntervalSince(awaySince!) > 0.3 { model.isOpen = false }
        }
        wasOpen = model.isOpen
        if model.eyesFollow, model.pose != .sleep {
            let petX = l.open ? shape.minX + 74 : model.place == .below ? f.midX : shape.minX + l.petX + l.petArea / 2
            let dx = mouse.x - petX, dy = (f.maxY - 24) - mouse.y, d = max(1, hypot(dx, dy)), k = min(1, d / 90)
            let look = CGPoint(x: (dx / d * k * 5).rounded() / 5, y: (dy / d * k * 5).rounded() / 5)
            if look != model.gaze.point { model.gaze.point = look }
        }
    }

    // MARK: Menus
    private func makeMenus() {
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        status.button?.image = NSImage(systemSymbolName: "pawprint.fill", accessibilityDescription: "NotchFriend")
        let m = NSMenu()
        m.addItem(withTitle: "Settings…", action: #selector(showSettings), keyEquivalent: ",").target = self
        m.addItem(withTitle: "Hide Pet", action: #selector(togglePet), keyEquivalent: "").target = self
        m.addItem(.separator())
        m.addItem(withTitle: "Quit NotchFriend", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        status.menu = m
        // Editing shortcuts for the name field.
        let main = NSMenu(), app = NSMenuItem(), edit = NSMenuItem()
        app.submenu = NSMenu(); edit.submenu = NSMenu(title: "Edit")
        app.submenu!.addItem(withTitle: "Quit NotchFriend", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        edit.submenu!.addItem(withTitle: "Cut", action: #selector(NSText.cut), keyEquivalent: "x")
        edit.submenu!.addItem(withTitle: "Copy", action: #selector(NSText.copy), keyEquivalent: "c")
        edit.submenu!.addItem(withTitle: "Paste", action: #selector(NSText.paste), keyEquivalent: "v")
        edit.submenu!.addItem(withTitle: "Select All", action: #selector(NSText.selectAll), keyEquivalent: "a")
        edit.submenu!.addItem(withTitle: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w")
        main.items = [app, edit]; NSApp.mainMenu = main
    }
    @objc private func togglePet(_ item: NSMenuItem) {
        if panel.isVisible { panel.orderOut(nil); item.title = "Show Pet" } else { panel.orderFrontRegardless(); item.title = "Hide Pet" }
    }
    /// A closed window that is kept would go on redrawing out of sight.
    func windowWillClose(_ n: Notification) {
        guard let w = n.object as? NSWindow, w === settings else { return }
        settings = nil
        DispatchQueue.main.async { w.contentViewController = nil }   // after AppKit has finished closing it
    }
    @objc func showSettings() {
        if settings == nil {
            let c = NSHostingController(rootView: SettingsView(model: model)); c.sizingOptions = [.preferredContentSize]
            let w = NSWindow(contentViewController: c)
            w.title = "NotchFriend Settings"; w.styleMask = [.titled, .closable]; w.isReleasedWhenClosed = false; w.center()
            w.delegate = self; settings = w
        }
        NSApp.activate(ignoringOtherApps: true); settings!.makeKeyAndOrderFront(nil)
    }
}

@main
struct Main {
    static var delegate: AppDelegate!
    @MainActor static func main() {
        let args = CommandLine.arguments
        if let i = args.firstIndex(of: "--render"), i + 1 < args.count { Snapshots.write(to: args[i + 1]); return }
        let app = NSApplication.shared
        if let i = args.firstIndex(of: "--store"), i + 1 < args.count { app.setActivationPolicy(.accessory); StoreShots.start(saving: args[i + 1]); app.run(); return }
        if let i = args.firstIndex(of: "--check"), i + 1 < args.count { delegate = SelfCheck.start(saving: args[i + 1]) } else { delegate = AppDelegate() }
        app.delegate = delegate; app.setActivationPolicy(.accessory); app.run()
    }
}
