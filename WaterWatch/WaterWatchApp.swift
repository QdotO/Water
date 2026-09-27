//
//  WaterWatchApp.swift
//  Water Watch App
//

import SwiftUI
import UserNotifications

@main
struct WaterWatchApp: App {
    @StateObject private var store = WaterWatchStore()

    init() {
        WaterWatchNotificationCoordinator.shared.configure()
    }

    var body: some Scene {
        WindowGroup {
            WaterWatchView(store: store)
                .onReceive(NotificationCenter.default.publisher(for: .waterReminderOpened)) { _ in
                    store.handleReminderOpened()
                }
        }
    }
}

private final class WaterWatchNotificationCoordinator: NSObject, UNUserNotificationCenterDelegate {
    static let shared = WaterWatchNotificationCoordinator()

    private override init() {
        super.init()
    }

    func configure() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self

        let reminderCategory = UNNotificationCategory(
            identifier: WaterWatchProtocol.reminderCategory,
            actions: [],
            intentIdentifiers: [],
            options: []
        )
        center.setNotificationCategories([reminderCategory])
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        guard response.notification.request.content.categoryIdentifier == WaterWatchProtocol.reminderCategory,
              response.actionIdentifier == UNNotificationDefaultActionIdentifier else {
            completionHandler()
            return
        }

        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .waterReminderOpened, object: nil)
        }
        completionHandler()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        guard notification.request.content.categoryIdentifier == WaterWatchProtocol.reminderCategory else {
            completionHandler([])
            return
        }

        completionHandler([.banner, .sound])
    }
}

private extension Notification.Name {
    static let waterReminderOpened = Notification.Name("WaterReminderOpened")
}
