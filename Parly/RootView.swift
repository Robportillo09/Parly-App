//
//  RootView.swift
//  Parly
//
//  Created by Robert Portillo on 10/30/25.
//

import SwiftUI

struct RootView: View {
    @State private var showSplash = true

    var body: some View {
        ZStack {
            ContentView()  // your main app view

            if showSplash {
                StartUpScreen()
                    .transition(.opacity)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                            withAnimation {
                                showSplash = false
                            }
                        }
                    }
            }
        }
    }
}
