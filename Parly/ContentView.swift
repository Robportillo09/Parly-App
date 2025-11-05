//
//  ContentView.swift
//  Parly
//
//  Created by Robert Portillo on 10/22/25
//

import SwiftUI
import Contacts
import Foundation
import Photos
import FirebaseAuth
// RoundPlayView is defined in its own file

struct Course: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let city: String
    let state: String
    let par: Int
    let slope: Int
    let rating: Double
    let holes: Int
}

private struct GoHomeActionEnvKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

private extension EnvironmentValues {
    var goHomeAction: () -> Void {
        get { self[GoHomeActionEnvKey.self] }
        set { self[GoHomeActionEnvKey.self] = newValue }
    }
}

private struct StartRoundOverlayEnvKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

private extension EnvironmentValues {
    var startRoundOverlay: () -> Void {
        get { self[StartRoundOverlayEnvKey.self] }
        set { self[StartRoundOverlayEnvKey.self] = newValue }
    }
}

private struct OpenSettingsEnvKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

private extension EnvironmentValues {
    var openSettings: () -> Void {
        get { self[OpenSettingsEnvKey.self] }
        set { self[OpenSettingsEnvKey.self] = newValue }
    }
}

private enum Route: Hashable {
    case settings
    case logRoundLanding
}

struct ContentView: View {
    @StateObject private var statsProvider = Parly.StatsProvider()
    
    private enum Tab: Hashable { case home, play, social, profile }
    @State private var selectedTab: Tab = .home
    @State private var showSplash: Bool = false

    @State private var showStartingOverlay: Bool = false
    @State private var startingOverlayActive: Bool = false
    @State private var navPath = SwiftUI.NavigationPath()

    init() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .systemBackground
        appearance.shadowColor = UIColor.black.withAlphaComponent(0.1)
        appearance.shadowImage = UIImage()
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }

    var body: some View {
        NavigationStack(path: $navPath) {
            ZStack {
                // Main app content
                TabView(selection: $selectedTab) {
                    HomeView(onAddTeeTime: { selectedTab = .play })
                        .tabItem {
                            Image(systemName: "house")
                            Text("Home")
                        }
                        .tag(Tab.home)

                    PlayView()
                        .tabItem {
                            Image(systemName: "play")
                            Text("Play")
                        }
                        .tag(Tab.play)

                    SocialView()
                        .tabItem {
                            Image(systemName: "person.2")
                            Text("Social")
                        }
                        .tag(Tab.social)

                    ProfileView()
                        .tabItem {
                            Image(systemName: "person")
                            Text("Profile")
                        }
                        .tag(Tab.profile)
                }
                .tint(.black)
                .toolbarBackground(.visible, for: .tabBar)
                .toolbarBackground(Color.white, for: .tabBar)
                // Usage in any view:
                // @Environment(\.goHomeAction) private var goHomeAction
                // Button("Back to home") { goHomeAction() }
                .environment(\.goHomeAction, { selectedTab = .home })
                .environment(\.startRoundOverlay, {
                    guard !showStartingOverlay else { return }
                    showStartingOverlay = true
                })
                .environmentObject(statsProvider.viewModel)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .settings:
                        SettingsView()
                    case .logRoundLanding:
                        EnterRoundView()
                    }
                }
                .navigationDestination(for: Course.self) { course in
                    CourseDetailView(
                        name: course.name,
                        city: course.city,
                        state: course.state,
                        fallbackPar: course.par,
                        fallbackRating: course.rating,
                        fallbackSlope: course.slope
                    )
                }

                // Starting Round overlay
                if showStartingOverlay {
                    StartingRoundOverlay(isVisible: $showStartingOverlay)
                        .transition(.opacity)
                        .zIndex(0.9)
                }
            }
        }
        .environment(\.openSettings, { navPath.append(Route.settings) })
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { navPath.append(Route.settings) }) {
                    Image(systemName: "gearshape")
                        .font(.headline)
                        .foregroundStyle(Color.hex(0x0D1B2A))
                }
            }
        }
        .task {
            if Auth.auth().currentUser != nil {
                await statsProvider.refresh()
            } else {
                statsProvider.clear()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name.AuthStateDidChange)) { _ in
            Task { @MainActor in
                if Auth.auth().currentUser != nil {
                    await statsProvider.refresh()
                } else {
                    statsProvider.clear()
                }
            }
        }
    }
}

private struct SplashView: View {
    @State private var appear = false

    // Color sampled to resemble the screenshot's off-white background
    private let background = Color(red: 0.94, green: 0.95, blue: 0.93) // approx #EFF0ED

    var body: some View {
        ZStack {
            background
                .ignoresSafeArea()

            VStack(spacing: 8) {
                Text("Parly")
                    .font(.system(size: 64, weight: .heavy, design: .default))
                    .tracking(-0.5)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                    .accessibilityIdentifier("SplashTitle")

                Text("Designed for golfers.")
                    .font(.system(size: 18, weight: .medium, design: .default))
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("SplashSubtitle")
            }
            .multilineTextAlignment(.center)
            .opacity(appear ? 1 : 0)
            .scaleEffect(appear ? 1.0 : 0.98)
            .animation(.easeOut(duration: 0.45), value: appear)
        }
        .onAppear { appear = true }
    }
}

