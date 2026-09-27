//
//  WaterSpatialView.swift
//  Water Vision Pro
//

import RealityKit
import SwiftUI
import UIKit

struct WaterSpatialView: View {
    @ObservedObject var store: VisionWaterStore
    let onClose: () -> Void

    @State private var scene = WaterSpatialScene()
    @State private var showingHistory = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.02, green: 0.05, blue: 0.16),
                    Color(red: 0.04, green: 0.14, blue: 0.34),
                    Color(red: 0.05, green: 0.30, blue: 0.48)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                RealityView { content in
                    scene.build()
                    content.add(scene.root)
                } update: { _ in
                    scene.update(fillFraction: store.fillFraction, at: timeline.date)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding(18)
            }

            VStack(spacing: 0) {
                topBar
                Spacer()
                readout
                Spacer()
                controls
            }
            .padding(30)
        }
        .frame(minWidth: 720, minHeight: 620)
        .accessibilityElement(children: .contain)
        .sheet(isPresented: $showingHistory) {
            WaterVisionHistoryView(store: store)
        }
    }

    private var topBar: some View {
        HStack(spacing: 14) {
            Button(action: onClose) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                    .frame(width: 42, height: 42)
            }
            .buttonStyle(.bordered)
            .tint(.white.opacity(0.75))
            .accessibilityLabel("Back to dashboard")

            VStack(alignment: .leading, spacing: 3) {
                Text("SPATIAL HYDRATION")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .tracking(2.0)
                    .foregroundStyle(.white.opacity(0.62))

                Text("Your water, in volume")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }

            Spacer()

            HStack(spacing: 8) {
                Button {
                    showingHistory = true
                } label: {
                    Label("History", systemImage: "clock.arrow.circlepath")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.86))
                }
                .buttonStyle(.bordered)
                .tint(.white.opacity(0.18))
                .accessibilityHint("Shows synced hydration history")

                Label(store.syncStatus, systemImage: store.hasSyncedWithPhone ? "checkmark.icloud.fill" : "icloud")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.70))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.10), in: Capsule())
            }
        }
    }

    private var readout: some View {
        VStack(spacing: 10) {
            Text("CONSUMED TODAY")
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .tracking(2.4)
                .foregroundStyle(.white.opacity(0.60))

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(Int(store.todayTotal.rounded()))")
                    .font(.system(size: 72, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())

                Text("oz")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.68))
            }

            Text("A living water volume at \(store.completionPercent)% of your goal")
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.62))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(Int(store.todayTotal.rounded())) ounces consumed today, \(store.completionPercent) percent of your goal")
    }

    private var controls: some View {
        HStack(spacing: 18) {
            spatialButton(
                systemName: "minus",
                label: "Remove 19 ounces",
                isDisabled: !store.hasSyncedWithPhone || store.todayTotal == 0,
                action: store.removeGlass
            )

            VStack(spacing: 3) {
                Text("REGULAR GLASS")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(1.6)
                    .foregroundStyle(.white.opacity(0.54))

                Text("19 oz")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(minWidth: 150)

            spatialButton(
                systemName: "plus",
                label: "Pour and log 19 ounces",
                isDisabled: !store.hasSyncedWithPhone,
                action: pourGlass
            )
        }
    }

    private func pourGlass() {
        guard store.hasSyncedWithPhone else { return }
        store.addGlass()
        scene.beginPour(to: store.fillFraction)
    }

    private func spatialButton(
        systemName: String,
        label: String,
        isDisabled: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(.white.opacity(isDisabled ? 0.25 : 0.92))
                .frame(width: 64, height: 64)
                .background(.white.opacity(isDisabled ? 0.06 : 0.14), in: Circle())
                .overlay {
                    Circle()
                        .stroke(.white.opacity(isDisabled ? 0.05 : 0.18), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityLabel(label)
    }
}

@MainActor
private final class WaterSpatialScene {
    let root = Entity()

    private let waterHeight: Float = 1.08
    private let waterBottom: Float = -0.54
    private let pourDuration: Float = 1.35
    private var water: ModelEntity?
    private var bubbles: [ModelEntity] = []
    private var bubblePhases: [Float] = []
    private let carafeRoot = Entity()
    private var pourStream: ModelEntity?
    private var pourDroplets: [ModelEntity] = []
    private var pourRipple: ModelEntity?
    private var displayedFill: Float = 0
    private var pourStartFill: Float = 0
    private var pourTargetFill: Float = 0
    private var pourStartedAt: Float?
    private var isPouring = false
    private var hasInitialFill = false
    private var hasBeenBuilt = false

    func build() {
        guard !hasBeenBuilt else { return }
        hasBeenBuilt = true

        let baseMaterial = SimpleMaterial(color: UIColor.systemIndigo, isMetallic: true)
        let rimMaterial = SimpleMaterial(color: UIColor.white, isMetallic: true)
        let waterMaterial = SimpleMaterial(color: UIColor.cyan, isMetallic: false)
        let bubbleMaterial = SimpleMaterial(color: UIColor.white, isMetallic: false)
        let carafeMaterial = SimpleMaterial(color: UIColor.systemBlue.withAlphaComponent(0.72), isMetallic: false)
        let pourMaterial = SimpleMaterial(color: UIColor.cyan.withAlphaComponent(0.86), isMetallic: false)

        let base = ModelEntity(
            mesh: .generateCylinder(height: 0.08, radius: 0.40),
            materials: [baseMaterial]
        )
        base.position.y = -0.62
        root.addChild(base)

        let lowerRim = ModelEntity(
            mesh: .generateCylinder(height: 0.025, radius: 0.32),
            materials: [rimMaterial]
        )
        lowerRim.position.y = -0.55
        root.addChild(lowerRim)

        let upperRim = ModelEntity(
            mesh: .generateCylinder(height: 0.025, radius: 0.32),
            materials: [rimMaterial]
        )
        upperRim.position.y = 0.58
        root.addChild(upperRim)

        let waterEntity = ModelEntity(
            mesh: .generateCylinder(height: waterHeight, radius: 0.285),
            materials: [waterMaterial]
        )
        waterEntity.name = "water-volume"
        waterEntity.position.y = waterBottom
        root.addChild(waterEntity)
        water = waterEntity

        for index in 0..<8 {
            let bubble = ModelEntity(
                mesh: .generateSphere(radius: index.isMultiple(of: 3) ? 0.025 : 0.015),
                materials: [bubbleMaterial]
            )
            bubble.name = "bubble-\(index)"
            root.addChild(bubble)
            bubbles.append(bubble)
            bubblePhases.append(Float(index) * 0.77)
        }

        buildCarafe(material: carafeMaterial)

        let stream = ModelEntity(
            mesh: .generateCylinder(height: 0.46, radius: 0.022),
            materials: [pourMaterial]
        )
        stream.name = "pour-stream"
        stream.position = [0.20, 0.39, 0]
        stream.isEnabled = false
        root.addChild(stream)
        pourStream = stream

        for index in 0..<4 {
            let droplet = ModelEntity(
                mesh: .generateSphere(radius: index.isMultiple(of: 2) ? 0.028 : 0.018),
                materials: [pourMaterial]
            )
            droplet.name = "pour-droplet-\(index)"
            droplet.isEnabled = false
            root.addChild(droplet)
            pourDroplets.append(droplet)
        }

        let ripple = ModelEntity(
            mesh: .generateCylinder(height: 0.012, radius: 0.10),
            materials: [SimpleMaterial(color: UIColor.white.withAlphaComponent(0.38), isMetallic: false)]
        )
        ripple.name = "pour-ripple"
        ripple.position = [0.0, 0.54, 0]
        ripple.isEnabled = false
        root.addChild(ripple)
        pourRipple = ripple
    }

    func update(fillFraction: Double, at date: Date) {
        guard hasBeenBuilt else { return }

        let fill = Float(min(max(fillFraction, 0), 1))
        if !hasInitialFill {
            displayedFill = fill
            hasInitialFill = true
        }

        let time = Float(date.timeIntervalSinceReferenceDate)
        var visibleFill = fill

        if isPouring {
            if let startTime = pourStartedAt {
                let progress = min(max((time - startTime) / pourDuration, 0), 1)
                let easedProgress = progress * progress * (3 - 2 * progress)
                displayedFill = pourStartFill + ((pourTargetFill - pourStartFill) * easedProgress)
                updatePour(progress: progress, at: time)

                if progress >= 1 {
                    isPouring = false
                    pourStartedAt = nil
                    displayedFill = pourTargetFill
                    finishPour()
                }
            } else {
                pourStartedAt = time
            }
            visibleFill = displayedFill
        } else {
            displayedFill = fill
            pourTargetFill = fill
        }

        let renderedFill = max(visibleFill, 0.025)
        water?.scale.y = renderedFill
        water?.position.y = waterBottom + (waterHeight * renderedFill / 2)

        root.orientation = simd_quatf(angle: sin(time * 0.32) * 0.06, axis: [0, 1, 0])

        for (index, bubble) in bubbles.enumerated() {
            let phase = bubblePhases[index]
            let rise = (sin(time * 0.85 + phase) + 1) / 2
            let availableHeight = max(waterHeight * renderedFill - 0.12, 0.02)
            bubble.isEnabled = renderedFill > 0.04
            bubble.position = [
                sin(time * 0.55 + phase) * 0.16,
                waterBottom + 0.08 + rise * availableHeight,
                cos(time * 0.65 + phase) * 0.13
            ]
        }
    }

    func beginPour(to fillFraction: Double) {
        guard hasBeenBuilt else { return }

        pourStartFill = displayedFill
        pourTargetFill = Float(min(max(fillFraction, 0), 1))
        pourStartedAt = nil
        isPouring = true
        pourStream?.isEnabled = true
        pourRipple?.isEnabled = true
    }

    private func buildCarafe(material: SimpleMaterial) {
        carafeRoot.name = "daily-carafe"
        carafeRoot.position = [0.72, -0.02, 0]
        root.addChild(carafeRoot)

        let body = ModelEntity(
            mesh: .generateSphere(radius: 0.20),
            materials: [material]
        )
        body.name = "carafe-body"
        body.scale = [0.86, 1.25, 0.86]
        carafeRoot.addChild(body)

        let neck = ModelEntity(
            mesh: .generateCylinder(height: 0.24, radius: 0.095),
            materials: [material]
        )
        neck.position.y = 0.28
        carafeRoot.addChild(neck)

        let lip = ModelEntity(
            mesh: .generateCylinder(height: 0.035, radius: 0.12),
            materials: [material]
        )
        lip.position.y = 0.42
        carafeRoot.addChild(lip)

        let spout = ModelEntity(
            mesh: .generateCylinder(height: 0.25, radius: 0.035),
            materials: [material]
        )
        spout.position = [-0.18, 0.34, 0]
        spout.orientation = simd_quatf(angle: 0.85, axis: [0, 0, 1])
        carafeRoot.addChild(spout)

        let handle = ModelEntity(
            mesh: .generateCylinder(height: 0.30, radius: 0.025),
            materials: [material]
        )
        handle.position = [0.23, 0.0, 0]
        handle.orientation = simd_quatf(angle: .pi / 2, axis: [0, 0, 1])
        carafeRoot.addChild(handle)
    }

    private func updatePour(progress: Float, at time: Float) {
        let tilt = sin(progress * .pi) * 0.62
        carafeRoot.orientation = simd_quatf(angle: tilt, axis: [0, 0, 1])
        carafeRoot.position = [0.72 - (0.08 * sin(progress * .pi)), -0.02 + (0.04 * sin(progress * .pi)), 0]

        let streamIsVisible = progress > 0.12 && progress < 0.84
        pourStream?.isEnabled = streamIsVisible
        pourRipple?.isEnabled = streamIsVisible

        if streamIsVisible {
            let pulse = 0.90 + (0.10 * sin(time * 12))
            pourStream?.scale = [1, pulse, 1]
            pourRipple?.scale = [0.72 + (progress * 0.45), 1, 0.72 + (progress * 0.45)]
        }

        for (index, droplet) in pourDroplets.enumerated() {
            droplet.isEnabled = streamIsVisible
            let phase = Float(index) * 0.9
            let progressOffset = (progress * 2.0 + phase).truncatingRemainder(dividingBy: 1)
            droplet.position = [
                0.20 + sin(time * 5 + phase) * 0.035,
                0.62 - (progressOffset * 0.42),
                cos(time * 4 + phase) * 0.025
            ]
        }
    }

    private func finishPour() {
        pourStream?.isEnabled = false
        pourRipple?.isEnabled = false
        pourDroplets.forEach { $0.isEnabled = false }
        carafeRoot.orientation = simd_quatf()
        carafeRoot.position = [0.72, -0.02, 0]
    }
}
