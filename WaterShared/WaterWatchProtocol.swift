//
//  WaterWatchProtocol.swift
//  Water
//
//  Shared message contract for the iPhone app and its watch companion.
//

import Foundation

enum WaterWatchProtocol {
    static let regularGlassOunces = 19.0

    static let requestKey = "request"
    static let actionKey = "action"
    static let deltaKey = "delta"
    static let todayTotalKey = "todayTotal"
    static let dailyGoalKey = "dailyGoal"
    static let reminderCategory = "WATER_REMINDER"
    static let notificationTypeKey = "notificationType"
    static let reminderNotification = "waterReminder"

    static let syncRequest = "sync"
    static let adjustAction = "adjust"

    static func adjustedTotal(current: Double, delta: Double) -> Double {
        max(0, current + delta)
    }
}