private struct StartingRoundOverlay: View {
    @Binding var isVisible: Bool
    @State private var appear: Bool = false

    var body: some View {
        ZStack {
            // Dim background to focus attention
            Color.black.opacity(0.15)
                .ignoresSafeArea()
                .transition(.opacity)

            // Animated label
            StartingRoundLabel()
                .offset(x: appear ? 0 : -60)
                .opacity(appear ? 1 : 0)
                .animation(.easeOut(duration: 0.5), value: appear)
        }
        .onAppear {
            appear = true
            // Keep for ~3 seconds then fade away
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                withAnimation(.easeInOut(duration: 0.4)) {
                    appear = false
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    isVisible = false
                }
            }
        }
    }
}

private struct StartingRoundLabel: View {
    var body: some View {
        Text("Starting Round")
            .font(.system(size: 28, weight: .heavy, design: .default))
            .italic()
            .tracking(-0.3)
            .foregroundStyle(Color.hex(0x0D1B2A))
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(
                Capsule(style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.12), radius: 12, x: 0, y: 6)
            )
            .accessibilityIdentifier("StartingRoundLabel")
    }
}

private struct HomeView: View {
    var onAddTeeTime: () -> Void = {}

    @AppStorage("nextTeeTimeJSON") private var nextTeeTimeJSON: String = ""

    @AppStorage("recentRoundJSON") private var recentRoundJSON: String = ""

    @AppStorage("completedRoundsJSON") private var completedRoundsJSON: String = ""

    private struct CompletedRound: Codable, Equatable, Hashable {
        var date: Date
        var courseName: String
        var teesName: String
        var totalStrokes: Int // 18-hole total (or two 9s combined externally)
        var courseRating: Double // e.g., 72.0
        var slopeRating: Int // e.g., 130
    }

    @Environment(\.startRoundOverlay) private var startRoundOverlay

    private struct TeeTime: Codable, Equatable, Hashable {
        var courseName: String
        var city: String
        var state: String
        var date: Date
        var par: Int?
        var slope: Int?
        var rating: Double?
    }

    private struct RecentRound: Codable, Equatable, Hashable {
        var courseName: String
        var date: Date
        var score: Int
        var toPar: Int
        var note: String?
    }

    private var nextTeeTime: TeeTime? {
        get {
            guard !nextTeeTimeJSON.isEmpty, let data = nextTeeTimeJSON.data(using: .utf8) else { return nil }
            return try? JSONDecoder().decode(TeeTime.self, from: data)
        }
        nonmutating set {
            if let newValue = newValue, let data = try? JSONEncoder().encode(newValue), let json = String(data: data, encoding: .utf8) {
                nextTeeTimeJSON = json
            } else {
                nextTeeTimeJSON = ""
            }
        }
    }

    private var recentRound: RecentRound? {
        get {
            guard !recentRoundJSON.isEmpty, let data = recentRoundJSON.data(using: .utf8) else { return nil }
            return try? JSONDecoder().decode(RecentRound.self, from: data)
        }
        nonmutating set {
            if let newValue = newValue, let data = try? JSONEncoder().encode(newValue), let json = String(data: data, encoding: .utf8) {
                recentRoundJSON = json
            } else {
                recentRoundJSON = ""
            }
        }
    }

    private var completedRounds: [CompletedRound] {
        get {
            guard !completedRoundsJSON.isEmpty, let data = completedRoundsJSON.data(using: .utf8) else { return [] }
            return (try? JSONDecoder().decode([CompletedRound].self, from: data)) ?? []
        }
        nonmutating set {
            if let data = try? JSONEncoder().encode(newValue), let json = String(data: data, encoding: .utf8) {
                completedRoundsJSON = json
            } else {
                completedRoundsJSON = ""
            }
        }
    }

    // Function A: Average Score from all completed 18-hole rounds (up to last 20)
    private func averageScore() -> Double? {
        let eligible = Array(completedRounds.sorted { $0.date > $1.date }.prefix(20))
        guard !eligible.isEmpty else { return nil }
        let total = eligible.reduce(0) { $0 + $1.totalStrokes }
        return Double(total) / Double(eligible.count)
    }

    // Function B: Handicap Index (WHS-style approximation)
    // Score Differential per round: (AdjustedGrossScore - CourseRating) * 113 / Slope
    // Use lowest-N of last up to 20 eligible rounds, then average and * 0.96, rounded to 1 decimal
    private func handicapIndex() -> Double? {
        let eligible = Array(completedRounds.sorted { $0.date > $1.date }.prefix(20))
        guard !eligible.isEmpty else { return nil }
        let differentials: [Double] = eligible.map { round in
            let sd = (Double(round.totalStrokes) - round.courseRating) * 113.0 / Double(max(round.slopeRating, 55))
            return sd
        }
        let n = lowestNCount(for: differentials.count)
        guard n > 0 else { return nil }
        let lowest = Array(differentials.sorted().prefix(n))
        let avg = lowest.reduce(0.0, +) / Double(lowest.count)
        let hi = avg * 0.96
        return (hi * 10).rounded() / 10 // one decimal
    }

