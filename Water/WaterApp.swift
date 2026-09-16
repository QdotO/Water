//
//  WaterApp.swift
//  Water
//
//  Created by Quincy Obeng on 2/6/26.
//

import SwiftUI
import SwiftData

@main
struct WaterApp: App {
    private static var isTideGlassPrototype: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("--tide-glass-prototype")
        #else
        false
        #endif
    }

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            WaterIntake.self,
            WaterGoal.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema, isStoredInMemoryOnly: isTideGlassPrototype
        )

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if Self.isTideGlassPrototype {
                TideGlassPrototypeView()
            } else {
                WaterTrackingView()
            }
            #else
            WaterTrackingView()
            #endif
        }
        .modelContainer(sharedModelContainer)
    }
}
