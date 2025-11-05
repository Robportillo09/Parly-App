//
//  Models.swift
//  Parly
//
//  Created by Robert Portillo on 10/31/25.
//

import Foundation

struct SavedRound: Identifiable, Codable {
    var id: String = UUID().uuidString
    var date: Date
    var course: String
    var score: Int
    var fairwaysHit: Int
    var greensInReg: Int
    var putts: Int
}

// DEPRECATED: Legacy stats model kept temporarily to avoid breaking references.
// Prefer the FirestoreService.UserStats definition used across the app.
@available(*, deprecated, message: "Use Firestore-backed UserStats instead.")
struct LegacyUserStats: Codable {
    var averageScore: Double
    var handicap: Double           // based on last 5 rounds (simple version)
    var bestScore: Int
    var worstScore: Int
    var totalFairwaysHit: Int
    var totalGreensInReg: Int
    var averagePuttsPerRound: Double
    var roundsCount: Int
}