    private func lowestNCount(for roundsCount: Int) -> Int {
        switch roundsCount {
        case 20: return 8
        case 18...19: return 7
        case 16...17: return 6
        case 14...15: return 5
        case 12...13: return 4
        case 10...11: return 3
        case 8...9: return 2
        case 6...7: return 2
        case 3...5: return 1
        default: return 0
        }
    }

    // MARK: - Best/Worst Gross & Differential
    private func bestGrossRound() -> CompletedRound? {
        let eligible = completedRounds.sorted { $0.date > $1.date } // newest first
        guard !eligible.isEmpty else { return nil }
        return eligible.min { lhs, rhs in
            if lhs.totalStrokes == rhs.totalStrokes { return lhs.date > rhs.date } // prefer most recent tie
            return lhs.totalStrokes < rhs.totalStrokes
        }
    }

    private func worstGrossRound() -> CompletedRound? {
        let eligible = completedRounds.sorted { $0.date > $1.date }
        guard !eligible.isEmpty else { return nil }
        return eligible.max { lhs, rhs in
            if lhs.totalStrokes == rhs.totalStrokes { return lhs.date > rhs.date } // prefer most recent tie
            return lhs.totalStrokes < rhs.totalStrokes
        }
    }

    private func bestDifferentialRound() -> (round: CompletedRound, differential: Double)? {
        let eligible = completedRounds
        guard !eligible.isEmpty else { return nil }
        let withDiffs: [(CompletedRound, Double)] = eligible.map { r in
            let sd = (Double(r.totalStrokes) - r.courseRating) * 113.0 / Double(max(r.slopeRating, 55))
            return (r, sd)
        }
        guard let best = withDiffs.min(by: { a, b in
            if a.1 == b.1 { return a.0.date > b.0.date } // prefer most recent tie
            return a.1 < b.1
        }) else { return nil }
        return best
    }

