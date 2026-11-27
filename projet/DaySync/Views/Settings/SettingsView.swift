import SwiftUI
import SwiftData
import UIKit

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var demoStatus: String?
    @State private var deleteStatus: String?
    @State private var error: String?
    @State private var showDeleteConfirmation = false
    @State private var reminder = BedtimeReminder()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Remind me before bed", isOn: Binding(
                        get: { reminder.isOn },
                        set: { on in Task { if on { await reminder.turnOn() } else { reminder.turnOff() } } }))
                    DatePicker("Bedtime", selection: Binding(
                        get: { date(fromMinutes: reminder.bedtimeMinutes) },
                        set: { date in Task { await reminder.setBedtime(minutes: minutes(of: date)) } }),
                               displayedComponents: .hourAndMinute)
                    if let status = reminder.statusMessage {
                        Text(status)
                            .foregroundStyle(.secondary)
                    }
                    if let denied = reminder.errorMessage {
                        FormErrorView(message: denied)
                        Link("Open Settings", destination: URL(string: UIApplication.openSettingsURLString)!)
                    }
                } header: {
                    Text("Bedtime reminder")
                } footer: {
                    Text("Optional: a notification 15 minutes before your bedtime. The app works the same without it.")
                }

                Section("Demo") {
                    Button("Load demo data") {
                        do {
                            try DemoSeeder.loadDemo(in: modelContext)
                            demoStatus = "Demo data loaded."
                            error = nil
                        } catch {
                            self.error = error.localizedDescription
                        }
                    }
                    if let demoStatus {
                        Text(demoStatus)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Data") {
                    Button("Delete all data", role: .destructive) {
                        showDeleteConfirmation = true
                    }
                    if let deleteStatus {
                        Text(deleteStatus)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if let error {
                    FormErrorView(message: error)
                        .padding()
                }
            }
            .navigationTitle("Settings")
            .task { await reminder.refresh() }
            .toolbar {
                Button("Done") { dismiss() }
            }
            .confirmationDialog("Delete all data?", isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
                Button("Delete everything", role: .destructive) {
                    do {
                        try DemoSeeder.deleteAll(in: modelContext)
                        deleteStatus = "All data deleted."
                        error = nil
                    } catch {
                        self.error = error.localizedDescription
                    }
                }
                Button("Cancel", role: .cancel) { }
            }
        }
    }

    private func date(fromMinutes minutes: Int) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
    }

    private func minutes(of date: Date) -> Int {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }
}

#Preview {
    SettingsView()
        .modelContainer(for: DaySyncSchema.models, inMemory: true)
}
