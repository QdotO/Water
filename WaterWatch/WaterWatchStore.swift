//
//  WaterWatchStore.swift
//  Water Watch App
//

import Combine
import Foundation
import WatchConnectivity

final class WaterWatchStore: NSObject, ObservableObject {
    @Published private(set) var todayTotal: Double = 0
    @Published private(set) var dailyGoal: Double = 64
    @Published private(set) var draftDelta: Double = 0
    @Published private(set) var isWaitingForPhone = false
    @Published private(set) var hasSyncedWithPhone = false

    private let session: WCSession?
    private let defaults = UserDefaults.standard
    private var hasStarted = false
    private var pendingDelta = 0.0

    private enum DefaultsKey {
        static let total = "WaterWatch.todayTotal"
        static let day = "WaterWatch.todayKey"
        static let goal = "WaterWatch.dailyGoal"
    }

    override init() {
        session = WCSession.isSupported() ? WCSession.default : nil
        super.init()
        loadPersistedTotal()
    }

    func start() {
        guard !hasStarted else {
            requestSync()
            return
        }

        hasStarted = true
        loadPersistedTotal()

        guard let session else {
            isWaitingForPhone = true
            return
        }

        session.delegate = self
        if session.activationState == .notActivated {
            session.activate()
        } else {
            requestSync()
        }
    }

    func addGlass() {
        adjustDraft(by: WaterWatchProtocol.regularGlassOunces)
    }

    func removeGlass() {
        adjustDraft(by: -WaterWatchProtocol.regularGlassOunces)
    }

    func handleReminderOpened() {
        start()
    }

    func commitDraft() {
        let delta = draftDelta
        guard abs(delta) > 0.001 else { return }
        draftDelta = 0
        commit(delta: delta)
    }

    var previewTotal: Double {
        WaterWatchProtocol.adjustedTotal(current: todayTotal, delta: draftDelta)
    }

    var hasPendingChanges: Bool {
        abs(draftDelta) > 0.001
    }

    var completionPercent: Int {
        guard dailyGoal > 0 else { return 0 }
        return min(Int((previewTotal / dailyGoal) * 100), 100)
    }

    var pendingChangeDescription: String {
        let amount = Int(abs(draftDelta).rounded())
        return draftDelta >= 0 ? "+\(amount) oz pending" : "−\(amount) oz pending"
    }

    var submitTitle: String {
        guard hasPendingChanges else {
            return "Add \(Int(WaterWatchProtocol.regularGlassOunces)) oz"
        }

        let amount = Int(abs(draftDelta).rounded())
        return draftDelta > 0 ? "Add \(amount) oz" : "Remove \(amount) oz"
    }

    var statusText: String {
        if hasPendingChanges { return "Adjust, then tap Add" }
        if isWaitingForPhone { return "Waiting to sync" }
        if hasSyncedWithPhone { return "Saved to iPhone" }
        return "Connecting to iPhone"
    }

    private func adjustDraft(by delta: Double) {
        let nextTotal = WaterWatchProtocol.adjustedTotal(current: previewTotal, delta: delta)
        guard abs(nextTotal - previewTotal) > 0.001 else { return }
        draftDelta = nextTotal - todayTotal
    }

    private func commit(delta: Double) {
        let nextTotal = WaterWatchProtocol.adjustedTotal(current: todayTotal, delta: delta)
        let effectiveDelta = nextTotal - todayTotal
        guard abs(effectiveDelta) > 0.001 else { return }

        todayTotal = nextTotal
        persistTotal()

        guard let session else {
            isWaitingForPhone = true
            return
        }

        isWaitingForPhone = true
        let message: [String: Any] = [
            WaterWatchProtocol.actionKey: WaterWatchProtocol.adjustAction,
            WaterWatchProtocol.deltaKey: effectiveDelta
        ]

        guard session.activationState == .activated else {
            pendingDelta += effectiveDelta
            return
        }

        if session.isReachable {
            session.sendMessage(
                message,
                replyHandler: { [weak self] response in
                    guard let total = response[WaterWatchProtocol.todayTotalKey] as? Double else { return }
                    let goal = response[WaterWatchProtocol.dailyGoalKey] as? Double
                    DispatchQueue.main.async {
                        self?.applyRemoteSnapshot(total: total, goal: goal)
                    }
                },
                errorHandler: { [weak self] _ in
                    DispatchQueue.main.async {
                        self?.queue(message)
                    }
                }
            )
        } else {
            queue(message)
        }
    }