    private func worstDifferentialRound() -> (round: CompletedRound, differential: Double)? {
        let eligible = completedRounds
        guard !eligible.isEmpty else { return nil }
        let withDiffs: [(CompletedRound, Double)] = eligible.map { r in
            let sd = (Double(r.totalStrokes) - r.courseRating) * 113.0 / Double(max(r.slopeRating, 55))
            return (r, sd)
        }
        guard let worst = withDiffs.max(by: { a, b in
            if a.1 == b.1 { return a.0.date > b.0.date } // prefer most recent tie
            return a.1 < b.1
        }) else { return nil }
        return worst
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                hubCard
                statsRow
                recentRoundSection
                personalRecordsSection
                Spacer(minLength: 16)
            }
            .padding(.horizontal, 24)
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    // MARK: - Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Good Morning, Robert!")
                .font(.system(size: 34, weight: .bold))
                .foregroundStyle(Color.hex(0x0D1B2A))
            Text("Your Round Hub")
                .font(.title3)
                .foregroundStyle(.secondary)
        }
    }

    private var hubCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    if let tt = nextTeeTime {
                        Text(tt.courseName)
                            .font(.headline)
                            .foregroundStyle(Color.hex(0x0D1B2A))
                        HStack(spacing: 6) {
                            Image(systemName: "mappin.and.ellipse")
                            Text("\(tt.city), \(tt.state)")
                        }
                        .font(.subheadline)
                        .foregroundStyle(Color.secondary)
                    } else {
                        Text("No tee time scheduled")
                            .font(.headline)
                            .foregroundStyle(Color.hex(0x0D1B2A))
                        Text("Add a course and time to get started")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Image(systemName: "sun.max.fill")
                    .foregroundStyle(.yellow)
                    .font(.title2)
            }

            if let tt = nextTeeTime {
                HStack(spacing: 24) {
                    HStack(spacing: 8) {
                        Image(systemName: "calendar")
                        Text(tt.date.formatted(date: .abbreviated, time: .shortened))
                    }
                    .font(.subheadline)
                    .foregroundStyle(Color.secondary)

                    HStack(spacing: 8) {
                        Image(systemName: "thermometer")
                        Text("Weather • 72°F")
                    }
                    .font(.subheadline)
                    .foregroundStyle(Color.secondary)

                    Spacer()
                }

                NavigationLink(value: tt) {
                    Text("Start Round")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .foregroundStyle(.white)
                        .background(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
                .simultaneousGesture(TapGesture().onEnded { startRoundOverlay() })

                HStack(spacing: 12) {
                    Button("Clear") { nextTeeTime = nil }
                        .buttonStyle(.bordered)
                        .tint(.red)
                        .buttonBorderShape(.roundedRectangle(radius: 12))
                    Spacer()
                }
                .padding(.top, 2)
            } else {
                Button(action: { onAddTeeTime() }) {
                    Text("Add Tee Time")
                        .fontWeight(.semibold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .foregroundStyle(.white)
                        .background(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 4)
        )
        // Navigation destination from the hub to the RoundPlayView (modified)
        .navigationDestination(for: TeeTime.self) { tt in
            RoundPlayView(
                courseName: tt.courseName,
                city: tt.city,
                state: tt.state,
                teeName: nil,
                fallbackPar: tt.par ?? 72,
                fallbackRating: tt.rating ?? 72.0,
                fallbackSlope: tt.slope ?? 125, holesToPlay: 18
            )
        }
    }

    private var statsRow: some View {
        HStack(spacing: 16) {
            let avg = averageScore()
            statCard(icon: "chart.line.uptrend.xyaxis", title: "Avg Score", value: avg.map { String(format: "%.1f", $0) } ?? "–")
            let hi = handicapIndex()
            statCard(icon: "trophy", title: "Handicap", value: hi.map { String(format: "%.1f", $0) } ?? "–")
        }
    }

    private func statCard(icon: String, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                Text(title)
            }
            .foregroundStyle(Color.secondary)

            Text(value)
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(Color.hex(0x0D1B2A))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
        )
    }

    private var recentRoundSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Round")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(Color.hex(0x0D1B2A))

            // Recent round card
            VStack(alignment: .leading, spacing: 16) {
                if let rr = recentRound {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(rr.courseName)
                                .font(.headline)
                                .foregroundStyle(Color.hex(0x0D1B2A))
                            Text(rr.date.formatted(date: .abbreviated, time: .omitted))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text("\(rr.score)")
                                .font(.system(size: 34, weight: .bold))
                                .foregroundStyle(Color.hex(0x0D1B2A))
                            Text("(\(rr.toPar >= 0 ? "+\(rr.toPar)" : "\(rr.toPar)"))")
                                .foregroundStyle(rr.toPar > 0 ? .red : (rr.toPar < 0 ? .green : .secondary))
                        }
                    }

                    Divider()

                    if let note = rr.note, !note.isEmpty {
                        Text(note)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("No notes for this round.")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    // Fallback when there is no recent round saved
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("No recent round")
                                .font(.headline)
                                .foregroundStyle(Color.hex(0x0D1B2A))
                            Text("Play a round to see it here.")
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "golfclub")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .stroke(Color.black.opacity(0.08), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
            )

            // Log a new round card inside the same section
            NavigationLink(value: Route.logRoundLanding) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle().fill(Color.black)
                        Image(systemName: "pencil")
                            .foregroundStyle(.white)
                    }
                    .frame(width: 40, height: 40)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Log a new round")
                            .font(.headline)
                            .foregroundStyle(Color.hex(0x0D1B2A))
                        Text("Pick a course or enter details manually")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .stroke(Color.black.opacity(0.08), lineWidth: 1)
                        )
                        .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var personalRecordsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Personal Records")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(Color.hex(0x0D1B2A))

            HStack(spacing: 16) {
                let best = bestGrossRound()
                recordCard(
                    title: "Best Score",
                    value: best.map { String($0.totalStrokes) } ?? "–",
                    subtitle: best.map { "\($0.courseName) (\($0.teesName)) • \($0.date.formatted(date: .abbreviated, time: .omitted))" } ?? "No 18-hole rounds yet"
                )
                let worst = worstGrossRound()
                recordCard(
                    title: "Worst Score",
                    value: worst.map { String($0.totalStrokes) } ?? "–",
                    subtitle: worst.map { "\($0.courseName) (\($0.teesName)) • \($0.date.formatted(date: .abbreviated, time: .omitted))" } ?? "No 18-hole rounds yet"
                )
            }

            // If you want to show differential-based best/worst too, uncomment below:
            /*
            HStack(spacing: 16) {
                if let bestDiff = bestDifferentialRound() {
                    recordCard(title: "Best Differential", value: String(format: "%.1f", bestDiff.differential), subtitle: "\(bestDiff.round.courseName) (\(bestDiff.round.teesName)) • \(bestDiff.round.date.formatted(date: .abbreviated, time: .omitted))")
                }
                if let worstDiff = worstDifferentialRound() {
                    recordCard(title: "Worst Differential", value: String(format: "%.1f", worstDiff.differential), subtitle: "\(worstDiff.round.courseName) (\(worstDiff.round.teesName)) • \(worstDiff.round.date.formatted(date: .abbreviated, time: .omitted))")
                }
            }
            */
        }
    }

    private func recordCard(title: String, value: String, subtitle: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
                .foregroundStyle(Color.secondary)
            Text(value)
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(Color.hex(0x0D1B2A))
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.black.opacity(0.05), lineWidth: 0.5)
                )
                .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
        )
    }
}

private struct PlayView: View {
    @State private var query: String = ""

