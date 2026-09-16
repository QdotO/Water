//
//  TideGlassScene.swift
//  Water
//

import Foundation
import SwiftUI

enum TideGuideMode: String, CaseIterable, Identifiable {
    case hidden = "Hidden"
    case soft = "Soft"
    case clear = "Clear"

    var id: String { rawValue }
}

struct TideGlassScene: View {
    var remainingFraction: Double
    var goal: Double
    var guideMode: TideGuideMode
    var motionPaused = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State private var simulator = FluidSimulator()
    @State private var accumulatedAnimationTime: TimeInterval = 0
    @State private var activeAnimationStart: Date?

    private var normalizedFraction: CGFloat {
        CGFloat(min(max(remainingFraction, 0), 1))
    }

    private var motionIsActive: Bool {
        scenePhase == .active && !reduceMotion && !motionPaused
    }

    private var sceneAnimationIsActive: Bool {
        motionIsActive && normalizedFraction > 0.001
    }

    var body: some View {
        TimelineView(
            .animation(
                minimumInterval: 1.0 / 30.0,
                paused: !sceneAnimationIsActive
            )
        ) { context in
            let _ = tickSimulatorIfNeeded(at: context.date)

            TideGlassRenderer(
                remainingFraction: normalizedFraction,
                goal: max(goal, 0),
                guideMode: guideMode,
                time: animationTime(at: context.date),
                surfaceOffsets: simulator.surfaceOffsets
            )
            .animation(
                (reduceMotion || motionPaused) ? nil : .smooth(duration: 0.85),
                value: normalizedFraction
            )
        }
        .onAppear(perform: updateSimulatorState)
        .onDisappear {
            pauseAnimation()
        }
        .onChange(of: scenePhase) { _, _ in
            updateSimulatorState()
        }
        .onChange(of: reduceMotion) { _, _ in
            updateSimulatorState()
        }
        .onChange(of: motionPaused) { _, _ in
            updateSimulatorState()
        }
        .onChange(of: normalizedFraction) { _, _ in
            updateSimulatorState()
        }
        .accessibilityHidden(true)
    }

    private func tickSimulatorIfNeeded(at date: Date) {
        guard sceneAnimationIsActive else { return }
        simulator.tick(at: date)
    }

    private func animationTime(at date: Date) -> TimeInterval {
        guard sceneAnimationIsActive, let activeAnimationStart else {
            return accumulatedAnimationTime
        }
        return accumulatedAnimationTime + date.timeIntervalSince(activeAnimationStart)
    }

    private func updateSimulatorState() {
        if sceneAnimationIsActive {
            if activeAnimationStart == nil {
                activeAnimationStart = .now
            }
            simulator.start()
        } else {
            pauseAnimation()
        }
    }

    private func pauseAnimation() {
        if let activeAnimationStart {
            accumulatedAnimationTime += Date.now.timeIntervalSince(activeAnimationStart)
            self.activeAnimationStart = nil
        }
        simulator.stop()
    }
}

private struct TideGlassRenderer: View, Animatable {
    var remainingFraction: CGFloat
    let goal: Double
    let guideMode: TideGuideMode
    let time: TimeInterval
    let surfaceOffsets: [CGFloat]

    var animatableData: CGFloat {
        get { remainingFraction }
        set { remainingFraction = newValue }
    }

    var body: some View {
        GeometryReader { proxy in
            let metrics = TideGlassMetrics(
                size: proxy.size,
                remainingFraction: remainingFraction
            )
            let tilt = TideSurfaceMotion.tilt(from: surfaceOffsets)

            ZStack {
                // Light transmitted through the foot pools on the surface below it.
                Ellipse()
                    .fill(.black.opacity(0.45))
                    .frame(width: metrics.glassRect.width * 1.04, height: 16)
                    .blur(radius: 6)
                    .position(x: metrics.glassRect.midX, y: metrics.glassRect.maxY - 6)
                Ellipse()
                    .fill(RadialGradient(
                        colors: [Color(red: 0.17, green: 0.67, blue: 1).opacity(metrics.isComplete ? 0.06 : 0.38), .clear],
                        center: .center, startRadius: 1, endRadius: metrics.glassRect.width * 0.58
                    ))
                    .frame(width: metrics.glassRect.width * 1.28, height: 28)
                    .blur(radius: 6)
                    .position(x: metrics.glassRect.midX - 10, y: metrics.glassRect.maxY - 6)
                    .blendMode(.screen)
                TideBackdrop(
                    waterY: metrics.surfaceY,
                    isComplete: metrics.isComplete
                )

                TideLevelGuide(
                    metrics: metrics,
                    fraction: remainingFraction,
                    goal: goal,
                    mode: guideMode
                )

                TideGlassVessel(
                    size: metrics.glassRect.size,
                    fraction: remainingFraction,
                    time: time,
                    surfaceTilt: tilt,
                    isComplete: metrics.isComplete
                )
                .frame(
                    width: metrics.glassRect.width,
                    height: metrics.glassRect.height
                )
                .position(
                    x: metrics.glassRect.midX,
                    y: metrics.glassRect.midY
                )
            }
            .clipped()
        }
    }
}

private struct TideGlassMetrics {
    let size: CGSize
    let remainingFraction: CGFloat
    let glassRect: CGRect
    let liquidTopY: CGFloat
    let liquidBottomY: CGFloat
    let surfaceY: CGFloat

