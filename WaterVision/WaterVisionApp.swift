//
//  WaterVisionApp.swift
//  Water Vision Pro
//

import SwiftUI

@main
struct WaterVisionApp: App {
    @StateObject private var store = VisionWaterStore()

    var body: some Scene {
        WindowGroup(id: "water-vision-main") {
            WaterVisionView(store: store)
        }
        .defaultSize(width: 560, height: 520)
    }
}
