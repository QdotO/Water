//
//  WaterTrackingView.swift
//  Water
//
//  Created by Quincy Obeng on 2/6/26.
//

import SwiftUI
import SwiftData

struct WaterTrackingView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WaterIntake.timestamp, order: .reverse) private var allIntakes: [WaterIntake]
    @Query private var goals: [WaterGoal]

    private var todayIntakes: [WaterIntake] {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: .now)
        return allIntakes.filter { $0.timestamp >= startOfDay }
    }

    @State private var selectedSize: VesselSize = .regular
    @State private var showHistory = false
    @State private var showGoalEditor = false
    @State private var showReminders = false
    @State private var animatedFill: Double = 0
    @State private var waveOffset: Double = 0
    @State private var splashTime: Date? = nil
    @State private var appearDate = Date()
    @State private var bottleBounce: Bool = false
    @State private var motionManager = MotionManager()

    private var dailyGoal: Double {
        goals.first?.dailyGoal ?? 64
    }

    private var todayTotal: Double {
        todayIntakes.reduce(0) { $0 + $1.amount }
    }

    private var completionPercent: Int {
        guard dailyGoal > 0 else { return 0 }
        return min(Int((todayTotal / dailyGoal) * 100), 100)
    }

    private var fillFraction: Double {
        guard dailyGoal > 0 else { return 0 }
        return min(todayTotal / dailyGoal, 1.0)
    }

    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    Color(red: 0.14, green: 0.08, blue: 0.82),
                    Color(red: 0.10, green: 0.06, blue: 0.65),
                    Color(red: 0.08, green: 0.04, blue: 0.50)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top bar
                topBar

                // Main content area
                mainContent

                Spacer(minLength: 12)

                // Bottom input card
                bottomCard
            }
        }
        .onAppear {
            ensureGoalExists()
            appearDate = Date()
            motionManager.start()
            withAnimation(.easeInOut(duration: 1.0)) {
                animatedFill = fillFraction
            }
        }
        .onDisappear {
            motionManager.stop()
        }
        .onChange(of: fillFraction) { _, newVal in
            withAnimation(.easeInOut(duration: 0.8)) {
                animatedFill = newVal
            }
        }
        .sheet(isPresented: $showHistory) {
            HistoryView()
        }
        .sheet(isPresented: $showGoalEditor) {
            GoalEditorView()
        }
        .sheet(isPresented: $showReminders) {
            RemindersView()
        }
    }

    // MARK: - Top Bar
    private var topBar: some View {
        HStack {
            Button {
                showHistory = true
            } label: {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white.opacity(0.8))
                    .frame(width: 40, height: 40)
                    .background(Color.white.opacity(0.12))
                    .clipShape(Circle())
            }

            Spacer()

            Text("Hydrate")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.white)

            Spacer()

            HStack(spacing: 10) {
                Button {
                    showReminders = true
                } label: {
                    Image(systemName: "bell.fill")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.12))
                        .clipShape(Circle())
                }

                Button {
                    showGoalEditor = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white.opacity(0.8))
                        .frame(width: 40, height: 40)
                        .background(Color.white.opacity(0.12))
                        .clipShape(Circle())
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: - Main Content
    private var mainContent: some View {
        HStack(alignment: .center, spacing: 20) {
            // Bottle with wave physics
            TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
                let values = computeWave(at: timeline.date)
                WaterBottleView(
                    fillFraction: animatedFill,
                    waveAmplitude: values.amplitude,
                    wavePhase: values.phase,
                    tiltOffset: values.tiltOffset
                )
                .frame(width: 150, height: 360)
                .scaleEffect(bottleBounce ? 1.03 : 1.0)
                .rotationEffect(.degrees(bottleBounce ? -1.5 : 0), anchor: .bottom)
                .shadow(color: Color.blue.opacity(0.3), radius: 20, x: 0, y: 10)
                .animation(.spring(response: 0.4, dampingFraction: 0.35), value: bottleBounce)
            }

            // Stats
            VStack(alignment: .trailing, spacing: 24) {
                // Percentage
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text("\(completionPercent)")
                            .font(.system(size: 44, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("%")
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    Text("Completed")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                }

                // Goal
                VStack(alignment: .trailing, spacing: 2) {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text("\(Int(dailyGoal))")
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text("oz")
                            .font(.system(size: 16, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    Text("Goal")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                }

                // Consumed
                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(Int(todayTotal))")
                        .font(.system(size: 64, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .contentTransition(.numericText())
                    Text("oz")
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundColor(.white.opacity(0.7))
                    Text("Consumed so far")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: - Bottom Card
    private var bottomCard: some View {
        VStack(spacing: 18) {
            // Selected amount display
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text("\(Int(selectedSize.ounces))")
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .contentTransition(.numericText())
                Text("oz")
                    .font(.system(size: 18, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.leading, 3)
                Spacer()
                Text(selectedSize.label)
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.4))
            }

            // Vessel size selector
            HStack(spacing: 10) {
                ForEach(VesselSize.allCases) { size in
                    VesselButton(size: size, isSelected: selectedSize == size) {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                            selectedSize = size
                        }
                        let generator = UISelectionFeedbackGenerator()
                        generator.selectionChanged()
                    }
                }
            }

            // Helper text
            Text("Pick your glass, then tap Add.")
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.4))

            // Add button
            Button {
                addWater()
            } label: {
                Text("Add")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.14, green: 0.08, blue: 0.82))
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(
                        Capsule()
                            .fill(Color.white.opacity(0.9))
                    )
            }
            .padding(.horizontal, 20)
        }
        .padding(.horizontal, 24)
        .padding(.top, 22)
        .padding(.bottom, 28)
        .background(
            RoundedRectangle(cornerRadius: 28)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.12, green: 0.08, blue: 0.55),
                            Color(red: 0.08, green: 0.05, blue: 0.40)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Color.black.opacity(0.3), radius: 20, y: -5)
        )
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    // MARK: - Actions
    private func addWater() {
        let intake = WaterIntake(amount: selectedSize.ounces)
        withAnimation(.spring(response: 0.5, dampingFraction: 0.7)) {
            modelContext.insert(intake)
        }

        // Trigger splash wave
        splashTime = Date()

        // Trigger bottle bounce
        bottleBounce = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            bottleBounce = false
        }

        // Haptic feedback
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
    }

    /// Combine device motion with splash into final wave values.
    private func computeWave(at date: Date) -> (amplitude: Double, phase: Double, tiltOffset: Double) {
        let elapsed = date.timeIntervalSince(appearDate)
        let phase = elapsed * 5.0

        // Motion-based amplitude from jolts
        var amplitude = motionManager.joltAmplitude

        // Add splash burst if active
        if let st = splashTime {
            let se = date.timeIntervalSince(st)
            if se < 2.0 {
                amplitude += 8.0 * exp(-se * 2.5)
            }
        }

        // Tilt from gravity (max ~25pt surface angle)
        let tiltOffset = motionManager.tilt * 25.0

        return (amplitude, phase, tiltOffset)
    }

    private func ensureGoalExists() {
        if goals.isEmpty {
            let goal = WaterGoal(dailyGoal: 64)
            modelContext.insert(goal)
        }
    }
}

