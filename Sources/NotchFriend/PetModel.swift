import AppKit
import SwiftUI

enum Place: String, CaseIterable { case left, below, right }
enum OtherSide: String, CaseIterable { case mood, toy, timer, nothing }
enum Activity: String, CaseIterable { case auto, peek, walk, sleep }
enum PetSize: String, CaseIterable { case small, medium, large
    var index: Int { PetSize.allCases.firstIndex(of: self)! }
}
enum Mood { case happy, hungry, playful, asleep }

/// Geometry of the black shape, relative to the centre of the notch.
struct NotchLayout: Equatable {
    var width: CGFloat, height: CGFloat, offset: CGFloat = 0
    var petWidth: CGFloat = 120, petX: CGFloat = 0, petArea: CGFloat = 0
    var otherX: CGFloat = 0, hasOther = false, open = false
}

/// Where the eyes point. Changes up to 20 times a second, so it is kept out of PetModel:
/// there it would redraw everything that shows the model, and leak memory in the settings window.
final class Gaze: ObservableObject {
    @Published var point: CGPoint = .zero
}

final class PetModel: ObservableObject {
    private let store: UserDefaults
    static let focusLength: TimeInterval = 25 * 60
    static let hungryAfter: TimeInterval = 3 * 3600
    static let sleepAfter: TimeInterval = 3 * 60

    // Settings, remembered between launches.
    @Published var kind: PetKind { didSet { store.set(kind.rawValue, forKey: "kind") } }
    @Published var coats: [String: Int] { didSet { store.set(coats, forKey: "coats") } }
    @Published var names: [String: String] { didSet { store.set(names, forKey: "names") } }
    @Published var place: Place { didSet { store.set(place.rawValue, forKey: "place") } }
    @Published var other: OtherSide { didSet { store.set(other.rawValue, forKey: "other"); if other != .timer { focusEnd = nil; onBreak = false } } }
    @Published var size: PetSize { didSet { store.set(size.rawValue, forKey: "size") } }
    @Published var activity: Activity { didSet { store.set(activity.rawValue, forKey: "activity"); napUntil = nil; refreshPose() } }
    @Published var eyesFollow: Bool { didSet { store.set(eyesFollow, forKey: "eyesFollow"); if !eyesFollow { gaze.point = .zero } } }
    @Published var hoverOpens: Bool { didSet { store.set(hoverOpens, forKey: "hoverOpens") } }
    @Published private var lastFed: Date { didSet { store.set(lastFed, forKey: "lastFed") } }

    // Live state.
    @Published var pose: Pose = .peek
    @Published var walkStart = Date()
    @Published var isOpen = false { didSet { if !isOpen { action = nil } } }
    @Published var action: String?
    let gaze = Gaze()
    @Published var focusEnd: Date?
    @Published var onBreak = false
    @Published var now = Date()
    @Published var notch = CGSize(width: 200, height: 37)
    private var napUntil: Date?
    private var nextWalk = Date().addingTimeInterval(20)

    init(store: UserDefaults = .standard) {
        self.store = store
        func read<T: RawRepresentable>(_ key: String, _ fallback: T) -> T where T.RawValue == String {
            store.string(forKey: key).flatMap(T.init(rawValue:)) ?? fallback
        }
        kind = read("kind", .cat); place = read("place", .left); other = read("other", .mood)
        size = read("size", .medium); activity = read("activity", .auto)
        coats = store.dictionary(forKey: "coats") as? [String: Int] ?? [:]
        names = store.dictionary(forKey: "names") as? [String: String] ?? [:]
        eyesFollow = store.object(forKey: "eyesFollow") as? Bool ?? true
        hoverOpens = store.object(forKey: "hoverOpens") as? Bool ?? true
        lastFed = store.object(forKey: "lastFed") as? Date ?? Date()
        refreshPose()
    }

