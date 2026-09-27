//
//  GoalEditorView.swift
//  Water
//
//  Created by Quincy Obeng on 2/6/26.
//

import SwiftUI
import SwiftData

struct GoalEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var goals: [WaterGoal]

    @State private var goalValue: Double = 64

    private var currentGoal: WaterGoal? {
        goals.first
    }

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    WaterTheme.olive,
                    WaterTheme.oliveDeep
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 32) {
                // Header
                HStack {
                    Text("Daily Goal")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundColor(.white)

                    Spacer()

                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white.opacity(0.7))
                            .frame(width: 36, height: 36)
                            .background(Color.white.opacity(0.12))
                            .clipShape(Circle())
                    }
                }
                .padding(.top, 20)

                Spacer()

                // Big number display
                VStack(spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        Text("\(Int(goalValue))")
                            .font(.system(size: 80, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .contentTransition(.numericText())
                        Text("oz")
                            .font(.system(size: 28, weight: .semibold, design: .rounded))
                            .foregroundColor(.white.opacity(0.6))
                    }
                    Text("per day")
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                }

                // Quick preset buttons
                HStack(spacing: 12) {
                    ForEach([32, 48, 64, 96, 128], id: \.self) { preset in
                        Button {
                            withAnimation(.spring(response: 0.3)) {
                                goalValue = Double(preset)
                            }
                        } label: {
                            Text("\(preset)")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundColor(goalValue == Double(preset) ? WaterTheme.oliveDeep : .white.opacity(0.7))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(
                                    Capsule()
                                        .fill(goalValue == Double(preset) ? WaterTheme.canvas : Color.white.opacity(0.1))
                                )
                        }
                    }
                }

                // Slider
                VStack(spacing: 8) {
                    Slider(value: $goalValue, in: 16...160, step: 4)
                        .tint(WaterTheme.goldLight)

                    HStack {
                        Text("16oz")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.3))
                        Spacer()
                        Text("160oz")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.3))
                    }
                }

                Spacer()

                // Save button
                Button {
                    saveGoal()
                    dismiss()
                } label: {
                    Text("Save Goal")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(WaterTheme.oliveDeep)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(
                            Capsule()
                                .fill(WaterTheme.goldLight)
                        )
                }
                .padding(.bottom, 20)
            }
            .padding(.horizontal, 24)
        }
        .onAppear {
            if let goal = currentGoal {
                goalValue = goal.dailyGoal
            }
        }
        .presentationDragIndicator(.visible)
        .tint(WaterTheme.gold)
        .preferredColorScheme(.dark)
    }

    private func saveGoal() {
        if let goal = currentGoal {
            goal.dailyGoal = goalValue
            goal.lastUpdated = .now
        } else {
            let goal = WaterGoal(dailyGoal: goalValue)
            modelContext.insert(goal)
        }

        try? modelContext.save()
        WaterWatchConnectivityManager.shared.syncTodayTotal()
        WaterCloudSyncCoordinator.shared.publishSnapshot()

        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
    }
}

#Preview {
    GoalEditorView()
        .modelContainer(for: [WaterIntake.self, WaterGoal.self], inMemory: true)
}
