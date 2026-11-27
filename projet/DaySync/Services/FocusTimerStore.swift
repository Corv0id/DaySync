import Foundation
import Observation
import SwiftData
import DaySyncCore

/// Owns the app's single FocusTimer. Every change is saved as JSON in UserDefaults, so a running timer
/// survives a full close: the state stores an absolute end time, not a countdown (M7).
@MainActor
@Observable
final class FocusTimerStore {
    private static let timerKey = "focusTimer.v1"
    private static let taskKey = "focusTimer.linkedTaskID"

    private(set) var timer: FocusTimer
    /// Task the current block was started for; saved too, so the link survives a relaunch.
    private(set) var linkedTaskID: UUID?
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.timerKey),
           let saved = try? JSONDecoder().decode(FocusTimer.self, from: data) {
            timer = saved
        } else {
            timer = FocusTimer()
        }
        linkedTaskID = defaults.string(forKey: Self.taskKey).flatMap(UUID.init(uuidString:))
    }

    var phase: FocusPhase? {
        switch timer.state {
        case .idle: nil
        case let .running(phase, _), let .paused(phase, _): phase
        }
    }

    var isIdle: Bool { timer.state == .idle }
    var isRunning: Bool { if case .running = timer.state { true } else { false } }
    var isDemoSpeed: Bool { timer.config == .demo }

    func start(taskID: UUID?, now: Date = .now, in context: ModelContext) {
        linkedTaskID = taskID
        send(.start, now: now, in: context)
    }

    /// Passes one event to the core state machine, logs a finished focus block, then saves.
    func send(_ event: FocusEvent, now: Date = .now, in context: ModelContext) {
        let before = timer
        if let finished = timer.handle(event, now: now) {
            context.insert(FocusSession(start: finished.start, end: finished.end,
                                        plannedMinutes: finished.plannedMinutes,
                                        actualMinutes: finished.actualMinutes,
                                        completed: finished.completed, taskID: linkedTaskID))
        }
        recordBreak(before: before, in: context)
        if timer != before { save() }
    }

    /// Applies every phase end that happened while the app was closed or on another tab
    /// (a focus block and its break can both have ended), one tick per transition.
    func catchUp(now: Date = .now, in context: ModelContext) {
        for _ in 0..<3 {
            let before = timer.state
            send(.tick, now: now, in: context)
            if timer.state == before { return }
        }
    }

    /// The block lengths can only change while idle, so a running block keeps its length.
    /// The config is part of the saved timer JSON, so the chosen length survives a full close.
    func setConfig(_ config: FocusConfig) {
        guard isIdle else { return }
        timer.config = config
        save()
    }

    func setDemoSpeed(_ on: Bool) {
        setConfig(on ? .demo : .standard)
    }

    /// A break belongs to the focus block just before it, which is the most recent session.
    private func recordBreak(before: FocusTimer, in context: ModelContext) {
        let taken = timer.breaksTaken - before.breaksTaken
        let skipped = timer.breaksSkipped - before.breaksSkipped
        guard taken > 0 || skipped > 0 else { return }
        var latest = FetchDescriptor<FocusSession>(sortBy: [SortDescriptor(\.end, order: .reverse)])
        latest.fetchLimit = 1
        guard let session = try? context.fetch(latest).first else { return }
        session.breaksTaken += taken
        session.breaksSkipped += skipped
    }

    private func save() {
        if let data = try? JSONEncoder().encode(timer) {
            defaults.set(data, forKey: Self.timerKey)
        }
        defaults.set(linkedTaskID?.uuidString, forKey: Self.taskKey)
    }
}