// MARK: - Vessel Sizes
enum VesselSize: String, CaseIterable, Identifiable {
    case small, regular, large, extraLarge

    var id: String { rawValue }

    var ounces: Double {
        switch self {
        case .small: return 15
        case .regular: return 19
        case .large: return 24
        case .extraLarge: return 32
        }
    }

    var label: String {
        switch self {
        case .small: return "Small Glass"
        case .regular: return "Regular Glass"
        case .large: return "Large Bottle"
        case .extraLarge: return "XL Bottle"
        }
    }

    var icon: String {
        switch self {
        case .small: return "" // custom drawn
        case .regular: return "" // custom drawn
        case .large: return "waterbottle.fill"
        case .extraLarge: return "waterbottle.fill"
        }
    }

    /// Whether this size uses a custom drawn icon
    var usesCustomIcon: Bool {
        switch self {
        case .small, .regular: return true
        case .large, .extraLarge: return false
        }
    }

    /// Relative visual scale for the icon
    var iconScale: CGFloat {
        switch self {
        case .small: return 0.7
        case .regular: return 0.82
        case .large: return 0.94
        case .extraLarge: return 1.0
        }
    }
}

struct VesselButton: View {
    let size: VesselSize
    let isSelected: Bool
    let action: () -> Void

    private var iconColor: Color {
        isSelected ? Color(red: 0.14, green: 0.08, blue: 0.82) : .white.opacity(0.45)
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Group {
                    if size.usesCustomIcon {
                        DrinkingGlassIcon(
                            height: 26 * size.iconScale,
                            isTall: size == .regular
                        )
                        .foregroundColor(iconColor)
                    } else {
                        Image(systemName: size.icon)
                            .font(.system(size: 22 * size.iconScale, weight: .medium))
                            .foregroundColor(iconColor)
                    }
                }
                .frame(height: 28)

                Text("\(Int(size.ounces))oz")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(isSelected ? Color(red: 0.14, green: 0.08, blue: 0.82) : .white.opacity(0.7))

                Text(size.label)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundColor(isSelected ? Color(red: 0.14, green: 0.08, blue: 0.82).opacity(0.6) : .white.opacity(0.3))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isSelected ? Color.white.opacity(0.92) : Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isSelected ? Color.white.opacity(0.3) : Color.white.opacity(0.06), lineWidth: 1)
            )
            .scaleEffect(isSelected ? 1.04 : 1.0)
        }
    }
}

