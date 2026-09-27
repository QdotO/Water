//
//  WaterApp.swift
//  Water
//
//  Created by Quincy Obeng on 2/6/26.
//

import SwiftUI
import SwiftData
import AppIntents

@main
struct WaterApp: App {
    private static var isTideGlassPrototype: Bool {
        WaterDataStore.isTideGlassPrototype
    }

    private static var isUITesting: Bool {
        WaterDataStore.isUITesting
    }

    var sharedModelContainer: ModelContainer = WaterDataStore.shared

    init() {
        WaterAppShortcuts.updateAppShortcutParameters()
        guard !Self.isTideGlassPrototype, !Self.isUITesting else { return }
        // Register notification categories and refresh existing reminders at launch.
        _ = NotificationManager.shared
        WaterWatchConnectivityManager.shared.start(modelContainer: sharedModelContainer)
        WaterCloudSyncCoordinator.shared.start(modelContainer: sharedModelContainer)
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if Self.isTideGlassPrototype {
                TideGlassPrototypeView()
            } else {
                WaterHomeView()
            }
            #else
            WaterHomeView()
            #endif
        }
        .modelContainer(sharedModelContainer)
    }
}


@MainActor
enum WaterDataStore {
    static var isUITesting: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("--water-ui-test")
        #else
        false
        #endif
    }

    static var isTideGlassPrototype: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("--tide-glass-prototype")
        #else
        false
        #endif
    }

    static let shared: ModelContainer = {
        let schema = Schema([
            WaterIntake.self,
            WaterGoal.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema, isStoredInMemoryOnly: isTideGlassPrototype || isUITesting
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
}