    private var courses: [Course] = [
        .init(name: "Little Bennett Golf Course", city: "Clarksburg", state: "MD", par: 72, slope: 126, rating: 71.8, holes: 18),
        .init(name: "Whiskey Creek Golf Club", city: "Frederick", state: "MD", par: 72, slope: 135, rating: 74.2, holes: 18),
        .init(name: "Rattlewood Golf Course", city: "Mount Airy", state: "MD", par: 72, slope: 118, rating: 69.5, holes: 18),
        .init(name: "Bulle Rock Golf Course", city: "Havre de Grace", state: "MD", par: 72, slope: 142, rating: 76.2, holes: 18),
        .init(name: "University of Maryland Golf Course", city: "College Park", state: "MD", par: 71, slope: 126, rating: 71.5, holes: 18),
        .init(name: "Enterprise Golf Course", city: "Mitchellville", state: "MD", par: 72, slope: 124, rating: 70.1, holes: 18),

        // Added courses
        .init(name: "Hampshire Greens Golf Course", city: "Ashton", state: "MD", par: 72, slope: 134, rating: 73.1, holes: 18),
        .init(name: "Needwood Golf Course", city: "Derwood", state: "MD", par: 72, slope: 122, rating: 68.8, holes: 18),
        .init(name: "Northwest Golf Course", city: "Silver Spring", state: "MD", par: 72, slope: 131, rating: 74.9, holes: 27),
        .init(name: "Laytonsville Golf Course", city: "Laytonsville", state: "MD", par: 71, slope: 126, rating: 70.7, holes: 18),
        .init(name: "Poolesville Golf Course", city: "Poolesville", state: "MD", par: 71, slope: 125, rating: 70.4, holes: 18),
        .init(name: "Sligo Creek Golf Course", city: "Silver Spring", state: "MD", par: 33, slope: 112, rating: 64.6, holes: 9),

        .init(name: "Maryland National Golf Club", city: "Middletown", state: "MD", par: 71, slope: 139, rating: 73.2, holes: 18),
        .init(name: "Lake Presidential Golf Club", city: "Upper Marlboro", state: "MD", par: 72, slope: 142, rating: 75.0, holes: 18),
        .init(name: "Blue Mash Golf Course", city: "Laytonsville", state: "MD", par: 72, slope: 136, rating: 73.2, holes: 18),
        .init(name: "Worthington Manor Golf Club", city: "Urbana", state: "MD", par: 72, slope: 144, rating: 75.1, holes: 18),
        .init(name: "Queenstown Harbor (River Course)", city: "Queenstown", state: "MD", par: 72, slope: 139, rating: 74.3, holes: 18),

        .init(name: "Clustered Spires Golf Club", city: "Frederick", state: "MD", par: 71, slope: 126, rating: 70.5, holes: 18),
        .init(name: "Richland Golf Club", city: "Middletown", state: "MD", par: 72, slope: 131, rating: 72.5, holes: 18),

        .init(name: "The Links at Challedon", city: "Mount Airy", state: "MD", par: 72, slope: 136, rating: 72.7, holes: 18),
        .init(name: "Oakmont Green Golf Course", city: "Hampstead", state: "MD", par: 72, slope: 126, rating: 70.8, holes: 18),
        .init(name: "River Downs Golf Club", city: "Finksburg", state: "MD", par: 72, slope: 132, rating: 72.9, holes: 18),
        .init(name: "Needwood Executive Course", city: "Derwood", state: "MD", par: 32, slope: 100, rating: 59.0, holes: 9)
    ]

    private var filtered: [Course] {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return courses }
        return courses.filter { $0.name.localizedCaseInsensitiveContains(query) || $0.city.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                searchField
                ForEach(filtered) { course in
                    courseRowWithArrowLink(course)
                }
                .padding(.top, 4)
                Spacer(minLength: 20)
            }
            .padding(.horizontal, 24)
            .padding(.top, 4)
            .padding(.bottom, 40)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Play ⛳️")
                    .font(.title2).bold()
                    .foregroundStyle(Color.hex(0x0D1B2A))
            }
            Text("Choose Your Course")
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
        }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search Courses...", text: $query)
        }
        .padding(.horizontal, 14)
        .frame(height: 44)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    private func courseCard(_ course: Course) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(course.name)
                        .font(.headline)
                        .foregroundStyle(Color.hex(0x0D1B2A))
                    Text("\(course.city), \(course.state)")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 16) {
                label("Par", "\(course.par)")
                label("Slope", "\(course.slope)")
                label("Rating", String(format: "%.1f", course.rating))
                Text("\(course.holes) Holes")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
        )
    }

    private func courseRowWithArrowLink(_ course: Course) -> some View {
        NavigationLink(value: course) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(course.name)
                            .font(.headline)
                            .foregroundStyle(Color.hex(0x0D1B2A))
                        Text("\(course.city), \(course.state)")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .foregroundStyle(.secondary)
                        .contentShape(Rectangle())
                }

                HStack(spacing: 16) {
                    label("Par", "\(course.par)")
                    label("Slope", "\(course.slope)")
                    label("Rating", String(format: "%.1f", course.rating))
                    Text("\(course.holes) Holes")
                        .foregroundStyle(.secondary)
                        .font(.subheadline)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(20)
            .background(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color.black.opacity(0.08), lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
            )
        }
        .buttonStyle(.plain)
    }

    private func label(_ title: String, _ value: String) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            Text("•")
                .foregroundStyle(.secondary)
            Text(value)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
        }
        .font(.subheadline)
        .lineLimit(1)
        .fixedSize(horizontal: true, vertical: false)
    }
}

private struct SocialView: View {
    private enum Segment: String, CaseIterable, Identifiable { case feed = "Feed", leaderboard = "Leaderboard", groups = "Groups", addFriends = "Add Friends"; var id: String { rawValue } }
    @State private var selected: Segment = .feed

    private struct FeedItem: Identifiable {
        let id = UUID()
        let name: String
        let course: String
        let date: String
        let score: Int
        let toPar: Int
        var likes: Int
        var trophies: Int
        var comments: Int
        var liked: Bool = false
        var trophied: Bool = false
        var flagged: Bool = false
    }