    init(size: CGSize, remainingFraction: CGFloat) {
        self.size = size
        self.remainingFraction = min(max(remainingFraction, 0), 1)

        let horizontalAllowance = max(size.width - 116, size.width * 0.58)
        let widthFromHeight = size.height * 0.70
        let glassWidth = max(132, min(horizontalAllowance, widthFromHeight))
        let proposedHeight = glassWidth * 1.16
        let glassHeight = max(172, min(size.height * 0.86, proposedHeight))
        let glassX = (size.width - glassWidth) / 2
        let glassY = (size.height - glassHeight) / 2

        glassRect = CGRect(
            x: glassX,
            y: glassY,
            width: glassWidth,
            height: glassHeight
        )

        liquidTopY = glassY + glassHeight * 0.103
        liquidBottomY = glassY + glassHeight * 0.851
        let liquidRange = liquidBottomY - liquidTopY
        surfaceY = liquidBottomY - liquidRange * self.remainingFraction
    }

    var isComplete: Bool {
        remainingFraction <= 0.001
    }
}

private enum TideSurfaceMotion {
    static func tilt(from offsets: [CGFloat]) -> Angle {
        guard let left = offsets.first, let right = offsets.last else {
            return .zero
        }

        let difference = min(max(right - left, -8), 8)
        return .degrees(Double(difference) * 0.22)
    }

}

private struct TideBackdrop: View {
    let waterY: CGFloat
    let isComplete: Bool

    var body: some View {
        GeometryReader { proxy in
            let glowCenterY = waterY / max(proxy.size.height, 1)

            ZStack {
                RadialGradient(
                    colors: [
                        Color.cyan.opacity(isComplete ? 0.05 : 0.18),
                        Color.cyan.opacity(0.025),
                        Color.clear
                    ],
                    center: UnitPoint(x: 0.5, y: glowCenterY),
                    startRadius: 2,
                    endRadius: min(proxy.size.width, proxy.size.height) * 0.48
                )

                if isComplete {
                    RadialGradient(
                        colors: [
                            Color(red: 1.0, green: 0.73, blue: 0.36).opacity(0.08),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 0,
                        endRadius: min(proxy.size.width, proxy.size.height) * 0.48
                    )
                }
            }
        }
    }
}

private struct TideLevelGuide: View {
    let metrics: TideGlassMetrics
    let fraction: CGFloat
    let goal: Double
    let mode: TideGuideMode

    var body: some View {
        if mode != .hidden {
            ZStack {
                guideLine

                if mode == .clear {
                    guideLabels
                }
            }
        }
    }

    private var guideLine: some View {
        let left = max(10, metrics.glassRect.minX - 48)
        let right = min(metrics.size.width - 10, metrics.glassRect.maxX + 48)
        let leftEnd = metrics.glassRect.minX - 7
        let rightStart = metrics.glassRect.maxX + 7
        let leftWidth = max(leftEnd - left, 1)
        let rightWidth = max(right - rightStart, 1)
        let opacity = mode == .soft ? 0.28 : 0.46

        return ZStack {
            guideSegment(width: leftWidth, opacity: opacity)
                .position(x: left + leftWidth / 2, y: metrics.surfaceY)

            guideSegment(width: rightWidth, opacity: opacity)
                .position(x: rightStart + rightWidth / 2, y: metrics.surfaceY)
        }
    }

    private func guideSegment(width: CGFloat, opacity: Double) -> some View {
        Capsule()
            .fill(Color.cyan.opacity(opacity))
            .frame(width: width, height: mode == .soft ? 3 : 1)
            .blur(radius: mode == .soft ? 5 : 0)
    }

    private var guideLabels: some View {
        let percent = Int((fraction * 100).rounded())
        let ounces = goal * Double(fraction)
        let labelY = min(max(metrics.surfaceY - 17, 16), metrics.size.height - 16)
        let leftX = max(28, metrics.glassRect.minX / 2)
        let rightX = min(
            metrics.size.width - 34,
            (metrics.glassRect.maxX + metrics.size.width) / 2
        )

        return ZStack {
            TideGuideLabel(text: "\(percent)%")
                .position(x: leftX, y: labelY)

            TideGuideLabel(text: formattedOunces(ounces))
                .position(x: rightX, y: labelY)
        }
    }

    private func formattedOunces(_ ounces: Double) -> String {
        let rounded = ounces.rounded()
        if abs(ounces - rounded) < 0.05 {
            return "\(Int(rounded)) oz"
        }
        return String(format: "%.1f oz", ounces)
    }
}

private struct TideGuideLabel: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(Color.white.opacity(0.74))
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(.ultraThinMaterial.opacity(0.34), in: Capsule())
            .overlay {
                Capsule()
                    .stroke(Color.cyan.opacity(0.18), lineWidth: 0.5)
            }
    }
}

private struct TideGlassVessel: View {
    let size: CGSize
    let fraction: CGFloat
    let time: TimeInterval
    let surfaceTilt: Angle
    let isComplete: Bool

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.white)
                .colorEffect(ShaderLibrary.tideGlassOptics(
                    .float2(Float(size.width), Float(size.height)),
                    .float(Float(time)), .float(Float(fraction)),
                    .float(Float(surfaceTilt.degrees / 1.76))
                ))
            if isComplete {
                Image(systemName: "checkmark")
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(Color(red: 1, green: 0.86, blue: 0.59))
                    .shadow(color: .orange.opacity(0.4), radius: 12)
                    .transition(.opacity)
            }
        }
    }
}
