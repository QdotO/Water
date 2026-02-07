//
//  RemindersView.swift
//  Water
//
//  Created by Quincy Obeng on 2/6/26.
//

import SwiftUI

struct RemindersView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var manager = NotificationManager.shared

    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.14, green: 0.08, blue: 0.82),
                    Color(red: 0.08, green: 0.04, blue: 0.50)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("Reminders")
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
                .padding(.horizontal, 24)
                .padding(.top, 20)
                .padding(.bottom, 8)

                if !manager.isAuthorized {
                    // Permission prompt
                    permissionCard
                        .padding(.horizontal, 20)
                        .padding(.top, 16)
                }

                ScrollView {
                    VStack(spacing: 14) {
                        // Morning
                        ReminderCard(
                            icon: "sunrise.fill",
                            iconColor: Color(red: 1.0, green: 0.75, blue: 0.3),
                            title: "Morning",
                            subtitle: "Start your day hydrated",
                            isEnabled: Binding(
                                get: { manager.morningEnabled },
                                set: { newVal in
                                    manager.morningEnabled = newVal
                                    if newVal && !manager.isAuthorized {
                                        manager.requestPermission()
                                    }
                                }
                            ),
                            time: Binding(
                                get: { manager.morningTime },
                                set: { manager.morningTime = $0 }
                            )
                        )

                        // Midday
                        ReminderCard(
                            icon: "sun.max.fill",
                            iconColor: Color(red: 1.0, green: 0.6, blue: 0.2),
                            title: "Midday",
                            subtitle: "Keep the momentum going",
                            isEnabled: Binding(
                                get: { manager.middayEnabled },
                                set: { newVal in
                                    manager.middayEnabled = newVal
                                    if newVal && !manager.isAuthorized {
                                        manager.requestPermission()
                                    }
                                }
                            ),
                            time: Binding(
                                get: { manager.middayTime },
                                set: { manager.middayTime = $0 }
                            )
                        )

                        // Evening
                        ReminderCard(
                            icon: "sunset.fill",
                            iconColor: Color(red: 0.8, green: 0.5, blue: 1.0),
                            title: "Afternoon",
                            subtitle: "Wind down with water",
                            isEnabled: Binding(
                                get: { manager.eveningEnabled },
                                set: { newVal in
                                    manager.eveningEnabled = newVal
                                    if newVal && !manager.isAuthorized {
                                        manager.requestPermission()
                                    }
                                }
                            ),
                            time: Binding(
                                get: { manager.eveningTime },
                                set: { manager.eveningTime = $0 }
                            )
                        )
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 16)
                    .padding(.bottom, 40)
                }
            }
        }
        .onAppear {
            manager.checkAuthorization()
        }
        .presentationDragIndicator(.visible)
    }

    // MARK: - Permission Card
    private var permissionCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "bell.badge.fill")
                .font(.system(size: 32))
                .foregroundColor(Color(red: 0.4, green: 0.65, blue: 1.0))

            Text("Enable Notifications")
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundColor(.white)

            Text("Allow notifications so we can remind you to stay hydrated throughout the day.")
                .font(.system(size: 14, weight: .regular, design: .rounded))
                .foregroundColor(.white.opacity(0.5))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            Button {
                manager.requestPermission()
            } label: {
                Text("Allow Notifications")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundColor(Color(red: 0.14, green: 0.08, blue: 0.82))
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(Capsule().fill(Color.white.opacity(0.9)))
            }
            .padding(.horizontal, 16)
        }
        .padding(24)
        .background(
            RoundedRectangle(cornerRadius: 22)
                .fill(Color.white.opacity(0.08))
                .overlay(
                    RoundedRectangle(cornerRadius: 22)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }
}

// MARK: - Reminder Card
struct ReminderCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    @Binding var isEnabled: Bool
    @Binding var time: Date

    @State private var isExpanded = false

    var body: some View {
        VStack(spacing: 0) {
            // Main row
            HStack(spacing: 14) {
                // Icon
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(iconColor)
                    .frame(width: 42, height: 42)
                    .background(iconColor.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                // Text
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundColor(.white)
                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular, design: .rounded))
                        .foregroundColor(.white.opacity(0.4))
                }

                Spacer()

                // Toggle
                Toggle("", isOn: $isEnabled)
                    .labelsHidden()
                    .tint(Color(red: 0.4, green: 0.65, blue: 1.0))
            }
            .contentShape(Rectangle())
            .onTapGesture {
                if isEnabled {
                    withAnimation(.spring(response: 0.35)) {
                        isExpanded.toggle()
                    }
                }
            }

            // Time picker (expanded)
            if isEnabled && isExpanded {
                Divider()
                    .background(Color.white.opacity(0.08))
                    .padding(.vertical, 10)

                DatePicker(
                    "Time",
                    selection: $time,
                    displayedComponents: .hourAndMinute
                )
                .datePickerStyle(.wheel)
                .labelsHidden()
                .colorScheme(.dark)
                .frame(height: 140)
                .clipped()
            } else if isEnabled {
                // Show selected time as a tappable chip
                HStack {
                    Spacer()
                    Button {
                        withAnimation(.spring(response: 0.35)) {
                            isExpanded = true
                        }
                    } label: {
                        Text(time, format: .dateTime.hour().minute())
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                            .foregroundColor(Color(red: 0.4, green: 0.65, blue: 1.0))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(Color(red: 0.4, green: 0.65, blue: 1.0).opacity(0.12))
                            )
                    }
                }
                .padding(.top, 8)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Color.white.opacity(isEnabled ? 0.08 : 0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(isEnabled ? 0.1 : 0.04), lineWidth: 1)
                )
        )
        .animation(.spring(response: 0.35), value: isEnabled)
    }
}

#Preview {
    RemindersView()
}
