import Foundation
import Observation

enum AppTab: Hashable {
    case today, sleep, focus, insights
}

/// Cross-tab navigation state. Lives in memory only, so it resets to Today on a full close (by design).
@Observable
final class AppRouter {
    var selectedTab: AppTab = .today
    /// Set by TaskDetailView's "Focus on this task", read by FocusView.
    var focusTaskID: UUID?
}
