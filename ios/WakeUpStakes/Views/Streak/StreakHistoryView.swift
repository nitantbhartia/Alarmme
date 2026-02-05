import SwiftUI

struct StreakHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var alarmManager: AlarmManager
    @State private var selectedMonth = Date()

    private var stats: AlarmStats {
        alarmManager.calculateStats()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    // Current Streak Hero
                    StreakHeroCard(streak: alarmManager.streak)

                    // Calendar Heat Map
                    CalendarHeatMap(
                        events: alarmManager.recentEvents,
                        selectedMonth: $selectedMonth
                    )

                    // Stats Grid
                    StatsGridView(stats: stats)

                    // Weekly Trend
                    WeeklyTrendView(events: alarmManager.recentEvents)
                }
                .padding(24)
            }
            .background(Color.background)
            .navigationTitle("Your Progress")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.accent)
                }
            }
        }
    }
}

// MARK: - Streak Hero Card
struct StreakHeroCard: View {
    let streak: Streak
    @State private var flameScale: CGFloat = 1.0

    var body: some View {
        VStack(spacing: 16) {
            // Flame with animation
            ZStack {
                // Glow
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color.ember.opacity(0.3), .clear],
                            center: .center,
                            startRadius: 20,
                            endRadius: 60
                        )
                    )
                    .frame(width: 120, height: 120)
                    .scaleEffect(flameScale)

                Image(systemName: "flame.fill")
                    .font(.system(size: 64))
                    .foregroundColor(.ember)
                    .scaleEffect(flameScale)
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                    flameScale = 1.1
                }
            }

            VStack(spacing: 4) {
                Text("\(streak.currentStreak)")
                    .font(.streakCount)
                    .foregroundColor(.textPrimary)

                Text("day streak")
                    .font(.title3)
                    .foregroundColor(.textSecondary)
            }

            if streak.longestStreak > streak.currentStreak {
                Text("Longest: \(streak.longestStreak) days")
                    .font(.footnote)
                    .foregroundColor(.textMuted)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

// MARK: - Calendar Heat Map
struct CalendarHeatMap: View {
    let events: [AlarmEvent]
    @Binding var selectedMonth: Date

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    private var monthDays: [Date] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: selectedMonth),
              let monthFirstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start) else {
            return []
        }

        var days: [Date] = []
        var current = monthFirstWeek.start

        while current < monthInterval.end || calendar.component(.weekday, from: current) != 1 {
            days.append(current)
            current = calendar.date(byAdding: .day, value: 1, to: current)!
        }

        return days
    }

    var body: some View {
        VStack(spacing: 16) {
            // Month Navigation
            HStack {
                Button {
                    withAnimation {
                        selectedMonth = calendar.date(byAdding: .month, value: -1, to: selectedMonth)!
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.accent)
                }

                Spacer()

                Text(monthString)
                    .font(.headline)
                    .foregroundColor(.textPrimary)

                Spacer()

                Button {
                    withAnimation {
                        selectedMonth = calendar.date(byAdding: .month, value: 1, to: selectedMonth)!
                    }
                } label: {
                    Image(systemName: "chevron.right")
                        .foregroundColor(.accent)
                }
                .disabled(calendar.isDate(selectedMonth, equalTo: Date(), toGranularity: .month))
            }

            // Weekday Headers
            HStack(spacing: 4) {
                ForEach(["S", "M", "T", "W", "T", "F", "S"], id: \.self) { day in
                    Text(day)
                        .font(.caption2)
                        .foregroundColor(.textMuted)
                        .frame(maxWidth: .infinity)
                }
            }

            // Calendar Grid
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(monthDays, id: \.self) { date in
                    CalendarDayCell(
                        date: date,
                        isCurrentMonth: calendar.isDate(date, equalTo: selectedMonth, toGranularity: .month),
                        event: eventFor(date: date)
                    )
                }
            }

            // Legend
            HStack(spacing: 16) {
                LegendItem(color: .heatHigh, label: "Woke up")
                LegendItem(color: .danger, label: "Snoozed")
                LegendItem(color: .heatNone, label: "No alarm")
            }
            .font(.caption)
        }
        .padding(20)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    private var monthString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: selectedMonth)
    }

    private func eventFor(date: Date) -> AlarmEvent? {
        events.first { event in
            calendar.isDate(event.date, inSameDayAs: date)
        }
    }
}

