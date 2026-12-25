import AppKit

/// `NotchFriend --check <folder>` runs the real windows with a simulated pointer and throwaway settings, then quits.
@MainActor enum SelfCheck {
    static func start(saving folder: String) -> AppDelegate {
        let suite = "NotchFriend.check", store = UserDefaults(suiteName: suite)!
        store.removePersistentDomain(forName: suite)
        let app = AppDelegate(store: store)
        var mouse = CGPoint(x: -5000, y: -5000), failures = 0
        app.pointer = { mouse }
        func expect(_ ok: Bool, _ what: String) { print(ok ? "ok    " : "FAIL  ", what); if !ok { failures += 1 } }
        func wait(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }
        func shot(_ v: NSView, _ name: String) {
            guard let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds) else { return }
            v.cacheDisplay(in: v.bounds, to: rep)
            try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name))
        }
        func click(_ x: CGFloat, _ y: CGFloat) async {   // window coordinates
            for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
                app.panel.sendEvent(NSEvent.mouseEvent(with: type, location: CGPoint(x: x, y: y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                       windowNumber: app.panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!)
                await wait(0.1)
            }
        }
        Task { @MainActor in
            await wait(1.2)
            let sandboxed = ProcessInfo.processInfo.environment["APP_SANDBOX_CONTAINER_ID"] != nil
            print(sandboxed ? "sandboxed (pictures are not saved)" : "not sandboxed", Bundle.main.bundleIdentifier ?? "no bundle")
            let idle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
            expect(idle >= 0 && idle < 1_000_000, "can tell how long the Mac has been idle")
            let real = NSEvent.mouseLocation
            expect(NSScreen.screens.contains { $0.frame.insetBy(dx: -2, dy: -2).contains(real) }, "can read the real pointer position")
            let m = app.model, f = app.panel.frame, h = f.height
            print("notch", m.notch, "panel", f)
            expect(app.settings?.isVisible == true, "settings open on first launch")
            if let v = app.settings?.contentView { shot(v, "settings.png") }
            shot(app.panel.contentView!, "closed.png")
            expect(app.panel.ignoresMouseEvents, "clicks pass through when the pointer is away")
            mouse = CGPoint(x: f.midX + 300, y: f.maxY - 10); await wait(0.4)
            expect(app.panel.ignoresMouseEvents && !m.isOpen, "menu bar beside the pet stays clickable")
            mouse = CGPoint(x: f.midX - 130, y: f.maxY - 1); await wait(0.8)
            expect(m.isOpen && !app.panel.ignoresMouseEvents, "pointing at the pet opens the panel")
            shot(app.panel.contentView!, "open.png")
            let left = f.width / 2 - m.layout.width / 2, y = h - m.layout.height + 30   // button row
            await click(left + 235, y); expect(m.action == "Zoomies!" && m.isHungry, "Play works")
            await click(left + 172, y); expect(m.action == "Nom nom nom" && !m.isHungry, "Feed works")
            await click(left + 294, y); await wait(0.5); expect(m.pose == .sleep && !m.isOpen, "Nap works")
            mouse = CGPoint(x: -5000, y: -5000); await wait(0.7)
            expect(!m.isOpen, "moving away closes the panel")
            m.hoverOpens = false; mouse = CGPoint(x: f.midX - 130, y: f.maxY - 10); await wait(0.5)
            expect(!m.isOpen, "no opening on hover when that setting is off")
            await click(f.width / 2 - 130, h - 15); expect(m.isOpen, "click opens it instead")
            mouse = CGPoint(x: -5000, y: -5000); await wait(0.7)
            m.other = .timer; m.toggleFocus(); expect(m.pose == .sleep && m.focusText == "25:00", "focus timer starts, pet sleeps")
            await wait(2.2); expect(["24:58", "24:59"].contains(m.focusText), "timer counts down (\(m.focusText))")
            m.focusEnd = Date(); await wait(1.2); expect(m.onBreak && m.focusText == "Break" && m.pose == .peek, "timer ends with a break")
            m.kind = .dog; m.name = "Rex"; m.place = .right; m.coats["dog"] = 2
            let again = PetModel(store: store)
            expect(again.kind == .dog && again.name == "Rex" && again.place == .right && again.coat(.dog) == 2, "settings are remembered")
            m.activity = .auto; m.refreshPose(idle: 200); expect(m.pose == .sleep, "falls asleep when the Mac is idle")
            m.refreshPose(Date().addingTimeInterval(200), idle: 0); expect(m.pose == .walk, "goes for a walk by itself")
            await wait(0.6); shot(app.panel.contentView!, "walk.png")
            m.place = .below; await wait(0.4); if let v = app.settings?.contentView { shot(v, "settings-below.png") }
            m.activity = .peek
            var redraws = 0
            let watch = m.objectWillChange.sink { redraws += 1 }
            let before = m.gaze.point; mouse = CGPoint(x: f.midX + 300, y: f.midY - 300); await wait(0.3)
            expect(m.gaze.point != before && redraws == 0, "eyes follow the pointer without redrawing everything")
            watch.cancel()
            let closed = { [weak c = app.settings?.contentViewController] in c }
            app.settings?.performClose(nil); await wait(1)
            expect(app.settings == nil && closed() == nil, "closing settings frees the window")
            app.showSettings(); await wait(0.3); expect(app.settings?.isVisible == true, "settings open again")
            store.removePersistentDomain(forName: suite)
            print(failures == 0 ? "All checks passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
        }
        return app
    }
}
