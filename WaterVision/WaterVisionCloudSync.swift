//
//  WaterVisionCloudSync.swift
//  Water Vision Pro
//
//  Uses the user's private iCloud key-value store; no nearby device accepts
//  unsolicited connections and no intake data is exposed on the local network.
//

import Foundation

@MainActor
final class WaterVisionCloudSync: NSObject {
    var onSnapshot: ((WaterCloudSnapshot) -> Void)?

    private var changeObserver: NSObjectProtocol?
    private var hasStarted = false

    func start() {
        guard !hasStarted else { return }
        hasStarted = true

        changeObserver = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: WaterCloudSyncStore.store,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.deliverCurrentSnapshot()
            }
        }

        WaterCloudSyncStore.synchronize()
        deliverCurrentSnapshot()
    }

    func send(_ command: WaterCloudAdjustmentCommand) {
        WaterCloudSyncStore.appendCommand(command)
        WaterCloudSyncStore.synchronize()
    }

    func send(_ command: WaterCloudHistoryCommand) {
        WaterCloudSyncStore.appendHistoryCommand(command)
        WaterCloudSyncStore.synchronize()
    }

    private func deliverCurrentSnapshot() {
        guard let snapshot = WaterCloudSyncStore.readSnapshot() else { return }
        onSnapshot?(snapshot)
    }
}
