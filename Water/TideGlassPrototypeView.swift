import SwiftUI

// Isolated interaction study. Sample drinks never reach SwiftData or device sync.
// Tide Glass direction: indigo, clear glass, cyan light; no markings on the vessel.
struct TideGlassPrototypeView: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @State private var goal: Double = 64
    @State private var consumed: Double = 32
    @State private var guideMode: TideGuideMode = .soft
    @State private var quietMotion = false
    @State private var lastConsumed: Double?

    private let ink = Color(red: 0.018, green: 0.052, blue: 0.12)
    private let cyan = Color(red: 0.40, green: 0.80, blue: 1)
    private var remaining: Double { max(0, goal - consumed) }
    private var fraction: Double { min(1, remaining / max(goal, 1)) }
    private var complete: Bool { remaining == 0 }
    private var reduceMotion: Bool { systemReduceMotion || quietMotion }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 20) {
                    title
                    progress
                    TideGlassScene(remainingFraction: fraction, goal: goal, guideMode: guideMode,
                                   motionPaused: reduceMotion)
                        .frame(height: min(360, max(270, geometry.size.height * 0.43)))
                    drinkControls
                    guideControls
                    sampleControls
                }
                .padding(.horizontal, 24)
                .padding(.top, 12)
                .padding(.bottom, 24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
        }
        .background {
            LinearGradient(colors: [Color(red: 0.025, green: 0.10, blue: 0.21), ink],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
        }
        .foregroundStyle(.white)
        .tint(cyan)
        .preferredColorScheme(.dark)
        .onAppear {
            let arguments = ProcessInfo.processInfo.arguments
            if arguments.contains("--tide-glass-full") { consumed = 0 }
            if arguments.contains("--tide-glass-empty") { consumed = goal }
            if arguments.contains("--tide-glass-near-empty") { consumed = goal - 1 }
            if arguments.contains("--tide-glass-reduce-motion") { quietMotion = true }
        }
    }

    private var title: some View {
        HStack {
            Text("Tide Glass")
                .font(.headline.weight(.medium))
            Spacer()
            Text("PREVIEW")
                .font(.caption2.weight(.semibold))
                .tracking(2)
                .foregroundStyle(.white.opacity(0.55))
        }
    }

    private var progress: some View {
        VStack(spacing: 6) {
            Text(complete ? "Goal reached" : "\(Int(remaining)) oz left")
                .font(.system(size: 46, weight: .semibold, design: .rounded))
                .minimumScaleFactor(0.65)
                .lineLimit(1)
                .contentTransition(.numericText())
                .foregroundStyle(complete ? Color(red: 1, green: 0.86, blue: 0.59) : .white)
            Menu {
                ForEach([32, 64, 96, 128], id: \.self) { amount in
                    Button("\(amount) oz") { changeGoal(Double(amount)) }
                }
            } label: {
                HStack(spacing: 5) {
                    Text("\(Int(goal)) oz daily goal")
                    Image(systemName: "chevron.down").font(.caption2)
                }
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.65))
                .frame(minHeight: 36)
            }
            .accessibilityLabel("Sample daily goal, \(Int(goal)) ounces")
            .accessibilityIdentifier("tide.goal")
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("tide.progress")
    }

    private var drinkControls: some View {
        VStack(spacing: 4) {
            Button(action: logDrink) {
                Label(complete ? "All set for today" : "Log 8 oz", systemImage: complete ? "checkmark" : "plus")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 52)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .foregroundStyle(ink)
            .disabled(complete)
            .accessibilityIdentifier("tide.log")

            Button("Undo last drink") {
                if let previous = lastConsumed {
                    setConsumed(previous)
                    lastConsumed = nil
                }
            }
            .font(.footnote)
            .frame(minHeight: 36)
            .disabled(lastConsumed == nil)
            .accessibilityIdentifier("tide.undo")
        }
    }

    private var guideControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Background guide")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.white.opacity(0.75))
            Picker("Background guide", selection: $guideMode) {
                ForEach(TideGuideMode.allCases) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("tide.guide")
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.3), value: guideMode)
        }
    }

    private var sampleControls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                sampleButton("Full", consumed: 0)
                sampleButton("Half", consumed: goal / 2)
                sampleButton("Empty", consumed: goal)
            }
            Toggle("Still water", isOn: $quietMotion)
                .font(.subheadline)
                .accessibilityHint("Stops ambient water and light movement for comparison.")
                .accessibilityIdentifier("tide.still")
            Text("Sample drinks only · your history stays unchanged")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.55))
                .multilineTextAlignment(.center)
        }
    }

    private func sampleButton(_ label: String, consumed amount: Double) -> some View {
        Button(label) {
            lastConsumed = nil
            setConsumed(amount)
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, minHeight: 40)
        .background(.white.opacity(0.06), in: Capsule())
        .accessibilityIdentifier("tide.\(label.lowercased())")
    }

    private func setConsumed(_ value: Double) {
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.1)) {
            consumed = max(0, value)
        }
    }

    private func logDrink() {
        guard !complete else { return }
        lastConsumed = consumed
        setConsumed(consumed + 8)
        if complete {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
            UIAccessibility.post(notification: .announcement, argument: "Daily goal reached")
        } else {
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            UIAccessibility.post(notification: .announcement, argument: "8 ounces logged. \(Int(remaining)) ounces remaining.")
        }
    }

    private func changeGoal(_ value: Double) {
        lastConsumed = nil
        withAnimation(reduceMotion ? nil : .easeInOut(duration: 1.1)) {
            goal = value
        }
    }
}

#Preview {
    TideGlassPrototypeView()
}
