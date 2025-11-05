import Foundation
import SwiftUI

// A lightweight view model to be shared via EnvironmentObject
final class StatsViewModel: ObservableObject {
    // Add any published properties your UI needs
    @Published var lastUpdated: Date? = nil
    @Published var isLoading: Bool = false

    // Example stats placeholders; replace with real data as needed
    @Published var averageScore: Double? = nil
    @Published var handicapIndex: Double? = nil

    func reset() {
        lastUpdated = nil
        isLoading = false
        averageScore = nil
        handicapIndex = nil
    }
}

// Provider object owned by ContentView via @StateObject
final class StatsProvider: ObservableObject {
    // Expose a view model to the view hierarchy
    @Published var viewModel = StatsViewModel()

    // Async refresh entry point used by ContentView
    @MainActor
    func refresh() async {
        // Simulate loading work; replace with real fetch logic
        viewModel.isLoading = true
        defer { viewModel.isLoading = false }

        // Perform async work off the main thread
        await withCheckedContinuation { continuation in
            DispatchQueue.global().asyncAfter(deadline: .now() + 0.2) {
                continuation.resume()
            }
        }

        // Update sample data
        viewModel.lastUpdated = Date()
        // Keep placeholder values; real implementation should compute/fetch these
        // viewModel.averageScore = ...
        // viewModel.handicapIndex = ...
    }

    @MainActor
    func clear() {
        viewModel.reset()
    }
}
