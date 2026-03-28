//
//  MotionManager.swift
//  Water
//
//  Created by Quincy Obeng on 3/28/26.
//

import CoreMotion

// MARK: - Damped harmonic oscillator for a single standing-wave mode

private struct WaveMode {
    var amplitude: Double = 0
    var velocity: Double = 0
    let omega: Double       // natural angular frequency
    let damping: Double     // viscous damping coefficient
    let coupling: Double    // how strongly device tilt excites this mode
}

/// Simulates realistic 1D water sloshing using standing-wave modal analysis
/// driven by real device motion (gyroscope + accelerometer).
///
/// The water surface is decomposed into standing wave modes whose natural
/// frequencies approximate the shallow water equation for a rectangular
/// container. Each mode is a damped harmonic oscillator driven by the
/// lateral component of gravity sensed by CoreMotion.
final class FluidSimulator {
    private let cm = CMMotionManager()

    // Standing wave modes (1st through 4th harmonic)
    private var modes: [WaveMode]

    // Tilt spring — the quasi-static lean of the water surface.
    // Modeled as an overdamped spring that tracks device tilt with lag.
    private var tiltAngle: Double = 0
    private var tiltVelocity: Double = 0

    // Raw sensor input, smoothed
    private var gravityX: Double = 0
    private var prevGravityX: Double = 0
    private var userAccelX: Double = 0

    private var lastTickDate: Date?

    // Splash impulse pending
    private var pendingSplash: Double = 0

    /// Pre-computed surface offsets updated each tick (normalized x = i/count).
    private(set) var surfaceOffsets: [CGFloat]

    private let surfaceResolution = 60

    init() {
        // Mode n has frequency ∝ sqrt(n), damping ∝ n (higher modes die faster),
        // coupling ∝ 1/n for odd n (even modes aren't excited by uniform tilt).
        modes = [
            WaveMode(omega: 5.0,  damping: 2.0,  coupling: 1.0),
            WaveMode(omega: 8.5,  damping: 4.5,  coupling: 0.0),   // even — not tilt-driven
            WaveMode(omega: 11.5, damping: 7.0,  coupling: 0.33),
            WaveMode(omega: 14.0, damping: 10.0, coupling: 0.0),   // even
        ]
        surfaceOffsets = Array(repeating: 0, count: surfaceResolution + 1)
    }

    func start() {
        guard cm.isDeviceMotionAvailable, !cm.isDeviceMotionActive else { return }
        cm.deviceMotionUpdateInterval = 1.0 / 60.0
        cm.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let motion else { return }
            self.readSensors(motion)
        }
    }

    func stop() {
        cm.stopDeviceMotionUpdates()
        tiltAngle = 0
        tiltVelocity = 0
        gravityX = 0
        for i in modes.indices { modes[i].amplitude = 0; modes[i].velocity = 0 }
        surfaceOffsets = Array(repeating: 0, count: surfaceResolution + 1)
    }

    func addSplash(strength: Double) {
        pendingSplash += strength
    }

    /// Advance the physics simulation. Call once per frame from TimelineView.
    func tick(at date: Date) {
        let dt: Double
        if let last = lastTickDate {
            dt = min(date.timeIntervalSince(last), 1.0 / 30.0) // cap at ~30fps step
        } else {
            dt = 1.0 / 60.0
        }
        lastTickDate = date

        // --- Tilt spring (overdamped, tracks gravity) ---
        let tiltOmega = 3.5
        let tiltDamping = 5.0
        let targetTilt = gravityX * 30.0  // max ~30pt offset at full tilt
        let tiltForce = (targetTilt - tiltAngle) * tiltOmega * tiltOmega
        let tiltDamp = -tiltVelocity * tiltDamping
        tiltVelocity += (tiltForce + tiltDamp) * dt
        tiltAngle += tiltVelocity * dt

        // --- Compute lateral acceleration driving the sloshing ---
        // Rate of change of tilt creates an effective lateral force.
        let tiltAccel = (gravityX - prevGravityX) * 60.0  // ≈ d(gravity.x)/dt
        prevGravityX = gravityX

        // User acceleration (shake/jolt) lateral component
        let lateralForce = tiltAccel * 40.0 + userAccelX * 20.0

        // --- Distribute splash impulse across odd modes ---
        if pendingSplash > 0 {
            for i in modes.indices {
                let n = i + 1
                if n % 2 == 1 { // odd modes
                    modes[i].velocity += pendingSplash * 30.0 / Double(n)
                }
            }
            pendingSplash = 0
        }

        // --- Step each wave mode (Störmer–Verlet with damping) ---
        for i in modes.indices {
            let mode = modes[i]
            let driving = lateralForce * mode.coupling
            let springForce = -mode.omega * mode.omega * mode.amplitude
            let dampForce = -mode.damping * mode.velocity
            let accel = springForce + dampForce + driving
            modes[i].velocity += accel * dt
            modes[i].amplitude += modes[i].velocity * dt

            // Clamp to prevent divergence
            modes[i].amplitude = max(-20, min(20, modes[i].amplitude))
        }

        // --- Build surface offset array ---
        for step in 0...surfaceResolution {
            let x = Double(step) / Double(surfaceResolution)

            // Standing wave contribution: Σ a_n * sin(n * π * x)
            var h: Double = 0
            for i in modes.indices {
                let n = Double(i + 1)
                h += modes[i].amplitude * sin(n * .pi * x)
            }

            // Tilt (linear slope)
            h += tiltAngle * (0.5 - x)

            surfaceOffsets[step] = CGFloat(h)
        }
    }

    // MARK: - Sensor reading

    private func readSensors(_ motion: CMDeviceMotion) {
        // Smooth gravity with a light filter to avoid noise
        gravityX = gravityX * 0.7 + motion.gravity.x * 0.3

        // User acceleration for jolts (heavier smoothing)
        userAccelX = userAccelX * 0.5 + motion.userAcceleration.x * 0.5
    }
}

