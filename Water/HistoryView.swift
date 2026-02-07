//
//  HistoryView.swift
//  Water
//
//  Created by Quincy Obeng on 2/6/26.
//

import SwiftUI
import SwiftData

struct HistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WaterIntake.timestamp, order: .reverse) private var allIntakes: [WaterIntake]
    @Query private var goals: [WaterGoal]

    private var dailyGoal: Double {
        goals.first?.dailyGoal ?? 64
    }

    private var groupedByDay: [(date: Date, intakes: [WaterIntake], total: Double)] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: allIntakes) { intake in
            calendar.startOfDay(for: intake.timestamp)
        }
        return grouped
            .map { (date: $0.key, intakes: $0.value.sorted { $0.timestamp > $1.timestamp }, total: $0.value.reduce(0) { $0 + $1.amount }) }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.14, green: 0.08, blue: 0.82),
                    Color(red: 0.08, green: 0.04, blue: 0.50)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("History")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Spacer()

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white.opacity(0.7))
                            .frame(width: 36, height: 36)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 16)

                // Weekly summary bar chart
                WeeklyChartView(intakes: allIntakes, dailyGoal: dailyGoal)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 20)

                // Day-by-day list
                if groupedByDay.isEmpty {
                    VStack(spacing: 16) {
                        Spacer()
                        Image(systemName: "drop.triangle")
                            .font(.system(size: 48))
                            .foregroundColor(.white.opacity(0.3))
                        Text("No water logged yet")
                            .font(.system(size: 16, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.4))
                        Text("Start tracking your hydration!")
                            .font(.system(size: 14, weight: .regular, design: .rounded))
                            .foregroundColor(.white.opacity(0.3))
                        Spacer()
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(groupedByDay, id: \.date) { day in
                                DayCard(
                                    date: day.date,
                                    intakes: day.intakes,
                                    total: day.total,
                                    goal: dailyGoal,
                                    onDelete: { intake in
                                        withAnimation {
                                            modelContext.delete(intake)
                                        }
                                    }
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 30)
                    }
                }
            }
        }
        .presentationDragIndicator(.visible)
    }
}

// MARK: - Weekly Chart
struct WeeklyChartView: View {
    let intakes: [WaterIntake]
    let dailyGoal: Double

    private var last7Days: [(date: Date, total: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return (0..<7).reversed().map { offset in
            let date = calendar.date(byAdding: .day, value: -offset, to: today)!
            let total = intakes
                .filter { calendar.isDate($0.timestamp, inSameDayAs: date) }
                .reduce(0) { $0 + $1.amount }
            return (date: date, total: total)
        }
    }

    private var maxValue: Double {
        max(last7Days.map(\.total).max() ?? 0, dailyGoal)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("This Week")
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.7))

            HStack(alignment: .bottom, spacing: 8) {
                ForEach(last7Days, id: \.date) { day in
                    VStack(spacing: 6) {
                        ZStack(alignment: .bottom) {
                            // Background bar
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.white.opacity(0.08))
                                .frame(height: 100)

                            // Fill bar
                            RoundedRectangle(cornerRadius: 6)
                                .fill(
                                    LinearGradient(
                                        colors: day.total >= dailyGoal
                                            ? [Color(red: 0.3, green: 0.85, blue: 0.5), Color(red: 0.2, green: 0.7, blue: 0.4)]
                                            : [Color(red: 0.4, green: 0.65, blue: 1.0), Color(red: 0.3, green: 0.5, blue: 0.95)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .frame(height: maxValue > 0 ? CGFloat(day.total / maxValue) * 100 : 0)
                        }

                        // Day label
                        Text(dayLabel(for: day.date))
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            // Goal line label
            HStack {
                Rectangle()
                    .fill(Color.white.opacity(0.2))
                    .frame(height: 1)
                Text("Goal: \(Int(dailyGoal))oz")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.4))
                    .fixedSize()
                Rectangle()
                    .fill(Color.white.opacity(0.2))
                    .frame(height: 1)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.06))
        )
    }

    private func dayLabel(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }
}

// MARK: - Day Card
struct DayCard: View {
    let date: Date
    let intakes: [WaterIntake]
    let total: Double
    let goal: Double
    let onDelete: (WaterIntake) -> Void

    @State private var isExpanded = false

    private var completion: Int {
        guard goal > 0 else { return 0 }
        return min(Int((total / goal) * 100), 100)
    }

    private var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }

    var body: some View {
        VStack(spacing: 0) {
            // Summary row
            Button {
                withAnimation(.spring(response: 0.35)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 14) {
                    // Mini progress ring
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.1), lineWidth: 4)
                        Circle()
                            .trim(from: 0, to: min(total / max(goal, 1), 1.0))
                            .stroke(
                                total >= goal
                                    ? Color(red: 0.3, green: 0.85, blue: 0.5)
                                    : Color(red: 0.4, green: 0.65, blue: 1.0),
                                style: StrokeStyle(lineWidth: 4, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 38, height: 38)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(dateLabel)
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                        Text("\(intakes.count) entries")
                            .font(.system(size: 12, weight: .regular, design: .rounded))
                            .foregroundColor(.white.opacity(0.4))
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 3) {
                        Text("\(Int(total))oz")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("\(completion)%")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(
                                total >= goal
                                    ? Color(red: 0.3, green: 0.85, blue: 0.5)
                                    : .white.opacity(0.5)
                            )
                    }

                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.3))
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)

            // Expanded entries
            if isExpanded {
                Divider()
                    .background(Color.white.opacity(0.08))

                VStack(spacing: 0) {
                    ForEach(intakes) { intake in
                        HStack {
                            Image(systemName: "drop.fill")
                                .font(.system(size: 12))
                                .foregroundColor(Color(red: 0.4, green: 0.65, blue: 1.0))

                            Text("\(Int(intake.amount))oz")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.8))

                            Spacer()

                            Text(intake.timestamp, format: .dateTime.hour().minute())
                                .font(.system(size: 13, weight: .regular, design: .rounded))
                                .foregroundColor(.white.opacity(0.4))

                            Button {
                                onDelete(intake)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 12))
                                    .foregroundColor(.red.opacity(0.6))
                            }
                            .padding(.leading, 8)
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                    }
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 18)
                .fill(Color.white.opacity(isToday ? 0.1 : 0.06))
        )
    }

    private var dateLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }
}

#Preview {
    HistoryView()
        .modelContainer(for: [WaterIntake.self, WaterGoal.self], inMemory: true)
}
