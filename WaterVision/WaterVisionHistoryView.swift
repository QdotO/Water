//
//  WaterVisionHistoryView.swift
//  Water Vision Pro
//

import SwiftUI

struct WaterVisionHistoryView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: VisionWaterStore

    @State private var selectedDay = Calendar.current.startOfDay(for: .now)
    @State private var expandedDays: Set<Date> = []
    @State private var selectedSize: VisionHistoryVesselSize = .regular
    @State private var showingDatePicker = false
    @State private var draftSelectedDay = Date()
    @State private var entryToEdit: WaterCloudHistoryEntry?
    @State private var entryPendingDeletion: WaterCloudHistoryEntry?
    @State private var showingDeleteConfirmation = false

    private var groupedByDay: [(date: Date, entries: [WaterCloudHistoryEntry], total: Double)] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: store.history) { entry in
            calendar.startOfDay(for: entry.timestamp)
        }

        return grouped
            .map { key, entries in
                (
                    date: key,
                    entries: entries.sorted { $0.timestamp > $1.timestamp },
                    total: entries.reduce(0) { $0 + $1.amount }
                )
            }
            .sorted { $0.date > $1.date }
    }

    private var selectedDayTotal: Double {
        let calendar = Calendar.current
        return store.history
            .filter { calendar.isDate($0.timestamp, inSameDayAs: selectedDay) }
            .reduce(0) { $0 + $1.amount }
    }

    private var selectedDayCompletion: Int {
        guard store.dailyGoal > 0 else { return 0 }
        return min(Int((selectedDayTotal / store.dailyGoal) * 100), 100)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.08, green: 0.12, blue: 0.38),
                    Color(red: 0.04, green: 0.08, blue: 0.24)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                header

                ScrollView {
                    VStack(spacing: 18) {
                        VisionWeeklyHistoryChart(
                            entries: store.history,
                            dailyGoal: store.dailyGoal,
                            selectedDate: selectedDay,
                            onSelect: { selectedDay = $0 }
                        )

                        selectedDaySummary
                        addToSelectedDayCard

                        if groupedByDay.isEmpty {
                            emptyState
                        } else {
                            LazyVStack(spacing: 12) {
                                ForEach(groupedByDay, id: \.date) { day in
                                    VisionHistoryDayCard(
                                        date: day.date,
                                        entries: day.entries,
                                        total: day.total,
                                        goal: store.dailyGoal,
                                        isSelected: Calendar.current.isDate(day.date, inSameDayAs: selectedDay),
                                        isExpanded: Binding(
                                            get: { expandedDays.contains(day.date) },
                                            set: { isExpanded in
                                                if isExpanded {
                                                    expandedDays.insert(day.date)
                                                } else {
                                                    expandedDays.remove(day.date)
                                                }
                                            }
                                        ),
                                        onEdit: { entryToEdit = $0 },
                                        onDelete: {
                                            entryPendingDeletion = $0
                                            showingDeleteConfirmation = true
                                        }
                                    )
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 28)
                }
            }
        }
        .frame(minWidth: 640, minHeight: 620)
        .presentationDragIndicator(.visible)
        .sheet(isPresented: $showingDatePicker) {
            VisionHistoryDatePickerSheet(
                selectedDate: $draftSelectedDay,
                onSave: { selectedDay = draftSelectedDay }
            )
            .presentationDetents([.medium, .large])
        }
        .sheet(item: $entryToEdit) { entry in
            VisionHistoryEntryEditorSheet(entry: entry) { amount, timestamp in
                store.updateHistoryEntry(entry, amount: amount, timestamp: timestamp)
            }
            .presentationDetents([.medium, .large])
        }
        .confirmationDialog(
            "Delete this water entry?",
            isPresented: $showingDeleteConfirmation,
            titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive) {
                if let entryPendingDeletion {
                    store.deleteHistoryEntry(entryPendingDeletion)
                }
                entryPendingDeletion = nil
            }
            Button("Cancel", role: .cancel) {
                entryPendingDeletion = nil
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("HISTORY")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .tracking(2.0)
                    .foregroundStyle(.white.opacity(0.58))

                Text("Your hydration over time")
                    .font(.system(size: 27, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }

            Spacer()

            Label(
                store.hasSyncedWithPhone ? "Synced" : "Waiting for iPhone",
                systemImage: store.hasSyncedWithPhone ? "checkmark.icloud.fill" : "icloud"
            )
            .font(.system(size: 13, weight: .semibold, design: .rounded))
            .foregroundStyle(.white.opacity(0.70))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.white.opacity(0.10), in: Capsule())

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white.opacity(0.82))
                    .frame(width: 38, height: 38)
                    .background(.white.opacity(0.12), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close history")
        }
        .padding(.horizontal, 28)
        .padding(.top, 24)
        .padding(.bottom, 18)
    }

    private var selectedDaySummary: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                Text(selectedDayLabel)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                        Text("Synced from your iPhone")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.45))
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 5) {
                Text("\(Int(selectedDayTotal.rounded()))oz")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                Text("\(selectedDayCompletion)% complete")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(selectedDayTotal >= store.dailyGoal ? Color.green.opacity(0.85) : .white.opacity(0.5))
            }
        }
        .padding(18)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        }
    }

    private var addToSelectedDayCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Add to \(selectedDayLabel)")
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)

                    Text("Backfill a missed drink from Vision Pro.")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.42))
                }

                Spacer()

                Button {
                    draftSelectedDay = selectedDay
                    showingDatePicker = true
                } label: {
                    Image(systemName: "calendar")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.84))
                        .frame(width: 34, height: 34)
                        .background(.white.opacity(0.12), in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Choose backfill date")
            }

            HStack(spacing: 8) {
                ForEach(VisionHistoryVesselSize.allCases) { size in
                    Button {
                        selectedSize = size
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: size.icon)
                                .font(.system(size: 17, weight: .semibold))
                            Text("\(Int(size.ounces))oz")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                            Text(size.shortLabel)
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .lineLimit(1)
                        }
                        .foregroundStyle(selectedSize == size ? Color(red: 0.08, green: 0.12, blue: 0.38) : .white.opacity(0.72))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 13)
                                .fill(selectedSize == size ? .white.opacity(0.92) : .white.opacity(0.07))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                store.addHistoryEntry(amount: selectedSize.ounces, timestamp: timestamp(for: selectedDay))
            } label: {
                Text("Add to Selected Day")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(Color(red: 0.08, green: 0.12, blue: 0.38))
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(.white.opacity(0.92), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(18)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(.white.opacity(0.08), lineWidth: 1)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "drop.triangle")
                .font(.system(size: 42))
                .foregroundStyle(.white.opacity(0.28))

            Text("No water logged yet")
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.55))

            Text("Log a glass on your iPhone to see it here.")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.38))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 70)
    }

    private var selectedDayLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(selectedDay) { return "Today" }
        if calendar.isDateInYesterday(selectedDay) { return "Yesterday" }

        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: selectedDay)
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