// MARK: - Custom Drinking Glass Icon
struct DrinkingGlassIcon: View {
    let height: CGFloat
    let isTall: Bool

    var body: some View {
        let w: CGFloat = isTall ? height * 0.48 : height * 0.62
        let h: CGFloat = height

        Canvas { context, canvasSize in
            let scaleX = canvasSize.width / w
            let scaleY = canvasSize.height / h

            // Glass shape: slight taper — wider at top, narrower at bottom
            let topInset: CGFloat = 0
            let bottomInset: CGFloat = w * 0.12
            let cornerR: CGFloat = w * 0.08

            var path = Path()
            // Start top-left
            path.move(to: CGPoint(x: (topInset + cornerR) * scaleX, y: 0))
            // Top edge
            path.addLine(to: CGPoint(x: (w - topInset - cornerR) * scaleX, y: 0))
            // Top-right corner
            path.addQuadCurve(
                to: CGPoint(x: (w - topInset) * scaleX, y: cornerR * scaleY),
                control: CGPoint(x: (w - topInset) * scaleX, y: 0)
            )
            // Right side (tapers inward toward bottom)
            path.addLine(to: CGPoint(x: (w - bottomInset) * scaleX, y: (h - cornerR) * scaleY))
            // Bottom-right corner
            path.addQuadCurve(
                to: CGPoint(x: (w - bottomInset - cornerR) * scaleX, y: h * scaleY),
                control: CGPoint(x: (w - bottomInset) * scaleX, y: h * scaleY)
            )
            // Bottom edge
            path.addLine(to: CGPoint(x: (bottomInset + cornerR) * scaleX, y: h * scaleY))
            // Bottom-left corner
            path.addQuadCurve(
                to: CGPoint(x: bottomInset * scaleX, y: (h - cornerR) * scaleY),
                control: CGPoint(x: bottomInset * scaleX, y: h * scaleY)
            )
            // Left side
            path.addLine(to: CGPoint(x: (topInset) * scaleX, y: cornerR * scaleY))
            // Top-left corner
            path.addQuadCurve(
                to: CGPoint(x: (topInset + cornerR) * scaleX, y: 0),
                control: CGPoint(x: topInset * scaleX, y: 0)
            )
            path.closeSubpath()

            context.fill(path, with: .foreground)

            // Glass highlight (thin vertical stripe on left)
            let hlX = (topInset + w * 0.15) * scaleX
            let hlW: CGFloat = 2.0
            var highlight = Path()
            highlight.addRoundedRect(
                in: CGRect(x: hlX, y: 4 * scaleY, width: hlW, height: (h - 8) * scaleY),
                cornerSize: CGSize(width: 1, height: 1)
            )
            context.fill(highlight, with: .color(.white.opacity(0.35)))
        }
        .frame(width: w, height: h)
    }
}

#Preview {
    WaterTrackingView()
        .modelContainer(for: [WaterIntake.self, WaterGoal.self], inMemory: true)
}
