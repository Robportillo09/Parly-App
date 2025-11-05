//
//  FirestoreService.swift
//  Parly
//
//  Created by Robert Portillo on 10/31/25.
//

import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

struct UserStats: Codable {
    var averageScore: Double
    var handicap: Double
    var bestScore: Int
    var worstScore: Int
    var handicapIndex: Double
    var fairwaysHit: Double
    var greensInReg: Double
    var puttsPerRound: Double
    var mostRecentRound: Date?

    static var zero: UserStats {
        UserStats(
            averageScore: 0,
            handicap: 0,
            bestScore: 0,
            worstScore: 0,
            handicapIndex: 0,
            fairwaysHit: 0,
            greensInReg: 0,
            puttsPerRound: 0,
            mostRecentRound: nil
        )
    }
}

// NOTE: This file uses the persistence model SavedRound defined in Models.swift, not the gameplay Round in RoundPlayView.swift.

final class FirestoreService: ObservableObject {
    private let db = Firestore.firestore()
    
    private func currentUID() throws -> String {
        if let uid = Auth.auth().currentUser?.uid { return uid }
        throw NSError(domain: "FirestoreService", code: 401, userInfo: [NSLocalizedDescriptionKey: "No user logged in"])
    }

    // MARK: Paths
    private func userDoc(_ uid: String) -> DocumentReference {
        db.collection("users").document(uid)
    }
    private func userDoc() throws -> DocumentReference { db.collection("users").document(try currentUID()) }
    private func roundsCol(_ uid: String) -> CollectionReference {
        userDoc(uid).collection("rounds")
    }
    private func roundsCol() throws -> CollectionReference { try userDoc().collection("rounds") }

    // MARK: Create user doc if missing (optional but nice)
    func ensureUserDocumentExists() async throws {
        let doc = try userDoc()
        let snapshot = try await doc.getDocument()
        if !snapshot.exists {
            try await doc.setData([
                "createdAt": FieldValue.serverTimestamp(),
                "stats": [
                    "averageScore": 0.0,
                    "handicap": 0.0,
                    "bestScore": 0,
                    "worstScore": 0,
                    "handicapIndex": 0.0,
                    "fairwaysHit": 0.0,
                    "greensInReg": 0.0,
                    "puttsPerRound": 0.0,
                    "mostRecentRound": FieldValue.serverTimestamp()
                ]
            ])
        }
    }

    // MARK: Save a round
    func saveRound(_ round: SavedRound) async throws {
        let ref = try roundsCol().document(round.id)
        try await ref.setData([
            "id": round.id,
            "date": Timestamp(date: round.date),
            "course": round.course,
            "score": round.score,
            "fairwaysHit": round.fairwaysHit,
            "greensInReg": round.greensInReg,
            "putts": round.putts
        ])
        try await recomputeStats()
    }

    // MARK: Update a round (no uid param)
    func updateRound(round: SavedRound) async throws {
        let ref = try roundsCol().document(round.id)
        try await ref.setData([
            "id": round.id,
            "date": Timestamp(date: round.date),
            "course": round.course,
            "score": round.score,
            "fairwaysHit": round.fairwaysHit,
            "greensInReg": round.greensInReg,
            "putts": round.putts
        ], merge: true)
        try await recomputeStats()
    }

    // MARK: Delete a round (no uid param)
    func deleteRound(roundID: String) async throws {
        let ref = try roundsCol().document(roundID)
        try await ref.delete()
        try await recomputeStats()
    }

    // MARK: Load all rounds
    func fetchRounds() async throws -> [SavedRound] {
        let snap = try await roundsCol().order(by: "date", descending: true).getDocuments()
        return snap.documents.compactMap { doc in
            let data = doc.data()
            let id = data["id"] as? String ?? doc.documentID
            let ts = data["date"] as? Timestamp
            let date = ts?.dateValue() ?? Date()
            let course = data["course"] as? String ?? ""
            let score = data["score"] as? Int ?? 0
            let fairwaysHit = data["fairwaysHit"] as? Int ?? 0
            let greensInReg = data["greensInReg"] as? Int ?? 0
            let putts = data["putts"] as? Int ?? 0
            return SavedRound(id: id, date: date, course: course, score: score, fairwaysHit: fairwaysHit, greensInReg: greensInReg, putts: putts)
        }
    }

