import SwiftUI
import DaySyncCore

/// Shows one recommendation passed from InsightsView, including the numbers that triggered it (M2).
struct RecommendationDetailView: View {
    let recommendation: Recommendation

    private var categoryName: String {
        switch recommendation.category {
        case .work: "Work"
        case .breaks: "Breaks"
        case .rest: "Rest"
        }
    }

    var body: some View {
        List {
            Section {
                Text(recommendation.message)
                    .font(.body)
            }
            Section("Why you see this") {
                Text(recommendation.reason)
                    .font(.body)
            }
            Section {
                LabeledContent("Category", value: categoryName)
                LabeledContent("Rule", value: recommendation.id)
                LabeledContent("Priority", value: "\(recommendation.priority) of 3")
            }
        }
        .navigationTitle(recommendation.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        RecommendationDetailView(recommendation: Recommendation(
            id: "R1", category: .work, priority: 1, title: "Plan deep work in the morning",
            message: "You get the most done in the morning.", reason: "62% of your focus and completed tasks fall in the morning."))
    }
}