    @State private var items: [FeedItem] = [
        .init(name: "sarah", course: "Whiskey Creek Golf Club", date: "Oct 19", score: 74, toPar: 2, likes: 12, trophies: 8, comments: 5),
        .init(name: "mike", course: "Little Bennett Golf Course", date: "Oct 18", score: 82, toPar: 10, likes: 6, trophies: 4, comments: 2),
        .init(name: "jessica", course: "Rattlewood Golf Course", date: "Oct 17", score: 76, toPar: 4, likes: 9, trophies: 7, comments: 4)
    ]
    
    @State private var contactsAuthorized: Bool = false
    @State private var contacts: [CNContact] = []
    @State private var usernameQuery: String = ""

    // Mock directory of people already on Parly (replace with backend/API later)
    private let parlyDirectoryEmails: Set<String> = [
        "sarah@example.com", "mike@example.com", "jessica@example.com", "robert@example.com"
    ]
    private let parlyDirectoryPhones: Set<String> = [
        "+13015551234", "+13015554321", "+12405550123"
    ]
    @State private var addedFriendIDs: Set<String> = []

    private struct LeaderEntry: Identifiable { let id = UUID(); let rank: Int; let name: String; let course: String; let score: Int; let toPar: Int }
    private let leaderboard: [LeaderEntry] = [
        .init(rank: 1, name: "sarah", course: "Whiskey Creek Golf Club", score: 74, toPar: 2),
        .init(rank: 2, name: "jessica", course: "Rattlewood Golf Course", score: 76, toPar: 4),
        .init(rank: 3, name: "mike", course: "Little Bennett Golf Course", score: 82, toPar: 10)
    ]

