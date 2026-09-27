import SwiftUI

enum WaterTrackingProgress {
    static func remainingFraction(consumed: Double, goal: Double) -> Double {
        guard goal > 0 else { return 0 }
        return max(0, min(1, 1 - consumed / goal))
    }
}
