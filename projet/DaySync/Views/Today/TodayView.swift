import SwiftUI
import SwiftData
import DaySyncCore

/// The Today tab: the tasks of the selected day, ordered by `TaskOrdering`,
/// with a goal-progress header and an empty state.
struct TodayView: View {
    @Environment(\.modelContext) private var modelContext

    @Query private var allTasks: [TaskItem]
    @Query private var goals: [DailyGoal]

    @State private var showAddTask = false
    @State private var showGoalEditor = false

    /// The selected day survives tab switches and rotation. Stored as a stamp so it
    /// round-trips through `@SceneStorage`; `0` means "today".
    @SceneStorage("today.selectedDay") private var selectedDayStamp: Double = 0

    private var selectedDay: Date {
        if selectedDayStamp == 0 {
            return Calendar.current.startOfDay(for: .now)
        }
        return Date(timeIntervalSinceReferenceDate: selectedDayStamp)
    }

    private var selectedDayBinding: Binding<Date> {
        Binding(
            get: { selectedDay },
            set: { selectedDayStamp = Calendar.current.startOfDay(for: $0).timeIntervalSinceReferenceDate }
        )
    }

    private var dayTasks: [TaskItem] {
        allTasks.filter { Calendar.current.isDate($0.day, inSameDayAs: selectedDay) }
    }

    /// Display order comes from the core; the view only maps snapshots back to models.
    private var orderedTasks: [TaskItem] {
        let byID = Dictionary(uniqueKeysWithValues: dayTasks.map { ($0.id, $0) })
        return TaskOrdering.sorted(dayTasks.map(\.snapshot)).compactMap { byID[$0.id] }
    }

    private var goal: DailyGoal? {
        goals.first { Calendar.current.isDate($0.day, inSameDayAs: selectedDay) }
    }

    /// Days in a row with at least one completed task; the rule lives in the core (Streaks.compute).
    private var streak: StreakResult {
        Streaks.compute(tasks: allTasks.map(\.snapshot), today: .now, calendar: .current)
    }

    private var streakRow: some View {
        let result = streak
        let days = result.current == 1 ? "1 day" : "\(result.current) days"
        return HStack(alignment: .top, spacing: 8) {
            Image(systemName: "flame.fill")
                .foregroundStyle(.orange)
                .accessibilityHidden(true)   // decorative: the words say it all
            VStack(alignment: .leading, spacing: 2) {
                Text(result.current == 0 ? "No streak yet" : "\(days) in a row")
                    .font(.headline)
                Text(streakHint(result))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func streakHint(_ result: StreakResult) -> String {
        let best = result.best == 0 ? "" : " Best: \(result.best) \(result.best == 1 ? "day" : "days")."
        if result.doneToday { return best.isEmpty ? "Keep it going tomorrow." : best.trimmingCharacters(in: .whitespaces) }
        return (result.current == 0 ? "Complete a task today to start a streak." : "Complete a task today to keep it going.") + best
    }

    private var doneCount: Int {
        dayTasks.filter(\.isDone).count
    }

    var body: some View {
        List {
            Section {
                DatePicker("Day", selection: selectedDayBinding, displayedComponents: .date)

                if let goal {
                    ProgressView(value: TaskOrdering.goalProgress(doneCount: doneCount, target: goal.targetTasks))
                        .accessibilityLabel("Daily goal progress")
                    Text("\(doneCount) of \(goal.targetTasks) tasks done")
                } else {
                    Text("No daily goal set")
                        .foregroundStyle(.secondary)
                }

                streakRow
            }

            if orderedTasks.isEmpty {
                ContentUnavailableView("No tasks", systemImage: "checklist",
                                       description: Text("No tasks for this day. Tap + to add one."))
            } else {
                Section {
                    ForEach(orderedTasks) { task in
                        NavigationLink(value: task) {
                            TaskRow(task: task) {
                                toggle(task)
                            }
                        }
                        // Swipe right to tick or untick; swipe left still deletes (onDelete below).
                        .swipeActions(edge: .leading) {
                            Button {
                                toggle(task)
                            } label: {
                                Label(task.isDone ? "Not done" : "Done", systemImage: task.isDone ? "arrow.uturn.backward" : "checkmark")
                            }
                            .tint(task.isDone ? .gray : .green)
                        }
                    }
                    .onDelete { offsets in
                        delete(orderedTasks, at: offsets)
                    }
                }
            }
        }
        .navigationDestination(for: TaskItem.self) { task in
            TaskDetailView(task: task)
        }
        .navigationTitle("Today")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showAddTask = true
                } label: {
                    Label("Add task", systemImage: "plus")
                }
            }
            ToolbarItem(placement: .secondaryAction) {
                Button {
                    showGoalEditor = true
                } label: {
                    Label("Daily goal", systemImage: "target")
                }
            }
        }
        .sheet(isPresented: $showAddTask) {
            TaskFormView(day: selectedDay)
        }
        .sheet(isPresented: $showGoalEditor) {
            GoalEditorView(day: selectedDay)
        }
    }

    private func toggle(_ task: TaskItem) {
        task.isDone.toggle()
        task.completedAt = task.isDone ? .now : nil
    }

    private func delete(_ tasks: [TaskItem], at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(tasks[index])
        }
    }
}

#Preview {
    NavigationStack {
        TodayView()
    }
    .modelContainer(for: [TaskItem.self, DailyGoal.self], inMemory: true)
}
