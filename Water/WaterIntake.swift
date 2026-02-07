//
//  WaterIntake.swift
//  Water
//
//  Created by Quincy Obeng on 2/6/26.
//

import Foundation
import SwiftData

@Model
final class WaterIntake {
    var amount: Double // in ounces
    var timestamp: Date
    
    init(amount: Double, timestamp: Date = .now) {
        self.amount = amount
        self.timestamp = timestamp
    }
}

@Model
final class WaterGoal {
    var dailyGoal: Double // in ounces
    var lastUpdated: Date
    
    init(dailyGoal: Double = 64, lastUpdated: Date = .now) {
        self.dailyGoal = dailyGoal
        self.lastUpdated = lastUpdated
    }
}