private struct VisionWeeklyHistoryChart: View {
    let entries: [WaterCloudHistoryEntry]
    let dailyGoal: Double
    let selectedDate: Date
    let onSelect: (Date) -> Void

    private var last7Days: [(date: Date, total: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        return (0..<7).reversed().map { offset in
            let date = calendar.date(byAdding: .day, value: -offset, to: today)!
            let total = entries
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
                .foregroundStyle(.white.opacity(0.72))

            HStack(alignment: .bottom, spacing: 8) {
                ForEach(last7Days, id: \.date) { day in
                    let isSelected = Calendar.current.isDate(day.date, inSameDayAs: selectedDate)
                    let barHeight = maxValue > 0 ? CGFloat(day.total / maxValue) * 100 : 0

                    VStack(spacing: 6) {
                        Button {
                            onSelect(day.date)
                        } label: {
                            ZStack(alignment: .bottom) {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(isSelected ? .white.opacity(0.16) : .white.opacity(0.08))
                                    .frame(height: 100)

                                RoundedRectangle(cornerRadius: 6)
                                    .fill(day.total >= dailyGoal ? Color.green.opacity(0.82) : VisionHistoryTheme.water)
                                    .frame(height: max(barHeight, day.total > 0 ? 4 : 0))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(isSelected ? .white.opacity(0.82) : .clear, lineWidth: 1.5)
                                    }
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(dayAccessibilityLabel(for: day.date, total: day.total, selected: isSelected))

                        Text(dayLabel(for: day.date))
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(isSelected ? .white : .white.opacity(0.5))
                    }
                    .frame(maxWidth: .infinity)
                }
            }

            HStack {
                Rectangle()
                    .fill(.white.opacity(0.18))
                    .frame(height: 1)
                Text("Goal: \(Int(dailyGoal))oz")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.42))
                    .fixedSize()
                Rectangle()
                    .fill(.white.opacity(0.18))
                    .frame(height: 1)
            }
        }
        .padding(20)
        .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 20))
    }

    private func dayLabel(for date: Date) -> String {
        if Calendar.current.isDateInToday(date) { return "Today" }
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

private struct VisionHistoryDayCard: View {
    let date: Date
    let entries: [WaterCloudHistoryEntry]
    let total: Double
    let goal: Double
    let isSelected: Bool
    @Binding var isExpanded: Bool
    let onEdit: (WaterCloudHistoryEntry) -> Void
    let onDelete: (WaterCloudHistoryEntry) -> Void

    private var completion: Int {
        guard goal > 0 else { return 0 }
        return min(Int((total / goal) * 100), 100)
    }

    private var dateLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Today" }
        if calendar.isDateInYesterday(date) { return "Yesterday" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        return formatter.string(from: date)
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.35)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .stroke(.white.opacity(0.10), lineWidth: 4)
                        Circle()
                            .trim(from: 0, to: min(total / max(goal, 1), 1))
                            .stroke(
                                total >= goal ? Color.green.opacity(0.85) : VisionHistoryTheme.water,
                                style: StrokeStyle(lineWidth: 4, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 38, height: 38)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(dateLabel)
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("\(entries.count) entries")
                            .font(.system(size: 12, weight: .regular, design: .rounded))
                            .foregroundStyle(.white.opacity(0.42))
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 3) {
                        Text("\(Int(total.rounded()))oz")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("\(completion)%")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(total >= goal ? Color.green.opacity(0.85) : .white.opacity(0.5))
                    }

                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.32))
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                }
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
            .padding(.vertical, 14)

            if isExpanded {
                Divider()
                    .overlay(.white.opacity(0.08))

                VStack(spacing: 0) {
                    ForEach(entries) { entry in
                        HStack {
                            Image(systemName: "drop.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(VisionHistoryTheme.water)

                            Text("\(Int(entry.amount.rounded()))oz")
                                .font(.system(size: 14, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.84))

                            Spacer()

                            Text(entry.timestamp, format: .dateTime.hour().minute())
                                .font(.system(size: 13, weight: .regular, design: .rounded))
                                .foregroundStyle(.white.opacity(0.42))

                            Button {
                                onEdit(entry)
                            } label: {
                                Image(systemName: "pencil")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(.white.opacity(0.62))
                            }
                            .buttonStyle(.plain)
                            .padding(.leading, 6)
                            .accessibilityLabel("Edit \(Int(entry.amount.rounded())) ounce entry")

                            Button {
                                onDelete(entry)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 12))
                                    .foregroundStyle(.red.opacity(0.70))
                            }
                            .buttonStyle(.plain)
                            .padding(.leading, 8)
                            .accessibilityLabel("Delete \(Int(entry.amount.rounded())) ounce entry")
                        }
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                    }
                }
            }
        }
        .background(.white.opacity(isSelected ? 0.12 : 0.07), in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(isSelected ? .white.opacity(0.24) : .clear, lineWidth: 1.25)
        }
    }
}

