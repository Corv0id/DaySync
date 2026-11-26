import SwiftUI

/// Seven plain SwiftUI bars, Monday first (no charts library).
struct WeeklyBarsView: View {
    let minutesByDay: [Int]

    private let dayLetters = ["M", "T", "W", "T", "F", "S", "S"]
    private let maxBarHeight: CGFloat = 120

    var body: some View {
        let peak = max(minutesByDay.max() ?? 0, 1)
        HStack(alignment: .bottom, spacing: 8) {
            ForEach(Array(minutesByDay.enumerated()), id: \.offset) { index, minutes in
                VStack(spacing: 4) {
                    Text("\(minutes)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(minutes > 0 ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(height: max(4, maxBarHeight * CGFloat(minutes) / CGFloat(peak)))
                    Text(index < dayLetters.count ? dayLetters[index] : "")
                        .font(.caption)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Day \(index + 1): \(minutes) minutes")
            }
        }
        .frame(height: maxBarHeight + 44)
        .padding(.vertical, 4)
    }
}

#Preview {
    WeeklyBarsView(minutesByDay: [50, 75, 0, 25, 100, 0, 30])
        .padding()
}
