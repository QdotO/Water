//
//  WaterVisionView.swift
//  Water Vision Pro
//

import SwiftUI

struct WaterVisionView: View {
    @ObservedObject var store: VisionWaterStore
    @State private var showingHistory = false
    @State private var showingSpatialExperience = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.14, green: 0.08, blue: 0.82),
                    Color(red: 0.10, green: 0.06, blue: 0.65),
                    Color(red: 0.08, green: 0.04, blue: 0.50)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                Spacer(minLength: 20)
                summary
                Spacer(minLength: 28)
                controls
                Spacer(minLength: 20)
                Text("A regular glass is 19 oz")
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundStyle(.white.opacity(0.58))
                Text(store.syncStatus)
                    .font(.system(size: 13, weight: .regular, design: .rounded))
                    .foregroundStyle(store.hasSyncedWithPhone ? WaterVisionTheme.water.opacity(0.82) : .white.opacity(0.48))
                    .padding(.top, 5)
            }
            .padding(34)
        }
        .frame(minWidth: 520, minHeight: 470)
        .onAppear {
            store.start()
        }
        .sheet(isPresented: $showingSpatialExperience) {
            WaterSpatialView(store: store) {
                showingSpatialExperience = false
            }
        }
        .sheet(isPresented: $showingHistory) {
            WaterVisionHistoryView(store: store)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "drop.fill")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(WaterVisionTheme.water)

            Text("Hydrate")
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.white)

            Spacer()

            HStack(spacing: 8) {
                Button {
                    showingHistory = true
                } label: {
                    Label("History", systemImage: "clock.arrow.circlepath")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.86))
                }
                .buttonStyle(.bordered)
                .tint(.white.opacity(0.18))
                .accessibilityHint("Shows synced hydration history")

                Button {
                    showingSpatialExperience = true
                } label: {
                    Label("Spatial", systemImage: "cube.transparent")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.86))
                }
                .buttonStyle(.bordered)
                .tint(WaterVisionTheme.water)
                .accessibilityHint("Opens the 3D water experience")
            }
        }
    }

    private var summary: some View {
        VStack(spacing: 14) {
            Text("CONSUMED TODAY")
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .tracking(2.2)
                .foregroundStyle(.white.opacity(0.56))

            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(Int(store.todayTotal.rounded()))")
                    .font(.system(size: 86, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())

                Text("oz")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.68))
            }

            HStack(spacing: 10) {
                ProgressView(value: store.fillFraction)
                    .progressViewStyle(.linear)
                    .tint(WaterVisionTheme.water)

                Text("\(store.completionPercent)%")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.78))
            }
            .frame(maxWidth: 360)

            Text("of 64 oz goal")
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(.white.opacity(0.48))
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(Int(store.todayTotal.rounded())) ounces consumed today, \(store.completionPercent) percent of a 64 ounce goal")
    }

    private var controls: some View {
        HStack(spacing: 30) {
            glassButton(
                systemName: "minus",
                label: "Remove 19 ounces",
                isDisabled: !store.hasSyncedWithPhone || store.todayTotal == 0,
                action: store.removeGlass
            )

            VStack(spacing: 8) {
                Image(systemName: "waterbottle.fill")
                    .font(.system(size: 30, weight: .semibold))
                    .foregroundStyle(WaterVisionTheme.water)

                Text("Regular glass")
                    .font(.system(size: 17, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(width: 170)

            glassButton(
                systemName: "plus",
                label: "Add 19 ounces",
                isDisabled: !store.hasSyncedWithPhone,
                action: store.addGlass
            )
        }
    }

    private func glassButton(
        systemName: String,
        label: String,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(.white.opacity(isDisabled ? 0.25 : 0.92))
                .frame(width: 98, height: 98)
                .background(.white.opacity(isDisabled ? 0.06 : 0.14), in: Circle())
                .overlay {
                    Circle()
                        .stroke(.white.opacity(isDisabled ? 0.05 : 0.16), lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .accessibilityLabel(label)
    }
}

private enum WaterVisionTheme {
    static let water = Color(red: 0.30, green: 0.60, blue: 1.0)
}
