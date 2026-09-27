//
//  WaterCloudSyncProtocol.swift
//  Water
//
//  Small, account-scoped payloads shared by the iPhone and Vision Pro.
//

import Foundation

enum WaterCloudSyncProtocol {}

struct WaterCloudSnapshot: Codable, Equatable {
    let todayTotal: Double
    let dailyGoal: Double
    let dayKey: String
    let historyEntries: [WaterCloudHistoryEntry]
    let processedCommandIDs: [UUID]
    let updatedAt: Date

    init(
        todayTotal: Double,
        dailyGoal: Double,
        dayKey: String,
        historyEntries: [WaterCloudHistoryEntry] = [],
        processedCommandIDs: [UUID] = [],
        updatedAt: Date = .now
    ) {
        self.todayTotal = todayTotal
        self.dailyGoal = dailyGoal
        self.dayKey = dayKey
        self.historyEntries = historyEntries
        self.processedCommandIDs = processedCommandIDs
        self.updatedAt = updatedAt
    }

    private enum CodingKeys: String, CodingKey {
        case todayTotal
        case dailyGoal
        case dayKey
        case historyEntries
        case processedCommandIDs
        case updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        todayTotal = try container.decode(Double.self, forKey: .todayTotal)
        dailyGoal = try container.decode(Double.self, forKey: .dailyGoal)
        dayKey = try container.decode(String.self, forKey: .dayKey)
        historyEntries = try container.decodeIfPresent([WaterCloudHistoryEntry].self, forKey: .historyEntries) ?? []
        processedCommandIDs = try container.decodeIfPresent([UUID].self, forKey: .processedCommandIDs) ?? []
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? .now
    }
}

struct WaterCloudHistoryEntry: Codable, Equatable, Identifiable {
    let key: String
    let amount: Double
    let timestamp: Date

    var id: String { key }
}

struct WaterCloudAdjustmentCommand: Codable, Equatable, Identifiable {
    let id: UUID
    let delta: Double
    let createdAt: Date

    init(id: UUID = UUID(), delta: Double, createdAt: Date = .now) {
        self.id = id
        self.delta = delta
        self.createdAt = createdAt
    }
}

enum WaterCloudHistoryAction: String, Codable {
    case add
    case update
    case delete
}

struct WaterCloudHistoryCommand: Codable, Equatable, Identifiable {
    let id: UUID
    let action: WaterCloudHistoryAction
    let entryKey: String
    let amount: Double?
    let timestamp: Date?
    let createdAt: Date

    init(
        id: UUID = UUID(),
        action: WaterCloudHistoryAction,
        entryKey: String,
        amount: Double? = nil,
        timestamp: Date? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.action = action
        self.entryKey = entryKey
        self.amount = amount
        self.timestamp = timestamp
        self.createdAt = createdAt
    }
}

enum WaterCloudSyncStore {
    static let snapshotKey = "Water.cloud.snapshot.v1"
    static let commandsKey = "Water.cloud.commands.v1"
    static let historyCommandsKey = "Water.cloud.historyCommands.v1"
    static let maxCommandCount = 128
    static let maxHistoryCommandCount = 128
    static let maxHistoryEntryCount = 2_048

    static var store: NSUbiquitousKeyValueStore { .default }

    static func readSnapshot() -> WaterCloudSnapshot? {
        guard let value = store.string(forKey: snapshotKey),
              let data = value.data(using: .utf8) else {
            return nil
        }

        return try? JSONDecoder().decode(WaterCloudSnapshot.self, from: data)
    }

    static func writeSnapshot(_ snapshot: WaterCloudSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot),
              let value = String(data: data, encoding: .utf8) else {
            return
        }

        store.set(value, forKey: snapshotKey)
    }

    static func readCommands() -> [WaterCloudAdjustmentCommand] {
        guard let value = store.string(forKey: commandsKey),
              let data = value.data(using: .utf8),
              let commands = try? JSONDecoder().decode([WaterCloudAdjustmentCommand].self, from: data) else {
            return []
        }

        return Array(commands.suffix(maxCommandCount))
    }

    static func appendCommand(_ command: WaterCloudAdjustmentCommand) {
        var commands = readCommands()
        guard !commands.contains(where: { $0.id == command.id }) else { return }

        commands.append(command)
        commands = Array(commands.suffix(maxCommandCount))

        guard let data = try? JSONEncoder().encode(commands),
              let value = String(data: data, encoding: .utf8) else {
            return
        }

        store.set(value, forKey: commandsKey)
    }

    static func readHistoryCommands() -> [WaterCloudHistoryCommand] {
        guard let value = store.string(forKey: historyCommandsKey),
              let data = value.data(using: .utf8),
              let commands = try? JSONDecoder().decode([WaterCloudHistoryCommand].self, from: data) else {
            return []
        }

        return Array(commands.suffix(maxHistoryCommandCount))
    }

    static func appendHistoryCommand(_ command: WaterCloudHistoryCommand) {
        var commands = readHistoryCommands()
        guard !commands.contains(where: { $0.id == command.id }) else { return }

        commands.append(command)
        commands = Array(commands.suffix(maxHistoryCommandCount))

        guard let data = try? JSONEncoder().encode(commands),
              let value = String(data: data, encoding: .utf8) else {
            return
        }

        store.set(value, forKey: historyCommandsKey)
    }

    @discardableResult
    static func synchronize() -> Bool {
        store.synchronize()
    }
}

extension WaterCloudSyncProtocol {
    static func adjustedTotal(current: Double, delta: Double) -> Double {
        max(0, current + delta)
    }

    static func historyEntryKey(amount: Double, timestamp: Date) -> String {
        let timestampMillis = Int64((timestamp.timeIntervalSince1970 * 1_000).rounded())
        let amountCents = Int64((amount * 100).rounded())
        return "\(timestampMillis)-\(amountCents)"
    }

    static func applying(
        _ command: WaterCloudHistoryCommand,
        to entries: [WaterCloudHistoryEntry]
    ) -> [WaterCloudHistoryEntry] {
        switch command.action {
        case .add:
            guard let amount = command.amount,
                  let timestamp = command.timestamp,
                  amount.isFinite,
                  amount > 0 else {
                return entries
            }

            let key = command.entryKey.isEmpty
                ? historyEntryKey(amount: amount, timestamp: timestamp)
                : command.entryKey
            var updated = entries.filter { $0.key != key }
            updated.append(WaterCloudHistoryEntry(key: key, amount: amount, timestamp: timestamp))
            return updated.sorted { $0.timestamp > $1.timestamp }

        case .update:
            guard let amount = command.amount,
                  let timestamp = command.timestamp,
                  amount.isFinite,
                  amount > 0,
                  let index = entries.firstIndex(where: { $0.key == command.entryKey }) else {
                return entries
            }

            // Keep the target key stable while the command is pending. This
            // lets a second Vision edit target the same record before the
            // iPhone publishes the next authoritative snapshot.
            let key = command.entryKey
            var updated = entries
            updated.remove(at: index)
            updated.append(WaterCloudHistoryEntry(key: key, amount: amount, timestamp: timestamp))
            return updated.sorted { $0.timestamp > $1.timestamp }

        case .delete:
            return entries.filter { $0.key != command.entryKey }
        }
    }

    static var todayKey: String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        return "\(components.year ?? 0)-\(components.month ?? 0)-\(components.day ?? 0)"
    }
}