    private struct GroupItem: Identifiable { let id = UUID(); let name: String; let members: Int }
    private let groups: [GroupItem] = [
        .init(name: "weekend warriors", members: 12),
        .init(name: "maryland golfers", members: 48),
        .init(name: "scratch chasers", members: 8)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                segmentControl
                Group {
                    switch selected {
                    case .feed:
                        ForEach(items.indices, id: \.self) { idx in
                            feedCard(items[idx])
                                .onChange(of: items[idx].liked) { }
                        }
                    case .leaderboard:
                        ForEach(leaderboard) { entry in
                            leaderboardRow(entry)
                        }
                    case .groups:
                        createGroupButton
                        ForEach(groups) { group in
                            groupRow(group)
                        }
                    case .addFriends:
                        addFriendsSection
                    }
                }
                .padding(.top, 4)
                Spacer(minLength: 20)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 40)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("The Clubhouse 🏠")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Color.hex(0x0D1B2A))
            Text("See How Your Friends Are Playing This Week")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 8)
    }

    private var segmentControl: some View {
        HStack(spacing: 2) {
            ForEach(Segment.allCases) { seg in
                SegmentButton(
                    title: seg.rawValue,
                    isSelected: selected == seg,
                    action: { selected = seg }
                )
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 0.5)
        )
        .padding(.horizontal, 8)
    }

    private struct SegmentButton: View {
        let title: String
        let isSelected: Bool
        let action: () -> Void

        var body: some View {
            Button(action: action) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(isSelected ? Color.hex(0x0D1B2A) : .primary.opacity(0.6))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .padding(.horizontal, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(isSelected ? Color.white : Color.clear)
                    )
            }
            .buttonStyle(.plain)
        }
    }

    private var addFriendsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Username search
            VStack(alignment: .leading, spacing: 8) {
                Text("Find by Username")
                    .font(.headline)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("Search usernames...", text: $usernameQuery)
                }
                .padding(.horizontal, 14)
                .frame(height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color(uiColor: .secondarySystemBackground))
                )
                // Placeholder suggested results
                if !usernameQuery.isEmpty {
                    VStack(spacing: 8) {
                        addFriendRow(name: "@golf_guy")
                        addFriendRow(name: "@sarah")
                        addFriendRow(name: "@mike123")
                    }
                }
            }

            // Contacts import
            VStack(alignment: .leading, spacing: 8) {
                Text("Find from Contacts")
                    .font(.headline)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                if contactsAuthorized {
                    let matches = matchedContacts()
                    if matches.isEmpty {
                        Text("No friends found from your contacts.")
                            .foregroundStyle(.secondary)
                    } else {
                        VStack(spacing: 8) {
                            ForEach(matches, id: \.identifier) { contact in
                                addFriendRow(name: CNContactFormatter.string(from: contact, style: .fullName) ?? "Unknown")
                                    .overlay(
                                        HStack { Spacer(); addFriendButton(for: contact) }
                                    )
                            }
                        }
                    }
                } else {
                    Button(action: requestContactsAccess) {
                        HStack {
                            Image(systemName: "person.crop.circle.badge.plus")
                                .foregroundStyle(.white)
                            Text("Allow Contacts Access")
                                .fontWeight(.semibold)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                        }
                        .padding(.vertical, 12)
                        .background(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                Text("We use your contacts to find friends already on Parly. You can change this anytime in Settings.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
        )
        .padding(.horizontal, 8)
    }

    private func addFriendRow(name: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color(uiColor: .secondarySystemBackground))
                Image(systemName: "person.crop.circle")
                    .foregroundStyle(.secondary)
            }
            .frame(width: 40, height: 40)

            Text(name)
                .foregroundStyle(Color.hex(0x0D1B2A))
                .font(.body)
            Spacer()
            Button("Add") {}
                .buttonStyle(.bordered)
                .buttonBorderShape(.roundedRectangle(radius: 12))
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    private func requestContactsAccess() {
        let store = CNContactStore()
        store.requestAccess(for: .contacts) { granted, _ in
            DispatchQueue.main.async {
                self.contactsAuthorized = granted
                if granted {
                    self.loadContacts(from: store)
                }
            }
        }
    }

    private func loadContacts(from store: CNContactStore) {
        let keys: [CNKeyDescriptor] = [CNContactGivenNameKey as CNKeyDescriptor, CNContactFamilyNameKey as CNKeyDescriptor, CNContactPhoneNumbersKey as CNKeyDescriptor, CNContactEmailAddressesKey as CNKeyDescriptor]
        let request = CNContactFetchRequest(keysToFetch: keys)
        var fetched: [CNContact] = []
        try? store.enumerateContacts(with: request) { contact, _ in
            // Only keep contacts with at least one phone or email
            if !contact.phoneNumbers.isEmpty || !contact.emailAddresses.isEmpty {
                fetched.append(contact)
            }
        }
        self.contacts = fetched
    }
    
    // Normalize phone numbers to E.164-ish simple form (digits + leading + if present)
    private func normalizePhone(_ raw: String) -> String {
        let digits = raw.filter { $0.isNumber }
        if raw.trimmingCharacters(in: .whitespaces).hasPrefix("+") {
            return "+" + digits
        } else {
            return "+1" + digits // assume US for mock; adjust as needed
        }
    }

    // Return contacts that are also "on Parly" by matching phone/email against the mock directory
    private func matchedContacts() -> [CNContact] {
        var results: [CNContact] = []
        for c in contacts {
            let hasEmailMatch = c.emailAddresses.contains { addr in
                let email = String(addr.value).lowercased()
                return parlyDirectoryEmails.contains(email)
            }
            let hasPhoneMatch = c.phoneNumbers.contains { num in
                let normalized = normalizePhone(num.value.stringValue)
                return parlyDirectoryPhones.contains(normalized)
            }
            if hasEmailMatch || hasPhoneMatch {
                results.append(c)
            }
        }
        return results
    }

    private func addFriendButton(for contact: CNContact) -> some View {
        let id = contact.identifier
        let isAdded = addedFriendIDs.contains(id)
        return Button(action: {
            if isAdded {
                addedFriendIDs.remove(id)
            } else {
                addedFriendIDs.insert(id)
            }
        }) {
            Text(isAdded ? "Added" : "Add")
                .fontWeight(.semibold)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isAdded ? Color.green.opacity(0.15) : Color.black)
                .foregroundStyle(isAdded ? Color.green : .white)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func leaderboardRow(_ entry: LeaderEntry) -> some View {
        HStack(spacing: 12) {
            rankMedal(entry.rank)
            avatar(for: entry.name)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.headline)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                Text(entry.course)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text("\(entry.score)")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Color.hex(0x0D1B2A))
                Text("+\(entry.toPar)")
                    .foregroundStyle(.red)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
        )
        .padding(.horizontal, 8)
    }

    private func rankMedal(_ rank: Int) -> some View {
        let color: Color = {
            switch rank {
            case 1: return Color.yellow
            case 2: return Color.gray
            case 3: return Color.orange
            default: return Color.gray.opacity(0.4)
            }
        }()
        return ZStack {
            Circle().fill(color)
            Text("\(rank)")
                .font(.headline)
                .foregroundStyle(.white)
        }
        .frame(width: 44, height: 44)
    }

    private var createGroupButton: some View {
        Button(action: {}) {
            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.headline)
                    .foregroundStyle(.white)
                Text("create new group")
                    .fontWeight(.semibold)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            .background(Color.black)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 8)
    }

    private func groupRow(_ group: GroupItem) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.hex(0x0D1B2A))
                Image(systemName: "person.2")
                    .foregroundStyle(.white)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(group.name)
                    .font(.headline)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                Text("\(group.members) members")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Join") {}
                .buttonStyle(.bordered)
                .buttonBorderShape(.roundedRectangle(radius: 12))
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
        )
        .padding(.horizontal, 8)
    }

    private func feedCard(_ item: FeedItem) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                avatar(for: item.name)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(item.name)
                            .font(.headline)
                            .foregroundStyle(Color.hex(0x0D1B2A))
                        Spacer()
                        Text(item.date)
                            .foregroundStyle(.secondary)
                    }
                    Text("Finished at \(item.course)")
                        .foregroundStyle(.secondary)
                }
            }

            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
                .frame(height: 68)
                .overlay(
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(item.score)")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(Color.hex(0x0D1B2A))
                        Text("(+\(item.toPar))")
                            .font(.headline)
                            .foregroundStyle(.red)
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                )

            if let index = items.firstIndex(where: { $0.id == item.id }) {
                actionsRow(for: items[index], index: index)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 4)
        )
        .padding(.horizontal, 8)
    }

    private func avatar(for name: String) -> some View {
        let initial = String(name.prefix(1)).uppercased()
        return ZStack {
            Circle().fill(Color(uiColor: .secondarySystemBackground))
            Text(initial)
                .font(.headline)
                .foregroundStyle(.secondary)
        }
        .frame(width: 44, height: 44)
        .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 0.5))
    }

    private func actionsRow(for item: FeedItem, index: Int) -> some View {
        HStack(spacing: 22) {
            likeButton(index: index)
            trophyButton(index: index)
            flagButton(index: index)
        }
        .font(.subheadline)
    }

    private func likeButton(index: Int) -> some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                items[index].liked.toggle()
                items[index].likes += items[index].liked ? 1 : -1
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: items[index].liked ? "hand.thumbsup.fill" : "hand.thumbsup")
                Text("\(items[index].likes)")
            }
            .foregroundStyle(items[index].liked ? Color.hex(0x0D1B2A) : .secondary)
        }
        .buttonStyle(.plain)
    }

    private func trophyButton(index: Int) -> some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                items[index].trophied.toggle()
                items[index].trophies += items[index].trophied ? 1 : -1
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: items[index].trophied ? "trophy.fill" : "trophy")
                Text("\(items[index].trophies)")
            }
            .foregroundStyle(items[index].trophied ? Color.hex(0x0D1B2A) : .secondary)
        }
        .buttonStyle(.plain)
    }

    private func flagButton(index: Int) -> some View {
        Button {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                items[index].flagged.toggle()
                items[index].comments += items[index].flagged ? 1 : -1
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: items[index].flagged ? "flag.fill" : "flag")
                Text("\(items[index].comments)")
            }
            .foregroundStyle(items[index].flagged ? .red : .secondary)
        }
        .buttonStyle(.plain)
    }
}

