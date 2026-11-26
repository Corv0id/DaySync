import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var demoStatus: String?
    @State private var deleteStatus: String?
    @State private var error: String?
    @State private var showDeleteConfirmation = false

    var body: some View {
        NavigationStack {
            Form {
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
                    Text(error)
                        .foregroundStyle(.red)
                        .padding()
                }
            }
            .navigationTitle("Settings")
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
}

#Preview {
    SettingsView()
        .modelContainer(for: DaySyncSchema.models, inMemory: true)
}