    func coat(_ k: PetKind) -> Int { min(max(coats[k.rawValue] ?? 0, 0), 2) }
    var name: String {
        get { names[kind.rawValue] ?? (kind == .cat ? "Tom" : "Biscuit") }
        set { names[kind.rawValue] = String(newValue.prefix(16)) }
    }
    var isHungry: Bool { now.timeIntervalSince(lastFed) > Self.hungryAfter }
    var mood: Mood { pose == .sleep ? .asleep : isHungry ? .hungry : pose == .walk ? .playful : .happy }
    var moodText: String {
        if let action { return action }
        if focusEnd != nil { return "Napping while you focus" }
        switch mood {
        case .asleep: return "Fast asleep"
        case .hungry: return "Ready for a snack"
        case .playful: return "Out for a stroll"
        case .happy: return kind == .cat ? "Watching your cursor" : "Happy to see you"
        }
    }

    // MARK: Actions
    func feed() { wake(); lastFed = Date(); now = Date(); action = "Nom nom nom" }
    func play() { wake(); lastFed = .distantPast; action = "Zoomies!" }
    func nap() { napUntil = Date().addingTimeInterval(5 * 60); isOpen = false; refreshPose() }
    func toggleFocus() {
        now = Date(); onBreak = false; napUntil = nil
        focusEnd = focusEnd == nil ? now.addingTimeInterval(Self.focusLength) : nil
        refreshPose()
    }
    private func wake() { napUntil = nil; refreshPose() }

    var focusLeft: TimeInterval { focusEnd.map { max(0, $0.timeIntervalSince(now)) } ?? Self.focusLength }
    var focusText: String {
        if onBreak { return "Break" }
        let s = Int(focusLeft.rounded(.up)); return "\(s / 60):" + String(format: "%02d", s % 60)
    }

    // MARK: Once a second
    func tick(_ date: Date = Date(), idle: TimeInterval) {
        if focusEnd != nil || isHungry != (date.timeIntervalSince(lastFed) > Self.hungryAfter) { now = date }
        if let end = focusEnd, date >= end { focusEnd = nil; onBreak = true }
        if let n = napUntil, date >= n { napUntil = nil }
        refreshPose(date, idle: idle)
    }
    func refreshPose(_ date: Date = Date(), idle: TimeInterval = 0) {
        var next: Pose
        if focusEnd != nil || napUntil != nil { next = .sleep } else {
            switch activity {
            case .peek: next = .peek
            case .walk: next = .walk
            case .sleep: next = .sleep
            case .auto:
                if idle > Self.sleepAfter { next = .sleep }
                else if pose == .walk, date.timeIntervalSince(walkStart) < 18 { next = .walk }
                else if date >= nextWalk { next = .walk }
                else { next = .peek }
            }
        }
        guard next != pose else { return }
        if next == .walk { walkStart = date; nextWalk = date.addingTimeInterval(.random(in: 60...120)) }
        pose = next
    }

    // MARK: Geometry
    var layout: NotchLayout {
        if isOpen { return NotchLayout(width: max(400, notch.width + 80), height: notch.height + 122, open: true) }
        let side = place != .below
        let pw: CGFloat = (side ? [42, 52, 62] : [54, 68, 82])[size.index]
        let ph = pose.height(pw)
        guard side else {
            let w = pose == .walk ? max(380, notch.width) : notch.width
            return NotchLayout(width: w, height: notch.height + ph + (pose == .peek ? 4 : 10), petWidth: pw, petArea: w - 24)
        }
        let ext = pose == .walk ? (pw * 2.6).rounded() : max(pw + 24, 76)
        let both = other != .nothing
        let leading: CGFloat = place == .left || both ? ext : 0
        let isLeft = place == .left
        return NotchLayout(width: notch.width + ext * (both ? 2 : 1),
                           height: max(notch.height, ph + (pose == .peek ? 0 : 5)),
                           offset: both ? 0 : (isLeft ? -ext / 2 : ext / 2),
                           petWidth: pw, petX: isLeft ? 0 : leading + notch.width, petArea: ext,
                           otherX: isLeft ? ext + notch.width : 0, hasOther: both)
    }
}
