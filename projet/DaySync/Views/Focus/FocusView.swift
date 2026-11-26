import SwiftUI
import SwiftData
import DaySyncCore

struct FocusView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(AppRouter.self) private var router
    @Environment(FocusTimerStore.self) private var store
    @Query private var tasks: [TaskItem]
    @Query private var sessions: [FocusSession]

    /// The task chosen in TaskDetailView, or the one the running block was started for (kept after a relaunch).
    private var linkedTask: TaskItem? {
        guard let id = router.focusTaskID ?? store.linkedTaskID else { return nil }
        return tasks.first { $0.id == id }
    }

    private var focusMinutesToday: Int {
        sessions.filter { Calendar.current.isDateInToday($0.start) }.reduce(0) { $0 + $1.actualMinutes }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                taskHeader
                Text(phaseTitle)
                    .font(.title2)
                    .foregroundStyle(.secondary)
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    Text(Duration.seconds(store.timer.remaining(now: context.date).rounded(.up)),
                         format: .time(pattern: .minuteSecond))
                        .font(.largeTitle.monospacedDigit().bold())
                        .accessibilityLabel("Time remaining")
                }
                controls
                VStack(spacing: 4) {
                    Text("Focus blocks completed: \(store.timer.completedFocusBlocks)")
                    Text("Focus today: \(focusMinutesToday) min")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                #if DEBUG
                Toggle("Demo speed (1 min focus, 20 s breaks)", isOn: Binding(
                    get: { store.isDemoSpeed },
                    set: { store.setDemoSpeed($0) }))
                    .disabled(!store.isIdle)
                #endif
            }
            .padding()
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Focus")
    }

    @ViewBuilder private var taskHeader: some View {
        if let linkedTask {
            Label(linkedTask.title, systemImage: "checklist")
                .font(.headline)
        } else {
            Text("No task linked. Open a task and tap \"Focus on this task\".")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var phaseTitle: String {
        switch store.phase {
        case nil: "Ready"
        case .focus: store.isRunning ? "Focus" : "Focus (paused)"
        case .shortBreak: store.isRunning ? "Short break" : "Short break (paused)"
        case .longBreak: store.isRunning ? "Long break" : "Long break (paused)"
        }
    }

    @ViewBuilder private var controls: some View {
        if store.isIdle {
            Button("Start") { store.start(taskID: linkedTask?.id, in: modelContext) }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        } else {
            HStack(spacing: 12) {
                if store.isRunning {
                    Button("Pause") { store.send(.pause, in: modelContext) }
                        .buttonStyle(.borderedProminent)
                } else {
                    Button("Resume") { store.send(.resume, in: modelContext) }
                        .buttonStyle(.borderedProminent)
                }
                if store.phase != .focus {
                    Button("Skip break") { store.send(.skipBreak, in: modelContext) }
                        .buttonStyle(.bordered)
                }
                Button("Reset", role: .destructive) { store.send(.reset, in: modelContext) }
                    .buttonStyle(.bordered)
            }
            .controlSize(.large)
        }
    }
}

#Preview {
    NavigationStack { FocusView() }
        .environment(AppRouter())
        .environment(FocusTimerStore(defaults: UserDefaults(suiteName: "preview")!))
        .modelContainer(for: DaySyncSchema.models, inMemory: true)
}
