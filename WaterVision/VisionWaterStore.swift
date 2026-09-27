//
//  VisionWaterStore.swift
//  Water Vision Pro
//
//  Shows the iPhone's shared iCloud state and sends Vision Pro adjustments
//  back to the iPhone, where they become WaterIntake history records.
//

import Combine
import Foundation

@MainActor
final class VisionWaterStore: ObservableObject {
    static let regularGlassOunces = WaterWatchProtocol.regularGlassOunces

    @Published private(set) var todayTotal: Double
    @Published private(set) var dailyGoal: Double
    @Published private(set) var history: [WaterCloudHistoryEntry]
    @Published private(set) var syncStatus: String = "Waiting for iPhone"
    @Published private(set) var hasSyncedWithPhone = false

    private let defaults = UserDefaults.standard
    private let cloudSync = WaterVisionCloudSync()

    private let totalKey = "WaterVision.todayTotal"
    private let dayKey = "WaterVision.todayKey"
    private let goalKey = "WaterVision.dailyGoal"
    private let historyKey = "WaterVision.history"
    private let pendingCommandsKey = "WaterVision.pendingCommands"
    private let pendingHistoryCommandsKey = "WaterVision.pendingHistoryCommands"

    private var authoritativeTotal: Double
    private var authoritativeHistory: [WaterCloudHistoryEntry]
    private var pendingCommands: [WaterCloudAdjustmentCommand]
    private var pendingHistoryCommands: [WaterCloudHistoryCommand]

    init() {
        let isCurrentDay = UserDefaults.standard.string(forKey: dayKey) == WaterCloudSyncProtocol.todayKey
        let loadedTotal = isCurrentDay ? max(0, UserDefaults.standard.double(forKey: totalKey)) : 0
        let loadedGoal = isCurrentDay ? UserDefaults.standard.double(forKey: goalKey) : 64

        todayTotal = loadedTotal
        dailyGoal = loadedGoal > 0 ? loadedGoal : 64
        let loadedHistory = Self.loadHistory(from: UserDefaults.standard, key: historyKey)
        history = loadedHistory
        authoritativeTotal = loadedTotal
        authoritativeHistory = loadedHistory
        pendingCommands = isCurrentDay
            ? Self.loadPendingCommands(from: UserDefaults.standard, key: pendingCommandsKey)
            : []
        pendingHistoryCommands = Self.loadPendingHistoryCommands(
            from: UserDefaults.standard,
            key: pendingHistoryCommandsKey
        )

        cloudSync.onSnapshot = { [weak self] snapshot in
            self?.apply(snapshot)
        }

        if !isCurrentDay {
            persist()
        }
    }

    var completionPercent: Int {
        guard dailyGoal > 0 else { return 0 }
        return min(Int((todayTotal / dailyGoal) * 100), 100)
    }

    var fillFraction: Double {
        guard dailyGoal > 0 else { return 0 }
        return min(max(todayTotal / dailyGoal, 0), 1)
    }

    func start() {
        guard !hasSyncedWithPhone else { return }
        syncStatus = "Syncing with iPhone"
        cloudSync.start()
    }

    func addGlass() {
        adjust(by: Self.regularGlassOunces)
    }

    func removeGlass() {
        adjust(by: -Self.regularGlassOunces)
    }

    func addHistoryEntry(amount: Double, timestamp: Date) {
        guard isValidHistoryAmount(amount) else { return }
        let entryKey = WaterCloudSyncProtocol.historyEntryKey(amount: amount, timestamp: timestamp)
        submitHistoryCommand(
            WaterCloudHistoryCommand(
                action: .add,
                entryKey: entryKey,
                amount: amount,
                timestamp: timestamp
            )
        )
    }

    func updateHistoryEntry(_ entry: WaterCloudHistoryEntry, amount: Double, timestamp: Date) {
        guard isValidHistoryAmount(amount) else { return }
        submitHistoryCommand(
            WaterCloudHistoryCommand(
                action: .update,
                entryKey: entry.key,
                amount: amount,
                timestamp: timestamp
            )
        )
    }

    func deleteHistoryEntry(_ entry: WaterCloudHistoryEntry) {
        submitHistoryCommand(
            WaterCloudHistoryCommand(
                action: .delete,
                entryKey: entry.key
            )
        )
    }

    private func adjust(by delta: Double) {
        guard hasSyncedWithPhone else {
            syncStatus = "Open Water on iPhone to sync"
            return
        }

        let currentTotal = displayedTotal
        let nextTotal = WaterCloudSyncProtocol.adjustedTotal(current: currentTotal, delta: delta)
        let effectiveDelta = nextTotal - currentTotal
        guard abs(effectiveDelta) > 0.001 else { return }

        let command = WaterCloudAdjustmentCommand(delta: effectiveDelta)
        pendingCommands.append(command)
        todayTotal = nextTotal
        syncStatus = "Saving to iPhone"
        persist()
        cloudSync.send(command)
    }

