import SwiftUI

/// The one way every form shows a validation error: red text with a warning icon (so it does not rely on
/// colour alone), announced to VoiceOver as soon as it appears or changes.
struct FormErrorView: View {
    let message: String

    var body: some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(.red)
            .onAppear { announce() }
            .onChange(of: message) { announce() }
    }

    private func announce() {
        AccessibilityNotification.Announcement(message).post()
    }
}

#Preview {
    Form { FormErrorView(message: "Title can't be empty.") }
}
