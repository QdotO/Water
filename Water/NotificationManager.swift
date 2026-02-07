//
//  NotificationManager.swift
//  Water
//
//  Created by Quincy Obeng on 2/6/26.
//

import Foundation
import UserNotifications

@Observable
final class NotificationManager {
    static let shared = NotificationManager()

    var isAuthorized = false

    // Reminder states
    var morningEnabled: Bool {
        didSet { UserDefaults.standard.set(morningEnabled, forKey: "morningEnabled"); scheduleAll() }
    }
    var middayEnabled: Bool {
        didSet { UserDefaults.standard.set(middayEnabled, forKey: "middayEnabled"); scheduleAll() }
    }
    var eveningEnabled: Bool {
        didSet { UserDefaults.standard.set(eveningEnabled, forKey: "eveningEnabled"); scheduleAll() }
    }

    // Reminder times
    var morningTime: Date {
        didSet { UserDefaults.standard.set(morningTime.timeIntervalSince1970, forKey: "morningTime"); scheduleAll() }
    }
    var middayTime: Date {
        didSet { UserDefaults.standard.set(middayTime.timeIntervalSince1970, forKey: "middayTime"); scheduleAll() }
    }
    var eveningTime: Date {
        didSet { UserDefaults.standard.set(eveningTime.timeIntervalSince1970, forKey: "eveningTime"); scheduleAll() }
    }

    private let center = UNUserNotificationCenter.current()

    private init() {
        // Load saved states
        morningEnabled = UserDefaults.standard.bool(forKey: "morningEnabled")
        middayEnabled = UserDefaults.standard.bool(forKey: "middayEnabled")
        eveningEnabled = UserDefaults.standard.bool(forKey: "eveningEnabled")

        // Load saved times or use defaults
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        if let saved = UserDefaults.standard.object(forKey: "morningTime") as? Double {
            morningTime = Date(timeIntervalSince1970: saved)
        } else {
            morningTime = calendar.date(bySettingHour: 8, minute: 0, second: 0, of: today)!
        }

        if let saved = UserDefaults.standard.object(forKey: "middayTime") as? Double {
            middayTime = Date(timeIntervalSince1970: saved)
        } else {
            middayTime = calendar.date(bySettingHour: 12, minute: 30, second: 0, of: today)!
        }

        if let saved = UserDefaults.standard.object(forKey: "eveningTime") as? Double {
            eveningTime = Date(timeIntervalSince1970: saved)
        } else {
            eveningTime = calendar.date(bySettingHour: 17, minute: 0, second: 0, of: today)!
        }

        checkAuthorization()
    }

    func requestPermission() {
        center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
            DispatchQueue.main.async {
                self.isAuthorized = granted
                if granted {
                    self.scheduleAll()
                }
            }
        }
    }

    func checkAuthorization() {
        center.getNotificationSettings { settings in
            DispatchQueue.main.async {
                self.isAuthorized = settings.authorizationStatus == .authorized
            }
        }
    }

    func scheduleAll() {
        // Clear all existing
        center.removeAllPendingNotificationRequests()

        guard isAuthorized else { return }

        if morningEnabled {
            scheduleReminder(
                id: "morning",
                time: morningTime,
                title: "Good Morning! 💧",
                body: "Start your day right — time for a glass of water."
            )
        }

        if middayEnabled {
            scheduleReminder(
                id: "midday",
                time: middayTime,
                title: "Midday Check-in 💧",
                body: "How's your hydration? Take a moment to drink some water."
            )
        }

        if eveningEnabled {
            scheduleReminder(
                id: "evening",
                time: eveningTime,
                title: "Afternoon Reminder 💧",
                body: "Don't forget to hydrate before the day winds down."
            )
        }
    }

    private func scheduleReminder(id: String, time: Date, title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.interruptionLevel = .timeSensitive

        let calendar = Calendar.current
        let components = calendar.dateComponents([.hour, .minute], from: time)

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: id, content: content, trigger: trigger)

        center.add(request)
    }
}
