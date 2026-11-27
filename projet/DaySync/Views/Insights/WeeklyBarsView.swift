import SwiftUI

/// Seven plain SwiftUI bars, Monday first (no charts library).
struct WeeklyBarsView: View {
    let minutesByDay: [Int]
    /// Monday-first index of today when today is in this week, so its day letter can be highlighted.
    var todayIndex: Int? = nil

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
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(minutes > 0 ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(height: max(4, maxBarHeight * CGFloat(minutes) / CGFloat(peak)))
                    Text(index < dayLetters.count ? dayLetters[index] : "")
                        .font(index == todayIndex ? .caption.bold() : .caption)
                        .foregroundStyle(index == todayIndex ? Color.accentColor : Color.primary)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(dayName(index))\(index == todayIndex ? ", today" : ""): \(minutes) minutes of focus")
            }
        }
        .frame(minHeight: maxBarHeight + 44)
        .padding(.vertical, 4)
    }

    /// Monday-first index → full weekday name in the user's language (weekdaySymbols starts on Sunday).
    private func dayName(_ index: Int) -> String {
        let symbols = Calendar.current.weekdaySymbols
        return symbols[(index + 1) % symbols.count]
    }
}

#Preview {
    WeeklyBarsView(minutesByDay: [50, 75, 0, 25, 100, 0, 30], todayIndex: 4)
        .padding()
}