private enum VisionHistoryTheme {
    static let water = Color(red: 0.30, green: 0.60, blue: 1.0)
}

private enum VisionHistoryVesselSize: String, CaseIterable, Identifiable {
    case small
    case regular
    case large
    case extraLarge

    var id: String { rawValue }

    var ounces: Double {
        switch self {
        case .small: return 15
        case .regular: return 19
        case .large: return 24
        case .extraLarge: return 32
        }
    }

    var shortLabel: String {
        switch self {
        case .small: return "Small"
        case .regular: return "Regular"
        case .large: return "Large"
        case .extraLarge: return "XL"
        }
    }

    var icon: String {
        switch self {
        case .small, .regular: return "drop.fill"
        case .large, .extraLarge: return "waterbottle.fill"
        }
    }

    init(sizeForAmount amount: Double) {
        self = Self.allCases.min {
            abs($0.ounces - amount) < abs($1.ounces - amount)
        } ?? .regular
    }
}

private struct VisionHistoryDatePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedDate: Date
    let onSave: () -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Choose a Date")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text("Backfill a missed drink on any past day.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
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

private struct VisionHistoryEntryEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let entry: WaterCloudHistoryEntry
    let onSave: (Double, Date) -> Void

    @State private var selectedDate: Date
    @State private var selectedSize: VisionHistoryVesselSize

    init(entry: WaterCloudHistoryEntry, onSave: @escaping (Double, Date) -> Void) {
        self.entry = entry
        self.onSave = onSave
        _selectedDate = State(initialValue: entry.timestamp)
        _selectedSize = State(initialValue: VisionHistoryVesselSize(sizeForAmount: entry.amount))
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Edit Entry")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                    Text("Correct the amount or day for this drink.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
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

                    HStack(spacing: 8) {
                        ForEach(VisionHistoryVesselSize.allCases) { size in
                            Button {
                                selectedSize = size
                            } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: size.icon)
                                        .font(.system(size: 17, weight: .semibold))
                                    Text("\(Int(size.ounces))oz")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(selectedSize == size ? VisionHistoryTheme.water : .secondary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(
                                    RoundedRectangle(cornerRadius: 13)
                                        .fill(selectedSize == size ? VisionHistoryTheme.water.opacity(0.12) : .secondary.opacity(0.08))
                                )
                            }
                            .buttonStyle(.plain)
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
                        onSave(selectedSize.ounces, selectedDate)
                        dismiss()
                    }
                }
            }
        }
    }
}
