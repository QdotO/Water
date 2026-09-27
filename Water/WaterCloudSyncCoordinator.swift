//
//  WaterCloudSyncCoordinator.swift
//  Water
//
//  The iPhone remains authoritative. Vision Pro adjustments and history
//  mutations become normal WaterIntake changes here, so history and Watch
//  sync stay intact.
//

import Foundation
import SwiftData

@MainActor
final class WaterCloudSyncCoordinator: NSObject {
    static let shared = WaterCloudSyncCoordinator()

    private var modelContainer: ModelContainer?
    private var changeObserver: NSObjectProtocol?
    private var hasStarted = false
    private var isReconciling = false

    private let processedCommandsKey = "Water.cloud.processedCommandIDs"
    private let defaults = UserDefaults.standard

    private struct HistoryUpdate {
        let intake: WaterIntake
        let amount: Double
        let timestamp: Date
    }

    private override init() {
        super.init()
    }

    func start(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer

        guard !hasStarted else {
            publishSnapshot()
            return
        }

        hasStarted = true
        changeObserver = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: WaterCloudSyncStore.store,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.reconcileIncomingCommands()
            }
        }

        WaterCloudSyncStore.synchronize()
        reconcileIncomingCommands()
    }

    func publishSnapshot() {
        let snapshot = makeSnapshot()
        WaterCloudSyncStore.writeSnapshot(snapshot)
        WaterCloudSyncStore.synchronize()
    }

    private func reconcileIncomingCommands() {
        guard !isReconciling, let modelContainer else { return }

        isReconciling = true
        defer { isReconciling = false }

        let context = modelContainer.mainContext
        var processedIDs = processedCommandIDs()
        var commandIDsToMark: [UUID] = []
        var insertedIntakes: [WaterIntake] = []
        var updatedIntakes: [HistoryUpdate] = []
        var deletedIntakes: [WaterIntake] = []
        var knownIntakes = (try? context.fetch(FetchDescriptor<WaterIntake>())) ?? []
        let startOfDay = Calendar.current.startOfDay(for: .now)

        for command in WaterCloudSyncStore.readCommands() {
            guard !processedIDs.contains(command.id), command.delta.isFinite else { continue }

            guard command.createdAt >= startOfDay else {
                commandIDsToMark.append(command.id)
                continue
            }

            let currentTotal = todayTotal(in: context)
            let nextTotal = WaterCloudSyncProtocol.adjustedTotal(current: currentTotal, delta: command.delta)
            let effectiveDelta = nextTotal - currentTotal

            if abs(effectiveDelta) > 0.001 {
                let intake = WaterIntake(amount: effectiveDelta)
                context.insert(intake)
                insertedIntakes.append(intake)
                knownIntakes.append(intake)
            }

            commandIDsToMark.append(command.id)
        }

        for command in WaterCloudSyncStore.readHistoryCommands() {
            guard !processedIDs.contains(command.id) else { continue }

            switch command.action {
            case .add:
                guard let amount = command.amount,
                      let timestamp = command.timestamp,
                      isValidHistoryAmount(amount) else {
                    commandIDsToMark.append(command.id)
                    continue
                }

                let intake = WaterIntake(amount: amount, timestamp: timestamp)
                context.insert(intake)
                insertedIntakes.append(intake)
                knownIntakes.append(intake)

            case .update:
                guard let amount = command.amount,
                      let timestamp = command.timestamp,
                      isValidHistoryAmount(amount),
                      let intake = knownIntakes.first(where: { matchesHistoryKey(command.entryKey, intake: $0) }) else {
                    commandIDsToMark.append(command.id)
                    continue
                }

                updatedIntakes.append(
                    HistoryUpdate(
                        intake: intake,
                        amount: intake.amount,
                        timestamp: intake.timestamp
                    )
                )
                intake.amount = amount
                intake.timestamp = timestamp

            case .delete:
                guard let index = knownIntakes.firstIndex(where: { matchesHistoryKey(command.entryKey, intake: $0) }) else {
                    commandIDsToMark.append(command.id)
                    continue
                }

                let intake = knownIntakes.remove(at: index)
                context.delete(intake)
                deletedIntakes.append(intake)
            }

            commandIDsToMark.append(command.id)
        }

        let hasHistoryChanges = !insertedIntakes.isEmpty || !updatedIntakes.isEmpty || !deletedIntakes.isEmpty
        if hasHistoryChanges {
            do {
                try context.save()
            } catch {
                insertedIntakes.forEach(context.delete)
                updatedIntakes.forEach {
                    $0.intake.amount = $0.amount
                    $0.intake.timestamp = $0.timestamp
                }
                deletedIntakes.forEach(context.insert)
                return
            }
            WaterWatchConnectivityManager.shared.syncTodayTotal()
        }

        processedIDs.append(contentsOf: commandIDsToMark)
        storeProcessedCommandIDs(processedIDs)
        publishSnapshot()
    }

    private func isValidHistoryAmount(_ amount: Double) -> Bool {
        amount.isFinite && amount > 0 && amount <= 512
    }

    private func historyKey(for intake: WaterIntake) -> String {
        String(describing: intake.persistentModelID)
    }

    private func matchesHistoryKey(_ key: String, intake: WaterIntake) -> Bool {
        key == historyKey(for: intake)
            || key == WaterCloudSyncProtocol.historyEntryKey(amount: intake.amount, timestamp: intake.timestamp)
    }

    private func makeSnapshot() -> WaterCloudSnapshot {
        let context = modelContainer?.mainContext
        let total = context.map { todayTotal(in: $0) } ?? 0
        let goal = context.map { dailyGoal(in: $0) } ?? 64

        return WaterCloudSnapshot(
            todayTotal: total,
            dailyGoal: goal,
            dayKey: WaterCloudSyncProtocol.todayKey,
            historyEntries: context.map { historyEntries(in: $0) } ?? [],
            processedCommandIDs: Array(processedCommandIDs().suffix(WaterCloudSyncStore.maxCommandCount)),
            updatedAt: .now
        )
    }

    private func processedCommandIDs() -> [UUID] {
        (defaults.stringArray(forKey: processedCommandsKey) ?? []).compactMap(UUID.init(uuidString:))
    }

    private func storeProcessedCommandIDs(_ ids: [UUID]) {
        let uniqueIDs = Array(Set(ids)).suffix(WaterCloudSyncStore.maxCommandCount)
        defaults.set(uniqueIDs.map(\.uuidString), forKey: processedCommandsKey)
    }

    private func todayTotal(in context: ModelContext) -> Double {
        let startOfDay = Calendar.current.startOfDay(for: .now)
        let descriptor = FetchDescriptor<WaterIntake>(
            predicate: #Predicate { intake in
                intake.timestamp >= startOfDay
            }
        )

        let intakes = (try? context.fetch(descriptor)) ?? []
        return max(0, intakes.reduce(0) { $0 + $1.amount })
    }

    private func dailyGoal(in context: ModelContext) -> Double {
        let goals = (try? context.fetch(FetchDescriptor<WaterGoal>())) ?? []
        return max(1, goals.first?.dailyGoal ?? 64)
    }

    private func historyEntries(in context: ModelContext) -> [WaterCloudHistoryEntry] {
        let descriptor = FetchDescriptor<WaterIntake>(
            sortBy: [SortDescriptor(\WaterIntake.timestamp, order: .reverse)]
        )

        let intakes = (try? context.fetch(descriptor)) ?? []
        return intakes
            .prefix(WaterCloudSyncStore.maxHistoryEntryCount)
            .filter { $0.amount.isFinite }
            .map {
                WaterCloudHistoryEntry(
                    key: historyKey(for: $0),
                    amount: $0.amount,
                    timestamp: $0.timestamp
                )
            }
    }
}