    private func queue(_ message: [String: Any]) {
        session?.transferUserInfo(message)
    }

    private func requestSync() {
        guard let session,
              session.activationState == .activated,
              session.isReachable else {
            return
        }

        session.sendMessage(
            [WaterWatchProtocol.requestKey: WaterWatchProtocol.syncRequest],
            replyHandler: { [weak self] response in
                guard let total = response[WaterWatchProtocol.todayTotalKey] as? Double else { return }
                DispatchQueue.main.async {
                    guard let self else { return }
                    let queuedDelta = self.pendingDelta
                    self.pendingDelta = 0
                    let goal = response[WaterWatchProtocol.dailyGoalKey] as? Double
                    self.applyRemoteSnapshot(total: total, goal: goal)
                    if abs(queuedDelta) > 0.001 {
                        self.commit(delta: queuedDelta)
                    }
                }
            },
            errorHandler: { [weak self] _ in
                DispatchQueue.main.async {
                    self?.isWaitingForPhone = true
                }
            }
        )
    }

    private func applyRemoteTotal(_ total: Double) {
        applyRemoteSnapshot(total: total, goal: nil)
    }

    private func applyRemoteSnapshot(total: Double, goal: Double?) {
        if let goal, goal.isFinite, goal > 0 {
            dailyGoal = goal
        }

        guard pendingDelta == 0 else {
            hasSyncedWithPhone = true
            persistTotal()
            return
        }

        let currentDraft = draftDelta
        todayTotal = max(0, total)
        let preview = WaterWatchProtocol.adjustedTotal(current: todayTotal, delta: currentDraft)
        draftDelta = preview - todayTotal
        hasSyncedWithPhone = true
        persistTotal()
        if !hasPendingChanges {
            isWaitingForPhone = false
        }
    }

    private func loadPersistedTotal() {
        if defaults.string(forKey: DefaultsKey.day) == todayKey {
            todayTotal = max(0, defaults.double(forKey: DefaultsKey.total))
            let storedGoal = defaults.double(forKey: DefaultsKey.goal)
            dailyGoal = storedGoal > 0 ? storedGoal : 64
        } else {
            todayTotal = 0
            dailyGoal = 64
            persistTotal()
        }
    }

    private func persistTotal() {
        defaults.set(todayTotal, forKey: DefaultsKey.total)
        defaults.set(todayKey, forKey: DefaultsKey.day)
        defaults.set(dailyGoal, forKey: DefaultsKey.goal)
    }

    private var todayKey: String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        return "\(components.year ?? 0)-\(components.month ?? 0)-\(components.day ?? 0)"
    }
}

extension WaterWatchStore: WCSessionDelegate {
    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        DispatchQueue.main.async { [weak self] in
            self?.requestSync()
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        DispatchQueue.main.async { [weak self] in
            guard let total = applicationContext[WaterWatchProtocol.todayTotalKey] as? Double else { return }
            let goal = applicationContext[WaterWatchProtocol.dailyGoalKey] as? Double
            self?.applyRemoteSnapshot(total: total, goal: goal)
        }
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        DispatchQueue.main.async { [weak self] in
            guard let total = message[WaterWatchProtocol.todayTotalKey] as? Double else { return }
            let goal = message[WaterWatchProtocol.dailyGoalKey] as? Double
            self?.applyRemoteSnapshot(total: total, goal: goal)
        }
    }

#if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
#endif
}
