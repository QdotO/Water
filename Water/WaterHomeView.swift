import SwiftData
import SwiftUI

struct WaterHomeView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \WaterIntake.timestamp, order: .reverse) private var allIntakes: [WaterIntake]
    @Query private var goals: [WaterGoal]

    @State private var selectedSize: VesselSize = .regular
    @State private var showHistory = false
    @State private var showGoalEditor = false
    @State private var showReminders = false
    @State private var progressFrame: CGRect = .zero
    @State private var dropIsVisible = false
    @State private var dropHasLanded = false
    @State private var dropSequence = 0
    @State private var avatarLifted = false

    private var dailyGoal: Double { goals.first?.dailyGoal ?? 64 }

    private var todayTotal: Double {
        let today = Calendar.current.dateInterval(of: .day, for: .now)
        return allIntakes
            .filter { today?.contains($0.timestamp) == true }
            .reduce(0) { $0 + $1.amount }
    }

    private var progress: Double {
        guard dailyGoal > 0 else { return 0 }
        return min(1, max(0, todayTotal / dailyGoal))
    }

    private var remainingOunces: Int {
        Int(ceil(max(0, dailyGoal - todayTotal)))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            WaterTheme.canvas.ignoresSafeArea()

            GeometryReader { geometry in
                TimelineView(.periodic(from: .now, by: 300)) { timeline in
                    let avatarState = WaterAvatarState.resolve(
                        consumed: todayTotal,
                        goal: dailyGoal,
                        at: timeline.date
                    )

                    if geometry.size.height < 690 {
                        ScrollView(.vertical, showsIndicators: false) {
                            VStack(spacing: 0) {
                                header.frame(height: 68)
                                hero(state: avatarState, width: geometry.size.width)
                                    .frame(height: 260)
                                progressSection(state: avatarState)
                                    .padding(.bottom, 24)
                                quickLogPanel
                            }
                        }
                        .scrollBounceBehavior(.basedOnSize)
                    } else {
                        VStack(spacing: 0) {
                            header.frame(height: 68)
                            hero(state: avatarState, width: geometry.size.width)
                                .frame(maxHeight: .infinity)
                            progressSection(state: avatarState)
                                .padding(.bottom, 28)
                            quickLogPanel
                        }
                        .frame(height: geometry.size.height)
                    }
                }

                if dropIsVisible && progressFrame != .zero {
                    Image("LogDrop")
                        .resizable()
                        .interpolation(.none)
                        .frame(width: 44, height: 44)
                        .scaleEffect(dropHasLanded ? 0.65 : 1)
                        .position(
                            x: dropHasLanded
                                ? progressFrame.minX + progressFrame.width * progress
                                : geometry.size.width / 2,
                            y: dropHasLanded ? progressFrame.midY : 4
                        )
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
        }
        .coordinateSpace(name: "waterHome")
        .onPreferenceChange(ProgressFramePreferenceKey.self) { progressFrame = $0 }
        .onAppear(perform: ensureGoalExists)
        .sheet(isPresented: $showHistory) { HistoryView() }
        .sheet(isPresented: $showGoalEditor) { GoalEditorView() }
        .sheet(isPresented: $showReminders) { RemindersView() }
        .tint(WaterTheme.gold)
        .preferredColorScheme(.light)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Text("Water")
                .font(.system(size: 48, weight: .heavy, design: .rounded))
                .tracking(-2.5)
                .foregroundStyle(WaterTheme.oliveDeep)
                .minimumScaleFactor(0.75)
                .lineLimit(1)

            Spacer(minLength: 8)

            Button {
                showHistory = true
            } label: {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 23, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("History")

            Menu {
                Button("Daily goal", systemImage: "target") {
                    showGoalEditor = true
                }
                Button("Reminders", systemImage: "bell") {
                    showReminders = true
                }
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Settings")
        }
        .buttonStyle(WaterHeaderButtonStyle())
        .padding(.horizontal, 22)
    }

    private func hero(state: WaterAvatarState, width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Image(state.assetName)
                .resizable()
                .interpolation(.none)
                .scaledToFit()
                .frame(width: min(width * 0.75, 300))
                .offset(x: -67, y: avatarLifted ? -39 : -30)
                .animation(.spring(response: 0.28, dampingFraction: 0.54), value: avatarLifted)
                .accessibilityLabel(state.accessibilityLabel)

            VStack(alignment: .trailing, spacing: -6) {
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text("\(Int(todayTotal.rounded()))")
                        .font(.system(size: 82, weight: .heavy, design: .rounded))
                        .contentTransition(.numericText())
                    Text("oz")
                        .font(.system(size: 55, weight: .heavy, design: .rounded))
                }
                .tracking(-3)
                .lineLimit(1)
                .minimumScaleFactor(0.65)

                Text("of \(Int(dailyGoal.rounded())) oz today")
                    .font(.system(size: 28, weight: .regular, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(WaterTheme.oliveDeep)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .padding(.horizontal, 22)
            .padding(.bottom, 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func progressSection(state: WaterAvatarState) -> some View {
        VStack(alignment: .trailing, spacing: 14) {
            HStack(spacing: 9) {
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(WaterTheme.track)
                        Capsule()
                            .fill(WaterTheme.gold)
                            .frame(width: geometry.size.width * progress)
                            .animation(.easeInOut(duration: 0.5), value: progress)
                    }
                    .background {
                        GeometryReader { position in
                            Color.clear.preference(
                                key: ProgressFramePreferenceKey.self,
                                value: position.frame(in: .named("waterHome"))
                            )
                        }
                    }
                }
                .frame(height: 19)

                Text("\(Int(progress * 100))%")
                    .font(.system(size: 17, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .frame(minWidth: 40, alignment: .trailing)
            }

            HStack(spacing: 9) {
                Image(systemName: "drop.fill")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(WaterTheme.gold)
                Text(state.statusText(remainingOunces: remainingOunces))
                    .font(.system(size: 18, weight: .medium, design: .rounded))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .foregroundStyle(WaterTheme.oliveSoft)
        .padding(.horizontal, 22)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Int(todayTotal.rounded())) of \(Int(dailyGoal.rounded())) ounces today. \(state.statusText(remainingOunces: remainingOunces))")
    }

    private var quickLogPanel: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Quick log")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .padding(.bottom, 22)

            HStack(spacing: 8) {
                ForEach(VesselSize.allCases) { size in
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedSize = size
                        }
                        UISelectionFeedbackGenerator().selectionChanged()
                    } label: {
                        Text("\(Int(size.ounces)) oz")
                            .font(.system(size: 19, weight: .semibold, design: .rounded))
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                            .foregroundStyle(selectedSize == size ? WaterTheme.oliveDeep : .white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 64)
                            .background {
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(selectedSize == size ? WaterTheme.canvas : .white.opacity(0.11))
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selectedSize == size ? [.isSelected] : [])
                }
            }
            .padding(.bottom, 24)

            Button(action: addWater) {
                Text("Add \(Int(selectedSize.ounces)) oz")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(WaterTheme.oliveDeep)
                    .frame(maxWidth: .infinity)
                    .frame(height: 61)
                    .background {
                        Capsule().fill(
                            LinearGradient(
                                colors: [WaterTheme.goldLight, WaterTheme.gold],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                    }
            }
            .buttonStyle(.plain)
            .accessibilityHint("Logs the selected amount of water")
        }
        .padding(.horizontal, 20)
        .padding(.top, 33)
        .padding(.bottom, 32)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 32, topTrailingRadius: 32)
                .fill(WaterTheme.olive)
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func addWater() {
        let intake = WaterIntake(amount: selectedSize.ounces)
        withAnimation(.easeInOut(duration: 0.5)) {
            modelContext.insert(intake)
        }
        try? modelContext.save()
        WaterWatchConnectivityManager.shared.syncTodayTotal()
        WaterCloudSyncCoordinator.shared.publishSnapshot()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()

        guard !reduceMotion, progressFrame != .zero else { return }
        dropSequence += 1
        let sequence = dropSequence
        dropHasLanded = false
        dropIsVisible = true
        avatarLifted = true

        Task { @MainActor in
            await Task.yield()
            withAnimation(.easeIn(duration: 0.54)) {
                dropHasLanded = true
            }
            try? await Task.sleep(for: .milliseconds(560))
            guard sequence == dropSequence else { return }
            dropIsVisible = false
            withAnimation(.spring(response: 0.28, dampingFraction: 0.6)) {
                avatarLifted = false
            }
        }
    }

    private func ensureGoalExists() {
        guard goals.isEmpty else { return }
        modelContext.insert(WaterGoal(dailyGoal: 64))
        try? modelContext.save()
    }
}

private struct WaterHeaderButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(WaterTheme.oliveDeep)
            .background(Circle().fill(WaterTheme.track.opacity(0.68)))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

private struct ProgressFramePreferenceKey: PreferenceKey {
    static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        value = nextValue()
    }
}

private enum WaterAvatarState {
    case empty, behind, building, onPace, complete

    var assetName: String {
        switch self {
        case .empty: "AvatarEmpty"
        case .behind: "AvatarBehind"
        case .building: "AvatarBuilding"
        case .onPace: "AvatarOnPace"
        case .complete: "AvatarComplete"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .empty: "Avatar looks tired and sad"
        case .behind: "Avatar looks low on energy"
        case .building: "Avatar is waking up"
        case .onPace: "Avatar looks alert"
        case .complete: "Avatar looks happy and alert"
        }
    }

    func statusText(remainingOunces: Int) -> String {
        switch self {
        case .empty: "No water logged · \(remainingOunces) oz to go"
        case .behind: "Behind pace · \(remainingOunces) oz to go"
        case .building: "Building momentum · \(remainingOunces) oz to go"
        case .onPace: "On pace · \(remainingOunces) oz to go"
        case .complete: "Goal reached · Keep it up"
        }
    }

    static func resolve(consumed: Double, goal: Double, at date: Date) -> Self {
        guard consumed > 0 else { return .empty }
        guard goal > 0, consumed < goal else { return .complete }

        let components = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minutes = (components.hour ?? 0) * 60 + (components.minute ?? 0)
        let dayFraction = min(1, max(0, Double(minutes - 8 * 60) / Double(12 * 60)))
        let progress = consumed / goal

        if progress < dayFraction - 0.20 { return .behind }
        if progress < 0.5 || progress < dayFraction - 0.05 { return .building }
        return .onPace
    }
}

#Preview {
    WaterHomeView()
        .modelContainer(for: [WaterIntake.self, WaterGoal.self], inMemory: true)
}