    private func submitHistoryCommand(_ command: WaterCloudHistoryCommand) {
        guard hasSyncedWithPhone else {
            syncStatus = "Open Water on iPhone to sync"
            return
        }

        pendingHistoryCommands.append(command)
        history = displayedHistory
        todayTotal = displayedTotal
        syncStatus = "Saving history to iPhone"
        persist()
        cloudSync.send(command)
    }

    private func apply(_ snapshot: WaterCloudSnapshot) {
        authoritativeTotal = snapshot.dayKey == WaterCloudSyncProtocol.todayKey
            ? max(0, snapshot.todayTotal)
            : 0

        if snapshot.dailyGoal.isFinite, snapshot.dailyGoal > 0 {
            dailyGoal = snapshot.dailyGoal
        }

        authoritativeHistory = snapshot.historyEntries.sorted { $0.timestamp > $1.timestamp }
        history = authoritativeHistory

        let processedIDs = Set(snapshot.processedCommandIDs)
        let startOfDay = Calendar.current.startOfDay(for: .now)
        pendingCommands.removeAll {
            processedIDs.contains($0.id) || $0.createdAt < startOfDay
        }
        pendingHistoryCommands.removeAll { processedIDs.contains($0.id) }
        history = displayedHistory
        todayTotal = displayedTotal
        hasSyncedWithPhone = true
        syncStatus = pendingCommands.isEmpty && pendingHistoryCommands.isEmpty
            ? "Synced with iPhone"
            : "Saving to iPhone"
        persist()
    }

    private var displayedTotal: Double {
        var total = pendingCommands.reduce(authoritativeTotal) { total, command in
            WaterCloudSyncProtocol.adjustedTotal(current: total, delta: command.delta)
        }

        var entries = authoritativeHistory
        for command in pendingHistoryCommands {
            let before = totalForToday(entries)
            entries = WaterCloudSyncProtocol.applying(command, to: entries)
            let after = totalForToday(entries)
            total += after - before
        }

        return max(0, total)
    }

    private var displayedHistory: [WaterCloudHistoryEntry] {
        pendingHistoryCommands.reduce(authoritativeHistory) { entries, command in
            WaterCloudSyncProtocol.applying(command, to: entries)
        }
    }

    private func totalForToday(_ entries: [WaterCloudHistoryEntry]) -> Double {
        entries
            .filter { Calendar.current.isDateInToday($0.timestamp) }
            .reduce(0) { $0 + $1.amount }
    }

    private func isValidHistoryAmount(_ amount: Double) -> Bool {
        amount.isFinite && amount > 0 && amount <= 512
    }

    private func persist() {
        defaults.set(todayTotal, forKey: totalKey)
        defaults.set(WaterCloudSyncProtocol.todayKey, forKey: dayKey)
        defaults.set(dailyGoal, forKey: goalKey)

        if let data = try? JSONEncoder().encode(history),
           let value = String(data: data, encoding: .utf8) {
            defaults.set(value, forKey: historyKey)
        }

        if let data = try? JSONEncoder().encode(pendingCommands),
           let value = String(data: data, encoding: .utf8) {
            defaults.set(value, forKey: pendingCommandsKey)
        }

        if let data = try? JSONEncoder().encode(pendingHistoryCommands),
           let value = String(data: data, encoding: .utf8) {
            defaults.set(value, forKey: pendingHistoryCommandsKey)
        }
    }

    private static func loadPendingCommands(from defaults: UserDefaults, key: String) -> [WaterCloudAdjustmentCommand] {
        guard let value = defaults.string(forKey: key),
              let data = value.data(using: .utf8),
              let commands = try? JSONDecoder().decode([WaterCloudAdjustmentCommand].self, from: data) else {
            return []
        }

        return commands
    }

    private static func loadPendingHistoryCommands(
        from defaults: UserDefaults,
        key: String
    ) -> [WaterCloudHistoryCommand] {
        guard let value = defaults.string(forKey: key),
              let data = value.data(using: .utf8),
              let commands = try? JSONDecoder().decode([WaterCloudHistoryCommand].self, from: data) else {
            return []
        }

        return commands
    }

    private static func loadHistory(from defaults: UserDefaults, key: String) -> [WaterCloudHistoryEntry] {
        guard let value = defaults.string(forKey: key),
              let data = value.data(using: .utf8),
              let entries = try? JSONDecoder().decode([WaterCloudHistoryEntry].self, from: data) else {
            return []
        }

        return entries.sorted { $0.timestamp > $1.timestamp }
    }
}
