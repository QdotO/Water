//
//  WaterSiriIntents.swift
//  Water
//
//  Siri and Shortcuts actions for logging water intake.
//

import AppIntents
import Foundation
import SwiftData

struct LogWaterIntakeIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Water"
    static let description = IntentDescription(
        "Record the glass or bottle of water you drank and hear your total for today."
    )

    @Parameter(
        title: "Glass or bottle",
        description: "The size of the glass or bottle of water you drank",
        default: SiriWaterVessel.regularGlass,
        requestValueDialog: "Was it a regular glass, a small glass, a large bottle, or a huge bottle?"
    )
    var vessel: SiriWaterVessel

    static var parameterSummary: some ParameterSummary {
        Summary("Log \(\.$vessel)")
    }

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let amountInOunces = vessel.ounces
        let container = WaterDataStore.shared
        WaterWatchConnectivityManager.shared.start(modelContainer: container)
        WaterCloudSyncCoordinator.shared.start(modelContainer: container)

        let context = container.mainContext
        let startOfDay = Calendar.current.startOfDay(for: .now)
        let todayDescriptor = FetchDescriptor<WaterIntake>(
            predicate: #Predicate { intake in
                intake.timestamp >= startOfDay
            }
        )

        let currentTotal: Double
        do {
            let todayIntakes = try context.fetch(todayDescriptor)
            currentTotal = todayIntakes.reduce(0) { $0 + $1.amount }
        } catch {
            throw WaterIntakeIntentError.couldNotReadToday
        }

        context.insert(WaterIntake(amount: amountInOunces))
        do {
            try context.save()
        } catch {
            throw WaterIntakeIntentError.couldNotSave
        }

        WaterWatchConnectivityManager.shared.syncTodayTotal()
        WaterCloudSyncCoordinator.shared.publishSnapshot()

        let totalToday = currentTotal + amountInOunces
        let loggedText = amountInOunces.formatted(.number.precision(.fractionLength(0)))
        let totalText = totalToday.formatted(.number.precision(.fractionLength(0...1)))
        return .result(
            dialog: "Logged \(loggedText) ounces. You're at \(totalText) ounces today."
        )
    }
}

enum SiriWaterVessel: String, AppEnum {
    case regularGlass
    case smallGlass
    case largeBottle
    case hugeBottle

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: "Water vessel")

    static var caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .regularGlass: DisplayRepresentation(
            title: "a glass of water",
            subtitle: "19 ounces",
            synonyms: ["glass", "glass of water", "regular glass", "regular glass of water", "19 ounce glass", "19 oz glass"]
        ),
        .smallGlass: DisplayRepresentation(
            title: "a small glass of water",
            subtitle: "15 ounces",
            synonyms: ["small glass", "small glass of water", "15 ounce glass", "15 oz glass"]
        ),
        .largeBottle: DisplayRepresentation(
            title: "a large bottle of water",
            subtitle: "24 ounces",
            synonyms: ["large bottle", "large bottle of water", "24 ounce bottle", "24 oz bottle"]
        ),
        .hugeBottle: DisplayRepresentation(
            title: "a huge bottle of water",
            subtitle: "32 ounces",
            synonyms: ["huge bottle", "huge bottle of water", "32 ounce bottle", "32 oz bottle", "giant bottle"]
        )
    ]

    var ounces: Double {
        switch self {
        case .regularGlass: 19
        case .smallGlass: 15
        case .largeBottle: 24
        case .hugeBottle: 32
        }
    }
}

struct WaterAppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogWaterIntakeIntent(),
            phrases: [
                "I just drank \(\.$vessel) in \(.applicationName)",
                "Log \(\.$vessel) with \(.applicationName)",
                "Log water in \(.applicationName)"
            ],
            shortTitle: "Log Water",
            systemImageName: "drop.fill"
        )
    }
}

private enum WaterIntakeIntentError: LocalizedError {
    case couldNotReadToday
    case couldNotSave

    var errorDescription: String? {
        switch self {
        case .couldNotReadToday:
            "I couldn't read today's water total, so I didn't log the drink."
        case .couldNotSave:
            "I couldn't save that water entry. Please try again."
        }
    }
}
