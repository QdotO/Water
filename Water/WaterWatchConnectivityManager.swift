//
//  WaterWatchConnectivityManager.swift
//  Water
//
//  Connects the iPhone app to the Water watch companion.
//

import Foundation
import SwiftData
import WatchConnectivity

@MainActor
final class WaterWatchConnectivityManager: NSObject {
    static let shared = WaterWatchConnectivityManager()

    private var modelContainer: ModelContainer?
    private var hasStarted = false

    private var session: WCSession? {
        WCSession.isSupported() ? WCSession.default : nil
    }

    private override init() {
        super.init()
    }

    func start(modelContainer: ModelContainer) {
        self.modelContainer = modelContainer

        guard let session else { return }

        if !hasStarted {
            hasStarted = true
            session.delegate = self
            session.activate()
        }

        if session.activationState == .activated {
            syncTodayTotal()
        }
    }

    func syncTodayTotal() {
        guard let modelContainer else { return }
        let total = todayTotal(in: modelContainer.mainContext)
        sendTodayTotal(total)
    }

    func sendTodayTotal(_ total: Double) {
        guard let session, session.activationState == .activated else { return }

        let goal = modelContainer.map { dailyGoal(in: $0.mainContext) } ?? 64

        do {
            try session.updateApplicationContext([
                WaterWatchProtocol.todayTotalKey: total,
                WaterWatchProtocol.dailyGoalKey: goal
            ])
        } catch {
            // The watch can request the same value again when it becomes reachable.
        }
    }

    private func handle(message: [String: Any]) -> Double {
        guard let modelContainer else { return 0 }

        let context = modelContainer.mainContext
        let currentTotal = todayTotal(in: context)

        if let request = message[WaterWatchProtocol.requestKey] as? String,
           request == WaterWatchProtocol.syncRequest {
            sendTodayTotal(currentTotal)
            return currentTotal
        }

        guard let action = message[WaterWatchProtocol.actionKey] as? String,
              action == WaterWatchProtocol.adjustAction,
              let delta = message[WaterWatchProtocol.deltaKey] as? Double,
              delta.isFinite else {
            return currentTotal
        }

        let nextTotal = WaterWatchProtocol.adjustedTotal(current: currentTotal, delta: delta)
        let effectiveDelta = nextTotal - currentTotal

        if abs(effectiveDelta) > 0.001 {
            context.insert(WaterIntake(amount: effectiveDelta))
            try? context.save()
        }

        sendTodayTotal(nextTotal)
        return nextTotal
    }

    private func todayTotal(in context: ModelContext) -> Double {
        let startOfDay = Calendar.current.startOfDay(for: .now)
        let descriptor = FetchDescriptor<WaterIntake>(
            predicate: #Predicate { intake in
                intake.timestamp >= startOfDay
            }
        )

        let intakes = (try? context.fetch(descriptor)) ?? []
        return intakes.reduce(0) { $0 + $1.amount }
    }

    private func dailyGoal(in context: ModelContext) -> Double {
        let goals = (try? context.fetch(FetchDescriptor<WaterGoal>())) ?? []
        return max(1, goals.first?.dailyGoal ?? 64)
    }
}

extension WaterWatchConnectivityManager: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        Task { @MainActor [weak self] in
            self?.syncTodayTotal()
        }
    }

#if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
#endif

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor [weak self] in
            _ = self?.handle(message: message)
        }
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        Task { @MainActor [weak self] in
            guard let self else {
                replyHandler([:])
                return
            }

            let total = self.handle(message: message)
            let goal = self.modelContainer.map { self.dailyGoal(in: $0.mainContext) } ?? 64
            replyHandler([
                WaterWatchProtocol.todayTotalKey: total,
                WaterWatchProtocol.dailyGoalKey: goal
            ])
        }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        Task { @MainActor [weak self] in
            _ = self?.handle(message: userInfo)
        }
    }
}