    // MARK: Recompute stats after each save
    func recomputeStats() async throws {
        let rounds = try await fetchRounds()
        guard !rounds.isEmpty else {
            // No rounds: write zeroed stats and mostRecentRound = nil
            try await try userDoc().setData([
                "stats": [
                    "averageScore": 0.0,
                    "handicap": 0.0,
                    "bestScore": 0,
                    "worstScore": 0,
                    "handicapIndex": 0.0,
                    "fairwaysHit": 0.0,
                    "greensInReg": 0.0,
                    "puttsPerRound": 0.0,
                    "mostRecentRound": FieldValue.delete()
                ]
            ], merge: true)
            return
        }

        // Aggregate basic stats
        let scores = rounds.map { $0.score }
        let averageScore = Double(scores.reduce(0, +)) / Double(rounds.count)
        let bestScore = scores.min() ?? 0
        let worstScore = scores.max() ?? 0

        let totalFairways = rounds.map { $0.fairwaysHit }.reduce(0, +)
        let totalGreens = rounds.map { $0.greensInReg }.reduce(0, +)
        let totalPutts = rounds.map { $0.putts }.reduce(0, +)

        // If SavedRound later includes attempts/holes, replace denominators accordingly
        let holesCount = rounds.count * 18
        let fairwaysHitPct = holesCount > 0 ? (Double(totalFairways) / Double(holesCount)) : 0.0
        let greensInRegPct = holesCount > 0 ? (Double(totalGreens) / Double(holesCount)) : 0.0
        let puttsPerRound = Double(totalPutts) / Double(rounds.count)

        // TODO: Replace placeholder with WHS differential formula once courseRating and slope are added to SavedRound
        // differential = ((score - courseRating) * 113) / slope
        let handicapIndex = (Double(bestScore) > 0) ? max(0.0, Double(bestScore) - 72.0) : 0.0
        let handicap = handicapIndex

        let mostRecent = rounds.max(by: { $0.date < $1.date })?.date

        var payload: [String: Any] = [
            "averageScore": averageScore,
            "handicap": handicap,
            "bestScore": bestScore,
            "worstScore": worstScore,
            "handicapIndex": handicapIndex,
            "fairwaysHit": fairwaysHitPct,
            "greensInReg": greensInRegPct,
            "puttsPerRound": puttsPerRound
        ]
        if let mr = mostRecent { payload["mostRecentRound"] = Timestamp(date: mr) } else { payload["mostRecentRound"] = FieldValue.delete() }

        try await try userDoc().setData(["stats": payload], merge: true)
    }

    // MARK: Read stats
    func fetchStats() async throws -> UserStats {
        let snap = try await try userDoc().getDocument()
        guard let dict = snap.data()?["stats"] as? [String: Any] else {
            return .zero
        }
        let mostRecent: Date? = (dict["mostRecentRound"] as? Timestamp)?.dateValue()
        return UserStats(
            averageScore: dict["averageScore"] as? Double ?? 0,
            handicap: dict["handicap"] as? Double ?? 0,
            bestScore: dict["bestScore"] as? Int ?? 0,
            worstScore: dict["worstScore"] as? Int ?? 0,
            handicapIndex: dict["handicapIndex"] as? Double ?? 0,
            fairwaysHit: dict["fairwaysHit"] as? Double ?? 0,
            greensInReg: dict["greensInReg"] as? Double ?? 0,
            puttsPerRound: dict["puttsPerRound"] as? Double ?? 0,
            mostRecentRound: mostRecent
        )
    }

    func saveStats(stats: UserStats) async throws {
        var payload: [String: Any] = [
            "averageScore": stats.averageScore,
            "handicap": stats.handicap,
            "bestScore": stats.bestScore,
            "worstScore": stats.worstScore,
            "handicapIndex": stats.handicapIndex,
            "fairwaysHit": stats.fairwaysHit,
            "greensInReg": stats.greensInReg,
            "puttsPerRound": stats.puttsPerRound
        ]
        if let mr = stats.mostRecentRound {
            payload["mostRecentRound"] = Timestamp(date: mr)
        }
        try await try userDoc().setData(["stats": payload], merge: true)
    }

    // helpers to keep numbers pretty
    private func round1(_ x: Double) -> Double { (x * 10).rounded() / 10 }
    private func round2(_ x: Double) -> Double { (x * 100).rounded() / 100 }
}

