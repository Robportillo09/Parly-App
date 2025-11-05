//
//  StatsProvider.swift
//  Parly
//
//  Created by Robert Portillo on 11/01/25.
//

import Foundation
import SwiftUI

@MainActor
final class StatsProvider: ObservableObject {
    @Published var viewModel = StatsViewModel()

    func refresh() async {
        await viewModel.loadAll()
    }

    func clear() {
        viewModel.rounds = []
        viewModel.stats = nil
    }
}
