import SwiftUI
import DaySyncCore

/// Sheet for a custom focus and break length. The limits live in FocusConfig.custom (core);
/// an error shows its message in red and keeps the sheet open (M5).
struct FocusLengthView: View {
    @Environment(FocusTimerStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var focusMinutes: Int
    @State private var breakMinutes: Int
    @State private var errorMessage: String?

    init(current: FocusConfig) {
        _focusMinutes = State(initialValue: Int(current.focus / 60))
        _breakMinutes = State(initialValue: Int(current.shortBreak / 60))
    }

    var body: some View {
        NavigationStack {
            Form {
                // Free number fields on purpose: the limits are enforced by the core, not by the control.
                Section {
                    TextField("Focus (minutes)", value: $focusMinutes, format: .number)
                        .keyboardType(.numberPad)
                    TextField("Break (minutes)", value: $breakMinutes, format: .number)
                        .keyboardType(.numberPad)
                } footer: {
                    Text("Focus 5 to 120 minutes, break 1 to 30 minutes. Every 4th break lasts three times as long.")
                }
                if let errorMessage {
                    Section {
                        FormErrorView(message: errorMessage)
                    }
                }
            }
            .navigationTitle("Custom length")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
        }
    }

    private func save() {
        do {
            store.setConfig(try FocusConfig.custom(focusMinutes: focusMinutes, breakMinutes: breakMinutes))
            dismiss()
        } catch let error as ValidationError {
            errorMessage = error.message
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
