//
//  StatsViewModel.swift
//  Parly
//
//  Created by Robert Portillo on 10/31/25.
//

import Foundation
import Combine
import FirebaseAuth
import FirebaseFirestore

// Use unqualified `UserStats` to avoid ambiguity across modules exporting `Parly.UserStats`.
// Ensure `UserStats` resolves to the concrete model type used by FirestoreService.fetchStats(uid:) .

@MainActor
final class StatsViewModel: ObservableObject {
    @Published var stats: UserStats?
    @Published var rounds: [SavedRound] = []
    @Published var isLoading: Bool = false

    private let service = FirestoreService()

    func loadAll() async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await service.ensureUserDocumentExists()
            async let roundsTask = service.fetchRounds()
            async let statsTask = service.fetchStats()
            let (rounds, stats) = try await (roundsTask, statsTask)
            self.rounds = rounds
            self.stats = stats
        } catch {
            print("❌ loadAll error: \(error)")
        }
    }

    func saveRound(round: SavedRound) async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await service.saveRound(round)
            await loadAll()
            print("✅ Round saved.")
        } catch {
            print("❌ saveRound error: \(error)")
        }
    }
    
    func updateRound(round: SavedRound) async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await service.updateRound(round: round)
            await loadAll()
            print("✅ Round updated.")
        } catch {
            print("❌ updateRound error: \(error)")
        }
    }

    func deleteRound(roundID: String) async {
        isLoading = true
        defer { isLoading = false }
        do {
            try await service.deleteRound(roundID: roundID)
            await loadAll()
            print("✅ Round deleted.")
        } catch {
            print("❌ deleteRound error: \(error)")
        }
    }
}

