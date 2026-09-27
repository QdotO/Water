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
    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    @State private var selectedSize: VesselSize = .regular
    @State private var showingDatePicker = false
    @State private var draftSelectedDay = Date()
    @State private var intakeToEdit: WaterIntake?

    private var dailyGoal: Double {
        goals.first?.dailyGoal ?? 64
    }

    private var selectedDayTotal: Double {
        let calendar = Calendar.current
        return allIntakes
            .filter { calendar.isDate($0.timestamp, inSameDayAs: selectedDay) }
            .reduce(0) { $0 + $1.amount }
    }

    private var selectedDayCompletion: Int {
        guard dailyGoal > 0 else { return 0 }
        return min(Int((selectedDayTotal / dailyGoal) * 100), 100)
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
                    WaterTheme.olive,
                    WaterTheme.oliveDeep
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
                WeeklyChartView(
                    intakes: allIntakes,
                    dailyGoal: dailyGoal,
                    selectedDate: selectedDay,
                    onSelect: { selectedDay = $0 }
                )
                    .padding(.horizontal, 24)
                    .padding(.bottom, 20)

                selectedDayCard
                    .padding(.horizontal, 24)
                    .padding(.bottom, 18)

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
                                    isSelected: Calendar.current.isDate(day.date, inSameDayAs: selectedDay),
                                    onEdit: { intake in
                                        intakeToEdit = intake
                                    },
                                    onDelete: { intake in
                                        withAnimation {
                                            modelContext.delete(intake)
                                        }
                                        try? modelContext.save()
                                        WaterCloudSyncCoordinator.shared.publishSnapshot()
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
        .tint(WaterTheme.gold)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showingDatePicker) {
            HistoryDatePickerSheet(
                selectedDate: $draftSelectedDay,
                onSave: {
                    selectedDay = draftSelectedDay
                }
            )
            .presentationDetents([.medium, .large])
        }
        .sheet(item: $intakeToEdit) { intake in
            HistoryEntryEditorSheet(intake: intake) {
                try? modelContext.save()
                WaterCloudSyncCoordinator.shared.publishSnapshot()
            }
                .presentationDetents([.medium, .large])
        }
    }

    private var selectedDayCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Add to \(selectedDayLabel)")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)

                    Text("Tap a bar in the chart above to backfill another day.")
                        .font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                }

                Spacer()

                Button {
                    draftSelectedDay = selectedDay
                    showingDatePicker = true
                } label: {
                    Image(systemName: "calendar")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                        .frame(width: 32, height: 32)
                        .background(Color.white.opacity(0.12))
                        .clipShape(Circle())
                }

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(Int(selectedDayTotal))oz")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("\(selectedDayCompletion)% complete")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.5))
                }
            }

            HStack(spacing: 10) {
                ForEach(VesselSize.allCases) { size in
                    VesselButton(size: size, isSelected: selectedSize == size) {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                            selectedSize = size
                        }
                        UISelectionFeedbackGenerator().selectionChanged()
                    }
                }
            }

            Button {
                addWater(to: selectedDay)
            } label: {
                Text("Add to Selected Day")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundColor(WaterTheme.oliveDeep)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(Capsule().fill(WaterTheme.goldLight))
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private var selectedDayLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(selectedDay) { return "Today" }
        if calendar.isDateInYesterday(selectedDay) { return "Yesterday" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: selectedDay)
    }

    private func addWater(to day: Date) {
        let intake = WaterIntake(amount: selectedSize.ounces, timestamp: timestamp(for: day))
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            modelContext.insert(intake)
        }

        try? modelContext.save()
        WaterCloudSyncCoordinator.shared.publishSnapshot()

        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    private func timestamp(for day: Date) -> Date {
        let calendar = Calendar.current
        let nowComponents = calendar.dateComponents([.hour, .minute, .second], from: .now)
        let dayComponents = calendar.dateComponents([.year, .month, .day], from: day)

        var components = DateComponents()
        components.calendar = calendar
        components.timeZone = calendar.timeZone
        components.year = dayComponents.year
        components.month = dayComponents.month
        components.day = dayComponents.day
        components.hour = nowComponents.hour
        components.minute = nowComponents.minute
        components.second = nowComponents.second

        return calendar.date(from: components) ?? day
    }
}

