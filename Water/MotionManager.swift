//
//  MotionManager.swift
//  Water
//
//  Created by Quincy Obeng on 3/28/26.
//

import CoreMotion

/// Provides smoothed device tilt and jolt data from CoreMotion sensors.
final class MotionManager {
    private let cm = CMMotionManager()

    /// Smoothed left/right tilt from gravity (-1…1 in portrait).
    private(set) var tilt: Double = 0

    /// Amplitude from acceleration jolts, exponentially dampened.
    private(set) var joltAmplitude: Double = 0

    func start() {
        guard cm.isDeviceMotionAvailable, !cm.isDeviceMotionActive else { return }
        cm.deviceMotionUpdateInterval = 1.0 / 60.0
        cm.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            self.update(with: motion)
        }
    }

    func stop() {
        cm.stopDeviceMotionUpdates()
        tilt = 0
        joltAmplitude = 0
    }

    private func update(with motion: CMDeviceMotion) {
        // Low-pass filter on gravity.x for smooth tilt
        tilt = tilt * 0.85 + motion.gravity.x * 0.15

        // Detect jolts from user acceleration magnitude
        let a = motion.userAcceleration
        let jolt = sqrt(a.x * a.x + a.y * a.y)

        if jolt > 0.1 {
            joltAmplitude = min(joltAmplitude + jolt * 6, 10)
        }

        // Exponential decay
        joltAmplitude *= 0.94
        if joltAmplitude < 0.2 { joltAmplitude = 0 }
    }
}
