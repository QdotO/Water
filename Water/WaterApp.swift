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
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            WaterIntake.self,
            WaterGoal.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            WaterTrackingView()
        }
        .modelContainer(sharedModelContainer)
    }
}