struct HistoryDatePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedDate: Date
    let onSave: () -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Choose a Date")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text("Backfill any past day and treat it like today.")
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundColor(.secondary)
                }

                DatePicker(
                    "Date",
                    selection: $selectedDate,
                    in: ...Date.now,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)

                Spacer()
            }
            .padding(20)
            .navigationTitle("")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onSave()
                        dismiss()
                    }
                }
            }
        }
    }
}

struct HistoryEntryEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    let intake: WaterIntake
    let onSave: () -> Void

    @State private var selectedDate: Date
    @State private var selectedSize: VesselSize

    init(intake: WaterIntake, onSave: @escaping () -> Void = {}) {
        self.intake = intake
        self.onSave = onSave
        _selectedDate = State(initialValue: intake.timestamp)
        _selectedSize = State(initialValue: VesselSize(sizeForAmount: intake.amount))
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Edit Entry")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text("Change when this water was logged.")
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .foregroundColor(.secondary)
                }

                DatePicker(
                    "Date",
                    selection: $selectedDate,
                    in: ...Date.now,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Amount")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))

                    HStack(spacing: 10) {
                        ForEach(VesselSize.allCases) { size in
                            VesselButton(size: size, isSelected: selectedSize == size) {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                                    selectedSize = size
                                }
                            }
                        }
                    }
                }

                Spacer()
            }
            .padding(20)
            .navigationTitle("")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        intake.amount = selectedSize.ounces
                        intake.timestamp = selectedDate
                        onSave()
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Weekly Chart
struct WeeklyChartView: View {
    let intakes: [WaterIntake]
    let dailyGoal: Double
    let selectedDate: Date
    let onSelect: (Date) -> Void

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
                    let isSelected = Calendar.current.isDate(day.date, inSameDayAs: selectedDate)
                    VStack(spacing: 6) {
                        Button {
                            onSelect(day.date)
                        } label: {
                            ZStack(alignment: .bottom) {
                                // Background bar
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(isSelected ? Color.white.opacity(0.16) : Color.white.opacity(0.08))
                                    .frame(height: 100)

                                // Fill bar
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(
                                        LinearGradient(
                                            colors: day.total >= dailyGoal
                                                ? [WaterTheme.goldLight, WaterTheme.gold]
                                                : [WaterTheme.goldLight, WaterTheme.gold],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(height: maxValue > 0 ? CGFloat(day.total / maxValue) * 100 : 0)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(isSelected ? Color.white.opacity(0.8) : Color.clear, lineWidth: 1.5)
                                    )
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(dayAccessibilityLabel(for: day.date, total: day.total, selected: isSelected))

                        // Day label
                        Text(dayLabel(for: day.date))
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(isSelected ? .white : .white.opacity(0.5))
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

    private func dayAccessibilityLabel(for date: Date, total: Double, selected: Bool) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return "\(formatter.string(from: date)), \(Int(total)) ounces\(selected ? ", selected" : "")"
    }
}

// MARK: - Day Card
struct DayCard: View {
    let date: Date
    let intakes: [WaterIntake]
    let total: Double
    let goal: Double
    let isSelected: Bool
    let onEdit: (WaterIntake) -> Void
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
                                    ? WaterTheme.goldLight
                                    : WaterTheme.goldLight,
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
                                    ? WaterTheme.goldLight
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
                                .foregroundColor(WaterTheme.goldLight)

                            Text("\(Int(intake.amount))oz")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.8))

                            Spacer()

                            Text(intake.timestamp, format: .dateTime.hour().minute())
                                .font(.system(size: 13, weight: .regular, design: .rounded))
                                .foregroundColor(.white.opacity(0.4))

                            Button {
                                onEdit(intake)
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(.white.opacity(0.6))
                            }
                            .padding(.leading, 6)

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
                .fill(Color.white.opacity(isSelected ? 0.12 : isToday ? 0.1 : 0.06))
                .overlay(
                    RoundedRectangle(cornerRadius: 18)
                        .stroke(isSelected ? Color.white.opacity(0.25) : Color.clear, lineWidth: 1.25)
                )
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

private extension VesselSize {
    init(sizeForAmount amount: Double) {
        let closest = VesselSize.allCases.min(by: {
            abs($0.ounces - amount) < abs($1.ounces - amount)
        }) ?? .regular
        self = closest
    }
}

#Preview {
    HistoryView()
        .modelContainer(for: [WaterIntake.self, WaterGoal.self], inMemory: true)
}
