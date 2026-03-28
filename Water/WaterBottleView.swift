//
//  WaterBottleView.swift
//  Water
//
//  Created by Quincy Obeng on 2/6/26.
//

import SwiftUI

struct WaterBottleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        let cornerRadius: CGFloat = 16
        let neckWidth: CGFloat = w * 0.35
        let neckHeight: CGFloat = h * 0.06
        let shoulderHeight: CGFloat = h * 0.04
        let neckX = (w - neckWidth) / 2

        // Neck top-left
        path.move(to: CGPoint(x: neckX, y: 0))
        // Neck top-right
        path.addLine(to: CGPoint(x: neckX + neckWidth, y: 0))
        // Neck right side down
        path.addLine(to: CGPoint(x: neckX + neckWidth, y: neckHeight))
        // Shoulder right
        path.addQuadCurve(
            to: CGPoint(x: w, y: neckHeight + shoulderHeight + cornerRadius),
            control: CGPoint(x: w, y: neckHeight)
        )
        // Body right side
        path.addLine(to: CGPoint(x: w, y: h - cornerRadius))
        // Bottom-right corner
        path.addQuadCurve(
            to: CGPoint(x: w - cornerRadius, y: h),
            control: CGPoint(x: w, y: h)
        )
        // Bottom
        path.addLine(to: CGPoint(x: cornerRadius, y: h))
        // Bottom-left corner
        path.addQuadCurve(
            to: CGPoint(x: 0, y: h - cornerRadius),
            control: CGPoint(x: 0, y: h)
        )
        // Body left side
        path.addLine(to: CGPoint(x: 0, y: neckHeight + shoulderHeight + cornerRadius))
        // Shoulder left
        path.addQuadCurve(
            to: CGPoint(x: neckX, y: neckHeight),
            control: CGPoint(x: 0, y: neckHeight)
        )
        path.closeSubpath()
        return path
    }
}

struct WaterFillShape: Shape {
    var fillFraction: CGFloat // 0...1

    var animatableData: CGFloat {
        get { fillFraction }
        set { fillFraction = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let bottlePath = WaterBottleShape().path(in: rect)
        let fillHeight = rect.height * (1 - fillFraction)
        let clipRect = CGRect(x: 0, y: fillHeight, width: rect.width, height: rect.height - fillHeight)
        var path = Path()
        path.addPath(bottlePath)
        path = Path(path.cgPath.intersection(Path(clipRect).cgPath))
        return path
    }
}

/// Water fill with a physically-simulated surface driven by device motion.
struct WaterFillWithWaveShape: Shape {
    var fillFraction: CGFloat
    var surfaceOffsets: [CGFloat]

    var animatableData: CGFloat {
        get { fillFraction }
        set { fillFraction = newValue }
    }

    func path(in rect: CGRect) -> Path {
        guard fillFraction > 0 else { return Path() }

        let bottlePath = WaterBottleShape().path(in: rect)
        let fillY = rect.height * (1 - fillFraction)
        let count = surfaceOffsets.count

        var waterPath = Path()
        waterPath.move(to: CGPoint(x: 0, y: rect.height))
        waterPath.addLine(to: CGPoint(x: rect.width, y: rect.height))

        // Build surface from right to left using pre-computed offsets
        if count > 1 {
            // Right edge
            let lastOffset = surfaceOffsets[count - 1]
            waterPath.addLine(to: CGPoint(x: rect.width, y: fillY + lastOffset))

            // Smooth Catmull-Rom-like curve through surface points (right → left)
            for i in stride(from: count - 2, through: 0, by: -1) {
                let x0 = CGFloat(i) / CGFloat(count - 1) * rect.width
                let y0 = fillY + surfaceOffsets[i]

                let x1 = CGFloat(i + 1) / CGFloat(count - 1) * rect.width
                let y1 = fillY + surfaceOffsets[i + 1]

                let cpX = (x0 + x1) / 2
                waterPath.addQuadCurve(
                    to: CGPoint(x: x0, y: y0),
                    control: CGPoint(x: cpX, y: y1)
                )
            }
        } else {
            waterPath.addLine(to: CGPoint(x: rect.width, y: fillY))
            waterPath.addLine(to: CGPoint(x: 0, y: fillY))
        }

        waterPath.closeSubpath()
        return Path(waterPath.cgPath.intersection(bottlePath.cgPath))
    }
}

struct WaterBottleView: View {
    let fillFraction: Double // 0...1
    var surfaceOffsets: [CGFloat] = []

    var body: some View {
        ZStack {
            // Glass bottle outline
            WaterBottleShape()
                .stroke(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.5),
                            Color.white.opacity(0.15)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )

            // Glass body background
            WaterBottleShape()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.08),
                            Color.white.opacity(0.03)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Water fill
            WaterFillWithWaveShape(
                fillFraction: min(max(fillFraction, 0), 1),
                surfaceOffsets: surfaceOffsets
            )
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.3, green: 0.6, blue: 1.0).opacity(0.7),
                            Color(red: 0.2, green: 0.4, blue: 0.95).opacity(0.85)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )

            // Glare / reflection
            WaterBottleShape()
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.25),
                            Color.clear
                        ],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )
                .mask(
                    HStack {
                        Rectangle()
                            .frame(width: 30)
                        Spacer()
                    }
                )

            // Cap
            VStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(red: 0.15, green: 0.15, blue: 0.2))
                    .frame(width: 50, height: 18)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )
                    .offset(y: -4)
                Spacer()
            }

            // Small logo circle
            VStack {
                HStack {
                    Circle()
                        .fill(Color.white.opacity(0.15))
                        .frame(width: 28, height: 28)
                        .overlay(
                            Image(systemName: "drop.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white.opacity(0.6))
                        )
                        .padding(.leading, 16)
                        .padding(.top, 50)
                    Spacer()
                }
                Spacer()
            }
        }
    }
}

#Preview {
    ZStack {
        Color(red: 0.15, green: 0.1, blue: 0.85)
            .ignoresSafeArea()
        WaterBottleView(fillFraction: 0.36)
            .frame(width: 160, height: 380)
    }
}
