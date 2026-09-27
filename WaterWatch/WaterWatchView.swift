//
//  WaterWatchView.swift
//  Water Watch App
//

import SwiftUI

struct WaterWatchView: View {
    @ObservedObject var store: WaterWatchStore

    var body: some View {
        ZStack {
            WaterWatchTheme.background
                .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 10) {
                    header
                    summaryCard
                    adjustmentCard
                    Text(store.statusText)
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.52))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(.horizontal, 10)
                .padding(.top, 7)
                .padding(.bottom, 10)
            }
            .scrollIndicators(.hidden)
        }
        .onAppear {
            store.start()
        }
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "drop.fill")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(WaterWatchTheme.water)

            Text("Hydrate")
                .font(.system(size: 19, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Spacer()

            Image(systemName: store.hasPendingChanges ? "circle.dotted" : "checkmark.circle.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(.white.opacity(store.hasPendingChanges ? 0.48 : 0.68))
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Hydrate")
    }

    private var summaryCard: some View {
        VStack(spacing: 9) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 0) {
                    Text("CONSUMED TODAY")
                        .font(.system(size: 9, weight: .semibold, design: .rounded))
                        .tracking(1.1)
                        .foregroundStyle(.white.opacity(0.52))

                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("\(Int(store.previewTotal.rounded()))")
                            .font(.system(size: 39, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                            .accessibilityIdentifier("water.total")

                        Text("oz")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.68))
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 1) {
                        Text("\(store.completionPercent)")
                            .font(.system(size: 25, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        Text("%")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.7))
                    }

                    Text("Completed")
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.56))
                }
            }

            progressBar

            HStack {
                Text("Goal")
                    .font(.system(size: 10, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.54))

                Spacer()

                Text("\(Int(store.dailyGoal.rounded())) oz")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.72))
            }
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 12)
        .background(cardBackground)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(Int(store.previewTotal.rounded())) ounces consumed today, \(store.completionPercent) percent completed, goal \(Int(store.dailyGoal.rounded())) ounces")
    }

    private var progressBar: some View {
        GeometryReader { proxy in
            let fraction = max(0, min(store.dailyGoal > 0 ? store.previewTotal / store.dailyGoal : 0, 1))

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.10))

                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [WaterWatchTheme.water.opacity(0.88), WaterWatchTheme.water],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: proxy.size.width * fraction)
            }
        }
        .frame(height: 8)
        .animation(.easeInOut(duration: 0.35), value: store.previewTotal)
        .accessibilityHidden(true)
    }

    private var adjustmentCard: some View {
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text("19")
                            .font(.system(size: 26, weight: .heavy, design: .rounded))
                            .foregroundStyle(.white)
                        Text("oz")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.68))
                    }

                    Text("Regular Glass")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(.white.opacity(0.48))
                }

                Spacer(minLength: 4)

                HStack(spacing: 7) {
                    WatchControlButton(
                        systemName: "minus",
                        accessibilityLabel: "Decrease by one regular glass, 19 ounces",
                        accessibilityIdentifier: "water.minus",
                        isDisabled: store.previewTotal < WaterWatchProtocol.regularGlassOunces,
                        action: store.removeGlass
                    )

                    WatchControlButton(
                        systemName: "plus",
                        accessibilityLabel: "Increase by one regular glass, 19 ounces",
                        accessibilityIdentifier: "water.plus",
                        action: store.addGlass
                    )
                }
            }

            if store.hasPendingChanges {
                HStack(spacing: 5) {
                    Image(systemName: store.draftDelta > 0 ? "arrow.up.right.circle.fill" : "arrow.down.right.circle.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text(store.pendingChangeDescription)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                }
                .foregroundStyle(.white.opacity(0.62))
                .frame(maxWidth: .infinity, alignment: .leading)
                .transition(.opacity)
            }

            Text("Adjust with +/−, then tap Add.")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.42))
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Button {
                store.commitDraft()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .bold))
                    Text(store.submitTitle)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
                .foregroundStyle(WaterWatchTheme.buttonText)
                .frame(maxWidth: .infinity)
                .frame(height: 39)
                .background(Capsule().fill(.white.opacity(store.hasPendingChanges ? 0.94 : 0.35)))
            }
            .buttonStyle(.plain)
            .disabled(!store.hasPendingChanges)
            .accessibilityLabel(store.hasPendingChanges ? "Submit \(store.submitTitle)" : "No water adjustment to submit")
            .accessibilityIdentifier("water.add")
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 12)
        .background(cardBackground)
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 21, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [WaterWatchTheme.cardTop, WaterWatchTheme.cardBottom],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 21, style: .continuous)
                    .stroke(.white.opacity(0.06), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.22), radius: 12, y: 5)
    }
}

private struct WatchControlButton: View {
    let systemName: String
    let accessibilityLabel: String
    let accessibilityIdentifier: String
    var isDisabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white.opacity(isDisabled ? 0.24 : 0.9))
                .frame(width: 38, height: 36)
                .background(
                    Circle()
                        .fill(.white.opacity(isDisabled ? 0.05 : 0.13))
                )
                .overlay(
                    Circle()
                        .stroke(.white.opacity(isDisabled ? 0.04 : 0.12), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityIdentifier(accessibilityIdentifier)
    }
}

private enum WaterWatchTheme {
    static let background = LinearGradient(
        colors: [
            Color(red: 0.14, green: 0.08, blue: 0.82),
            Color(red: 0.10, green: 0.06, blue: 0.65),
            Color(red: 0.08, green: 0.04, blue: 0.50)
        ],
        startPoint: .top,
        endPoint: .bottom
    )

    static let cardTop = Color(red: 0.12, green: 0.08, blue: 0.55).opacity(0.94)
    static let cardBottom = Color(red: 0.08, green: 0.05, blue: 0.40).opacity(0.96)
    static let water = Color(red: 0.30, green: 0.60, blue: 1.0)
    static let buttonText = Color(red: 0.14, green: 0.08, blue: 0.82)
}

#Preview {
    WaterWatchView(store: WaterWatchStore())
}