struct CalendarDayCell: View {
    let date: Date
    let isCurrentMonth: Bool
    let event: AlarmEvent?

    private var calendar: Calendar { Calendar.current }
    private var isToday: Bool { calendar.isDateInToday(date) }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6)
                .fill(cellColor)
                .aspectRatio(1, contentMode: .fit)

            Text("\(calendar.component(.day, from: date))")
                .font(.caption2)
                .fontWeight(isToday ? .bold : .regular)
                .foregroundColor(textColor)
        }
        .opacity(isCurrentMonth ? 1 : 0.3)
    }

    private var cellColor: Color {
        guard isCurrentMonth else { return .clear }

        if let event = event {
            switch event.result {
            case .wokeUp:
                return .heatHigh
            case .snoozed:
                return .danger.opacity(0.7)
            case .missed:
                return .danger
            case .dismissed:
                return .heatLow
            }
        }

        return .heatNone
    }

    private var textColor: Color {
        if let event = event {
            switch event.result {
            case .wokeUp, .snoozed:
                return .background
            default:
                return .textSecondary
            }
        }
        return .textSecondary
    }
}

struct LegendItem: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 12, height: 12)

            Text(label)
                .foregroundColor(.textSecondary)
        }
    }
}

// MARK: - Stats Grid
struct StatsGridView: View {
    let stats: AlarmStats

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            StatCard(
                title: "Money Saved",
                value: "$\(NSDecimalNumber(decimal: stats.moneySaved).stringValue)",
                subtitle: "by waking up",
                color: .success
            )

            StatCard(
                title: "Money Lost",
                value: "$\(NSDecimalNumber(decimal: stats.totalPaid).stringValue)",
                subtitle: "to partner",
                color: .danger
            )

            StatCard(
                title: "Success Rate",
                value: "\(stats.successPercentage)%",
                subtitle: "last 30 days",
                color: .accent
            )

            StatCard(
                title: "Total Snoozes",
                value: "\(stats.totalSnoozes)",
                subtitle: "all time",
                color: .textSecondary
            )
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let subtitle: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundColor(.textMuted)
                .textCase(.uppercase)

            Text(value)
                .font(.title)
                .fontWeight(.semibold)
                .foregroundColor(color)

            Text(subtitle)
                .font(.caption)
                .foregroundColor(.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

// MARK: - Weekly Trend
struct WeeklyTrendView: View {
    let events: [AlarmEvent]

    private var weeklyData: [(day: String, wokeUp: Bool, snoozed: Bool)] {
        let calendar = Calendar.current
        var data: [(String, Bool, Bool)] = []

        for i in (0..<7).reversed() {
            let date = calendar.date(byAdding: .day, value: -i, to: Date())!
            let dayFormatter = DateFormatter()
            dayFormatter.dateFormat = "EEE"
            let dayName = dayFormatter.string(from: date)

            let event = events.first { calendar.isDate($0.date, inSameDayAs: date) }
            let wokeUp = event?.result == .wokeUp
            let snoozed = event?.result == .snoozed

            data.append((dayName, wokeUp, snoozed))
        }

        return data
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("This Week")
                .font(.headline)
                .foregroundColor(.textPrimary)

            HStack(spacing: 8) {
                ForEach(Array(weeklyData.enumerated()), id: \.offset) { _, item in
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(
                                    item.wokeUp ? Color.success :
                                    item.snoozed ? Color.danger.opacity(0.7) :
                                    Color.surface
                                )
                                .frame(width: 36, height: 36)

                            if item.wokeUp {
                                Image(systemName: "checkmark")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            } else if item.snoozed {
                                Text("$")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundColor(.white)
                            }
                        }

                        Text(item.day)
                            .font(.caption2)
                            .foregroundColor(.textMuted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(20)
        .background(Color.surface)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

#Preview {
    StreakHistoryView()
        .environmentObject(AlarmManager())
}
