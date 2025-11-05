//
//  StartUpScreen.swift
//  Parly
//
//  Created by Robert Portillo on 10/30/25.
//

import SwiftUI

struct StartUpScreen: View {
    @State private var opacity: Double = 0.0
    @State private var scale: CGFloat = 0.9

    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()

            Image("Logo")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 320, maxHeight: 220)
                .scaleEffect(scale)
                .opacity(opacity)
                .onAppear {
                    // Fade and scale in
                    withAnimation(.easeInOut(duration: 0)) {
                        opacity = 1.0
                        scale = 1.05
                    }

                    // Hold and fade/scale out after 3.5 seconds
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                        withAnimation(.easeInOut(duration: 1.5)) {
                            opacity = 0.0
                            scale = 1.0
                        }
                    }
                }
        }
    }
}

#Preview {
    StartUpScreen()
}