private struct PlaceholderView: View {
    let title: String
    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            Text(title)
                .font(.title)
                .foregroundStyle(.secondary)
        }
    }
}

private struct ProfileView: View {
    @AppStorage("userFullName") private var userFullName: String = "Jordan Smith"
    @Environment(\.openSettings) private var openSettings
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                handicapCard
                recentAverages
                personalBests
                myRounds
                Spacer(minLength: 16)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            .padding(.bottom, 40)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                Circle().fill(Color(uiColor: .secondarySystemBackground))
                Text(String(userFullName.prefix(1)).uppercased())
                    .font(.title2).bold()
                    .foregroundStyle(.secondary)
            }
            .frame(width: 64, height: 64)
            .overlay(Circle().stroke(Color.black.opacity(0.06), lineWidth: 0.5))

            VStack(alignment: .leading, spacing: 4) {
                Text(userFullName.isEmpty ? "Profile" : userFullName)
                    .font(.headline)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                Text("Joined May 2025")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: { openSettings() }) {
                Image(systemName: "gearshape")
                    .font(.headline)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                    .frame(width: 44, height: 44)
                    .background(
                        Circle().fill(Color.white)
                            .shadow(color: Color.black.opacity(0.08), radius: 8, x: 0, y: 4)
                    )
            }
            .buttonStyle(.plain)
        }
    }

    private var handicapCard: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: [Color.black, Color.black.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 140)
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Handicap Index")
                        .foregroundStyle(.white.opacity(0.9))
                    Text("12.4")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundStyle(.white)
                }
                Spacer()
                Image(systemName: "rosette")
                    .font(.system(size: 36, weight: .regular))
                    .foregroundStyle(.white.opacity(0.7))
            }
            .padding(20)
        }
    }

    private var recentAverages: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Averages")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(Color.hex(0x0D1B2A))
            grid(
                [
                    ("avg score", "chart.line.uptrend.xyaxis", "79"),
                    ("fairways hit", "target", "65%"),
                    ("greens in reg", "eye", "58%"),
                    ("putts per round", "function", "31.4")
                ]
            )
        }
    }

    private var personalBests: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Personal Bests")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(Color.hex(0x0D1B2A))
            grid(
                [
                    ("Best Score", "star", "72"),
                    ("Worst Score", "exclamationmark.triangle", "94")
                ], columns: 2
            )
        }
    }

    private var myRounds: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("My Rounds")
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(Color.hex(0x0D1B2A))
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
                .frame(height: 120)
                .overlay(
                    HStack {
                        Text("Rounds list placeholder")
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(16)
                )
        }
    }

    private func grid(_ items: [(String, String, String)], columns: Int = 2) -> some View {
        let rows = items.chunked(into: columns)
        return VStack(spacing: 12) {
            ForEach(0..<rows.count, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(0..<rows[row].count, id: \.self) { col in
                        let item = rows[row][col]
                        statTile(title: item.0, systemImage: item.1, value: item.2)
                    }
                    if rows[row].count < columns {
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }

    private func statTile(title: String, systemImage: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                Text(title)
            }
            .foregroundStyle(Color.secondary)
            Text(value)
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(Color.hex(0x0D1B2A))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
        )
    }
}

private extension Array {
    func chunked(into size: Int) -> [[Element]] {
        guard size > 0 else { return [] }
        var chunks: [[Element]] = []
        var index = 0
        while index < count {
            let end = Swift.min(index + size, count)
            chunks.append(Array(self[index..<end]))
            index = end
        }
        return chunks
    }
}

extension Notification.Name {
    static let AuthStateDidChange = Notification.Name("AuthStateDidChange")
}

#Preview {
    ContentView()
}

