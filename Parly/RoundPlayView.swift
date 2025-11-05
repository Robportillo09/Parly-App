import SwiftUI

// Lightweight models kept local to this file for now.
struct GameplayRound: Identifiable, Hashable {
    struct Hole: Identifiable, Hashable {
        let id: Int // 1...18
        var par: Int
        var yards: Int
        var recommendedClub: String?
        // Scoring inputs
        var strokes: Int? // custom score
        var putts: Int = 0
        var fairwayHit: Bool = false
        var greenInReg: Bool = false
        var notes: String = ""

        enum PinPosition: String, CaseIterable, Hashable { case front = "Front", middle = "Middle", back = "Back" }
        enum Difficulty: String, CaseIterable, Hashable { case easy = "Easy", normal = "Normal", hard = "Hard" }
        var pinPosition: PinPosition = .middle
        var difficulty: Difficulty = .normal

        // Convenience
        var toPar: Int? { guard let s = strokes else { return nil }; return s - par }
    }

    let id = UUID()
    var courseName: String
    var teeName: String?
    var holes: [Hole]

    var currentHoleIndex: Int = 0

    var currentHole: Hole { holes[currentHoleIndex] }
    var holeCount: Int { holes.count }

    var totalStrokes: Int? {
        let scores = holes.compactMap { $0.strokes }
        guard scores.count == holes.count else { return nil }
        return scores.reduce(0, +)
    }

    var totalPar: Int { holes.reduce(0) { $0 + $1.par } }
}

struct RoundPlayView: View {
    // Inputs
    let courseName: String
    let city: String
    let state: String
    let teeName: String?
    let fallbackPar: Int
    let fallbackRating: Double
    let fallbackSlope: Int
    let holesToPlay: Int

    // Local round state
    @State private var round: GameplayRound
    @State private var isCourseMapOpen: Bool = false
    @State private var isHoleDetailsOpen: Bool = false
    @State private var isRoundStatsOpen: Bool = false
    @State private var showFinishAlert: Bool = false
    @State private var finishPromptShown: Bool = false
    @State private var navigateToRecap: Bool = false

    @Environment(\.dismiss) private var dismiss
    @State private var showExitAlert: Bool = false
    @AppStorage("activeRoundJSON") private var activeRoundJSON: String = ""

    init(courseName: String, city: String, state: String, teeName: String? = nil, fallbackPar: Int, fallbackRating: Double, fallbackSlope: Int, holesToPlay: Int) {
        self.courseName = courseName
        self.city = city
        self.state = state
        self.teeName = teeName
        self.fallbackPar = fallbackPar
        self.fallbackRating = fallbackRating
        self.fallbackSlope = fallbackSlope
        self.holesToPlay = holesToPlay
        // Build a simple 18-hole template. In a real app, replace with course data.
        let defaultPar = fallbackPar / 18
        var holes: [GameplayRound.Hole] = []
        for i in 1...18 {
            holes.append(.init(id: i, par: max(3, min(5, defaultPar)), yards: 350 + (i % 5) * 20, recommendedClub: i % 2 == 0 ? "Driver" : "3W"))
        }
        _round = State(initialValue: GameplayRound(courseName: courseName, teeName: teeName, holes: holes))
    }

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    holeHeaderCard
                    quickInfoRow
                    collapsibleRows
                    scoringSection
                    puttsSection
                    fairwayGirSection
                    notesSection
                    Spacer(minLength: 40)
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
        }
        .navigationDestination(isPresented: $navigateToRecap) {
            RoundRecapView(round: round, courseName: courseName, teeName: teeName, date: Date())
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .navigationBar)
        .background(Color(uiColor: .systemGroupedBackground))
        .safeAreaInset(edge: .bottom) { bottomSummary }
        .alert("Finish Round?", isPresented: $showFinishAlert) {
            Button("Save and Finish") {
                saveCompletedRound()
                navigateToRecap = true
            }
            Button("Continue Editing", role: .cancel) { }
        } message: {
            Text("You've entered all scores. Would you like to save and finish, or continue editing?")
        }
    }

    // MARK: - Header
    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Button(action: { showExitAlert = true }) {
                Image(systemName: "chevron.left")
                    .font(.headline)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                    .frame(width: 28, height: 28)
                    .background(
                        Circle().fill(Color.white)
                            .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 3)
                    )
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 2) {
                Text(courseName)
                    .font(.headline)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                Text(teeName ?? "")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            NavigationLink {
                ScorecardView(round: $round)
            } label: {
                Text("View Card")
            }
            .font(.subheadline)
        }
        .padding(.horizontal, 8)
        .alert("Exit Round?", isPresented: $showExitAlert) {
            Button("Exit and Erase", role: .destructive) {
                activeRoundJSON = ""
                dismiss()
            }
            Button("Keep Playing", role: .cancel) { }
        } message: {
            Text("Are you sure you want to exit this round? All current data will be erased.")
        }
    }

    // MARK: - Hole header card
    private var holeHeaderCard: some View {
        let hole = round.currentHole
        return VStack(spacing: 14) {
            HStack {
                Button(action: prevHole) { Image(systemName: "chevron.left") }
                    .disabled(round.currentHoleIndex == 0)
                Spacer()
                Text("\(hole.id)")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(Color.hex(0x0D1B2A))
                Spacer()
                Button(action: nextHole) { Image(systemName: "chevron.right") }
                    .disabled(round.currentHoleIndex == round.holeCount - 1)
            }
            Text("HOLE \(hole.id) OF \(round.holeCount)")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
        )
    }

    private var quickInfoRow: some View {
        let hole = round.currentHole
        return HStack {
            infoColumn(title: "Par", value: "\(hole.par)")
            Divider()
            infoColumn(title: "Yds", value: "\(hole.yards)")
            Divider()
            VStack(alignment: .trailing) {
                Text("Use").font(.footnote).foregroundStyle(.secondary)
                Text(hole.recommendedClub ?? "-")
                    .font(.headline)
                    .foregroundStyle(Color.hex(0x0D1B2A))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private func infoColumn(title: String, value: String) -> some View {
        VStack(alignment: .leading) {
            Text(title).font(.footnote).foregroundStyle(.secondary)
            Text(value).font(.title2).bold().foregroundStyle(Color.hex(0x0D1B2A))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Collapsible rows (interactive)
    private var collapsibleRows: some View {
        VStack(spacing: 12) {
            disclosureSection(icon: "mappin.and.ellipse", title: "Course Map", isOpen: $isCourseMapOpen) {
                // Placeholder for map panel (to be implemented next)
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemBackground))
                    .frame(height: 160)
                    .overlay(Text("Map coming soon").foregroundStyle(.secondary))
            }

            disclosureSection(icon: "flag", title: "Hole Details", isOpen: $isHoleDetailsOpen) {
                holeDetailsPanel
            }

            disclosureSection(icon: "chart.bar", title: "Round Stats", isOpen: $isRoundStatsOpen) {
                roundStatsPanel
            }
        }
    }

    private func disclosureSection<Content: View>(icon: String, title: String, isOpen: Binding<Bool>, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) {
            Button(action: { withAnimation(.easeInOut(duration: 0.2)) { isOpen.wrappedValue.toggle() } }) {
                HStack {
                    Label(title, systemImage: icon)
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "chevron.up")
                        .rotationEffect(.degrees(isOpen.wrappedValue ? 0 : 180))
                        .foregroundStyle(.secondary)
                }
                .padding(16)
            }
            .buttonStyle(.plain)
            if isOpen.wrappedValue {
                Divider()
                content()
                    .padding(16)
                    .background(Color(uiColor: .secondarySystemBackground))
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private var holeDetailsPanel: some View {
        let hole = round.currentHole
        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Handicap").foregroundStyle(.secondary)
                    Text("5").font(.title2).bold().foregroundStyle(.primary)
                    Text(" ").font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Pin").foregroundStyle(.secondary)
                    Button(hole.pinPosition.rawValue) {
                        setCurrentHole { h in
                            let all = GameplayRound.Hole.PinPosition.allCases
                            if let idx = all.firstIndex(of: h.pinPosition) { h.pinPosition = all[(idx + 1) % all.count] }
                        }
                    }
                    .font(.title3).bold()
                    .foregroundStyle(.primary)
                }
            }

            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Tee Box").foregroundStyle(.secondary)
                    Text(teeName ?? selectedTeeNameFallback)
                        .font(.headline)
                        .foregroundStyle(.primary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Difficulty").foregroundStyle(.secondary)
                    Button(hole.difficulty.rawValue) {
                        setCurrentHole { h in
                            let all = GameplayRound.Hole.Difficulty.allCases
                            if let idx = all.firstIndex(of: h.difficulty) { h.difficulty = all[(idx + 1) % all.count] }
                        }
                    }
                    .font(.headline)
                    .foregroundStyle(hole.difficulty == .hard ? .red : .primary)
                }
            }

            Divider()
            HStack {
                Text("Your Avg on This Hole").foregroundStyle(.secondary)
                Spacer()
                Text(String(format: "%.1f", averageOnCurrentHole))
                    .font(.headline)
                    .foregroundStyle(.primary)
            }
        }
    }

    private var selectedTeeNameFallback: String { teeName ?? "White" }
    private var averageOnCurrentHole: Double {
        // Placeholder: compute simple average from entered strokes if needed; default 4.0
        let strokes = round.holes.compactMap { $0.strokes }
        guard !strokes.isEmpty else { return 4.0 }
        return Double(strokes.reduce(0, +)) / Double(strokes.count)
    }

    private var roundStatsPanel: some View {
        let holes = round.holes
        let fairwaysHit = holes.filter { $0.fairwayHit }.count
        let greensHit = holes.filter { $0.greenInReg }.count
        let total = holes.count
        let done = holes.filter { $0.strokes != nil }.count
        let totalPutts = holes.reduce(0) { $0 + $1.putts }
        let avgPutts = total > 0 ? Double(totalPutts) / Double(total) : 0

        func pct(_ num: Int, _ den: Int) -> String {
            guard den > 0 else { return "0%" }
            return String(format: "%.0f%%", (Double(num) / Double(den)) * 100)
        }

        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                statBlock(title: "Fairways", value: "\(fairwaysHit)/\(total)", subtitle: pct(fairwaysHit, total))
                Spacer()
                statBlock(title: "Greens", value: "\(greensHit)/\(total)", subtitle: pct(greensHit, total))
            }
            HStack(alignment: .top) {
                statBlock(title: "Total Putts", value: "\(totalPutts)", subtitle: String(format: "%.1f avg", avgPutts))
                Spacer()
                statBlock(title: "Holes Done", value: "\(done)/\(total)", subtitle: pct(done, total))
            }
        }
    }

    private func statBlock(title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).foregroundStyle(.secondary)
            Text(value).font(.system(size: 28, weight: .bold)).foregroundStyle(.primary)
            Text(subtitle).foregroundStyle(.secondary)
        }
    }

    // MARK: - Scoring
    private var scoringSection: some View {
        VStack(spacing: 12) {
            quickScoreRow
            customScoreCard
        }
    }

    private var quickScoreRow: some View {
        let holePar = round.currentHole.par
        let options: [(Int, String)] = [holePar - 2, holePar - 1, holePar, holePar + 1, holePar + 2].map { ($0, labelForScore($0, par: holePar)) }
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(options, id: \.0) { pair in
                    scorePill(score: pair.0, subtitle: pair.1, isSelected: round.currentHole.strokes == pair.0) {
                        setCurrentHole { $0.strokes = pair.0 }
                    }
                }
            }
            .padding(.horizontal, 2)
        }
        .frame(height: 64)
    }

    private func labelForScore(_ score: Int, par: Int) -> String {
        switch score - par {
        case ...(-2): return "Eagle"
        case -1: return "Birdie"
        case 0: return "Par"
        case 1: return "Bogey"
        default: return "Double"
        }
    }

    private func scorePill(score: Int, subtitle: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text("\(score)").font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            .frame(width: 68, height: 56)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(isSelected ? Color.black : Color.black.opacity(0.12), lineWidth: isSelected ? 2 : 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var customScoreCard: some View {
        let value = round.currentHole.strokes ?? 0
        return VStack(alignment: .leading, spacing: 12) {
            Text("Custom Score").font(.headline).foregroundStyle(Color.hex(0x0D1B2A))
            HStack(spacing: 12) {
                stepperButton("-") { setCurrentHole { $0.strokes = max(0, (round.currentHole.strokes ?? 0) - 1) } }
                Text("\(value)")
                    .font(.title)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(uiColor: .secondarySystemBackground)))
                stepperButton("+") { setCurrentHole { $0.strokes = (round.currentHole.strokes ?? 0) + 1 } }
            }
            Button("+ Add Penalty") {}
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private func stepperButton(_ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(symbol)
                .font(.title2)
                .frame(width: 52, height: 48)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(uiColor: .secondarySystemBackground)))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Putts
    private var puttsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Putts").font(.headline).foregroundStyle(Color.hex(0x0D1B2A))
                Spacer()
                Text("\(round.currentHole.putts)").foregroundStyle(.secondary)
            }
            HStack(spacing: 10) {
                ForEach(1...5, id: \.self) { n in
                    Button(action: { setCurrentHole { $0.putts = n } }) {
                        Text("\(n)")
                            .frame(width: 52, height: 40)
                            .background(
                                RoundedRectangle(cornerRadius: 10)
                                    .fill(Color.white)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .stroke(round.currentHole.putts == n ? Color.black : Color.black.opacity(0.12), lineWidth: round.currentHole.putts == n ? 2 : 1)
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
        )
    }

    // MARK: - Fairway / GIR
    private var fairwayGirSection: some View {
        HStack(spacing: 12) {
            toggleTile(title: "Fairway", isOn: round.currentHole.fairwayHit) { setCurrentHole { $0.fairwayHit.toggle() } }
            toggleTile(title: "Green in Reg", isOn: round.currentHole.greenInReg) { setCurrentHole { $0.greenInReg.toggle() } }
        }
    }

    private func toggleTile(title: String, isOn: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(systemName: isOn ? "circle.inset.filled" : "circle")
                    .foregroundStyle(.secondary)
                Text(title).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 84)
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 18)
                            .stroke(Color.black.opacity(0.12), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Notes
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Hole Notes", systemImage: "doc.text")
                .font(.headline)
                .foregroundStyle(Color.hex(0x0D1B2A))
            TextEditor(text: Binding(get: { round.currentHole.notes }, set: { new in setCurrentHole { $0.notes = new } }))
                .frame(height: 120)
                .padding(8)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(uiColor: .secondarySystemBackground)))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.black.opacity(0.06), lineWidth: 1))
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
        )
    }

    // MARK: - Bottom summary
    private var bottomSummary: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("Score: \(round.totalStrokes.map(String.init) ?? "-")")
                Text("Par: \(round.totalPar)")
            }
            .font(.footnote)
            Spacer()
            Text("\(round.holes.filter{ $0.strokes != nil }.count)/\(round.holeCount) holes")
                .font(.footnote)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            Rectangle().fill(Color.white)
                .overlay(Rectangle().fill(Color.black.opacity(0.08)).frame(height: 0.5), alignment: .top)
        )
    }

    // MARK: - Helpers
    private func setCurrentHole(_ mutate: (inout GameplayRound.Hole) -> Void) {
        var holes = round.holes
        mutate(&holes[round.currentHoleIndex])
        round.holes = holes
        checkIfRoundCompleted()
    }

    private func nextHole() { if round.currentHoleIndex < round.holeCount - 1 { round.currentHoleIndex += 1 } }
    private func prevHole() { if round.currentHoleIndex > 0 { round.currentHoleIndex -= 1 } }

    private func checkIfRoundCompleted() {
        let scored = round.holes.filter { $0.strokes != nil }.count
        if !finishPromptShown && scored >= holesToPlay {
            finishPromptShown = true
            showFinishAlert = true
        }
    }

    private func saveCompletedRound() {
        // Clear any active round persistence if used
        activeRoundJSON = ""
        // Optionally persist a recent round snapshot for HomeView if desired
        // This function can be expanded later with detailed persistence.
    }
}

private struct ScorecardView: View {
    @Binding var round: GameplayRound

    private var holes: [GameplayRound.Hole] { round.holes }
    private var front: ArraySlice<GameplayRound.Hole> { holes.prefix(9) }
    private var back: ArraySlice<GameplayRound.Hole> { holes.suffix(from: 9) }

    private var thru: Int { holes.filter { $0.strokes != nil }.count }
    private var toParRunning: Int? {
        let played = holes.enumerated().filter { $0.element.strokes != nil }
        guard !played.isEmpty else { return nil }
        let sum = played.reduce(0) { $0 + ($1.element.strokes ?? 0) }
        let par = played.reduce(0) { $0 + $1.element.par }
        return sum - par
    }
    private func formattedToPar(_ v: Int?) -> String {
        guard let v else { return "-" }
        if v == 0 { return "E" }
        return v > 0 ? "+\(v)" : "\(v)"
    }

    private func sumStrokes(_ slice: ArraySlice<GameplayRound.Hole>) -> Int? {
        let scores = slice.compactMap { $0.strokes }
        guard !scores.isEmpty else { return nil }
        return scores.reduce(0, +)
    }
    private func sumPar(_ slice: ArraySlice<GameplayRound.Hole>) -> Int { slice.reduce(0) { $0 + $1.par } }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(round.courseName)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 2)

                header
                card(for: front, title: "Front 9")
                card(for: back, title: "Back 9")
                totals
                Spacer(minLength: 20)
            }
            .padding(16)
        }
        .navigationTitle("Scorecard")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(uiColor: .systemGroupedBackground))
    }

    // MARK: - Header summary
    private var header: some View {
        VStack(spacing: 12) {
            HStack {
                summaryBlock(title: "Total", value: sumStrokes(holes[0..<holes.count]).map(String.init) ?? "-")
                Spacer()
                summaryBlock(title: "To Par", value: formattedToPar(toParRunning))
                Spacer()
                summaryBlock(title: "Thru", value: "\(thru)")
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.black.opacity(0.08), lineWidth: 1)
                    )
            )
        }
    }

    private func summaryBlock(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(title == "To Par" && value.hasPrefix("+") ? .red : (title == "To Par" && value == "E" ? .green : .primary))
        }
    }

    // MARK: - 9-hole card
    private func card(for slice: ArraySlice<GameplayRound.Hole>, title: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(uiColor: .secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .padding(.bottom, 8)

            gridRow(title: "Hole", values: slice.map { "\($0.id)" })
            Divider()
            gridRow(title: "Par", values: slice.map { "\($0.par)" })
            Divider()
            gridRow(title: "Score", values: slice.map { hole in hole.strokes.map(String.init) ?? "-" })
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private func gridRow(title: String, values: [String]) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 48, alignment: .leading)
            ForEach(values.indices, id: \.self) { i in
                Text(values[i])
                    .font(.body)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.vertical, 10)
    }

    // MARK: - Totals
    private var totals: some View {
        let frontPar = sumPar(front)
        let backPar = sumPar(back)
        let totalPar = frontPar + backPar
        let frontScore = sumStrokes(front)
        let backScore = sumStrokes(back)
        let totalScore = [frontScore, backScore].compactMap { $0 }.reduce(0, +)

        return VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Front 9").foregroundStyle(.secondary)
                    Text(frontScore.map(String.init) ?? "-")
                        .font(.title3).bold()
                    Text("Par \(frontPar)").foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Back 9").foregroundStyle(.secondary)
                    Text(backScore.map(String.init) ?? "-")
                        .font(.title3).bold()
                    Text("Par \(backPar)").foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total").foregroundStyle(.secondary)
                    Text((frontScore != nil || backScore != nil) ? "\(totalScore)" : "-")
                        .font(.title3).bold()
                    Text("Par \(totalPar)")
                        .foregroundStyle(.green)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
        )
    }
}

private struct RoundRecapView: View {
    let round: GameplayRound
    let courseName: String
    let teeName: String?
    let date: Date

    @Environment(\.goHome) private var goHome

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                recapHeader
                recapSummary
                recapPerformance
                recapScorecard
                recapActions
            }
            .padding(16)
        }
        .navigationTitle("Round Recap")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(uiColor: .systemGroupedBackground))
    }

    private var recapHeader: some View {
        VStack(spacing: 8) {
            Image(systemName: "rosette")
                .font(.system(size: 32, weight: .regular))
                .foregroundStyle(Color.hex(0x0D1B2A))
            Text("Round Complete!")
                .font(.title2).bold()
                .foregroundStyle(Color.hex(0x0D1B2A))
            Text(courseName)
                .foregroundStyle(.secondary)
            Text(date.formatted(date: .complete, time: .omitted))
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
        )
    }

    private var recapSummary: some View {
        let scored = round.holes.compactMap { $0.strokes }
        let totalScore = scored.reduce(0, +)
        let toPar = scored.count > 0 ? totalScore - round.holes.prefix(scored.count).reduce(0) { $0 + $1.par } : 0
        return VStack(spacing: 12) {
            HStack {
                summaryBlock(title: "Total Score", value: scored.isEmpty ? "-" : "\(totalScore)")
                Divider()
                summaryBlock(title: "To Par", value: scored.isEmpty ? "-" : (toPar == 0 ? "E" : (toPar > 0 ? "+\(toPar)" : "\(toPar)")))
                Divider()
                summaryBlock(title: "Holes", value: "\(scored.count)")
            }
            .padding(.vertical, 8)
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
        )
    }

    private func summaryBlock(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).foregroundStyle(.secondary)
            Text(value).font(.system(size: 28, weight: .bold)).foregroundStyle(Color.hex(0x0D1B2A))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var recapPerformance: some View {
        let holes = round.holes
        let fairwaysHit = holes.filter { $0.fairwayHit }.count
        let fairwayAttempts = holes.filter { $0.par >= 4 }.count
        let greensHit = holes.filter { $0.greenInReg }.count
        let total = holes.count
        let totalPutts = holes.reduce(0) { $0 + $1.putts }
        let avgPutts = total > 0 ? Double(totalPutts) / Double(total) : 0

        func pct(_ num: Int, _ den: Int) -> String { den > 0 ? String(format: "%.0f%%", (Double(num)/Double(den))*100) : "0%" }

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "waveform.path.ecg")
                Text("Performance Stats").font(.headline)
            }.foregroundStyle(.secondary)

            HStack(spacing: 12) {
                perfTile(title: "Fairways Hit", value: "\(fairwaysHit)/\(fairwayAttempts)", subtitle: pct(fairwaysHit, fairwayAttempts))
                perfTile(title: "Greens in Reg", value: "\(greensHit)/\(total)", subtitle: pct(greensHit, total))
            }
            HStack(spacing: 12) {
                perfTile(title: "Total Putts", value: "\(totalPutts)", subtitle: String(format: "%.1f avg/hole", avgPutts))
                perfTile(title: "Penalties", value: "0", subtitle: "Total strokes")
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
        )
    }

    private func perfTile(title: String, value: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).foregroundStyle(.secondary)
            Text(value).font(.system(size: 28, weight: .bold)).foregroundStyle(Color.hex(0x0D1B2A))
            Text(subtitle).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    private var recapScorecard: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Scorecard").font(.title3).bold().foregroundStyle(.white)
                    Text(courseName).foregroundStyle(.white.opacity(0.8))
                    if let tee = teeName { Text(tee).foregroundStyle(.white.opacity(0.8)) }
                }
                Spacer()
                Text(date.formatted(date: .abbreviated, time: .omitted))
                    .foregroundStyle(.white.opacity(0.8))
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.hex(0x0D1B2A)))
            .padding(.bottom, 8)

            // Simple condensed score grid
            let front = round.holes.prefix(9)
            let back = round.holes.suffix(from: 9)
            gridRow(title: "Hole", values: front.map { "\($0.id)" })
            Divider()
            gridRow(title: "Par", values: front.map { "\($0.par)" })
            Divider()
            gridRow(title: "Score", values: front.map { $0.strokes.map(String.init) ?? "-" })
            Divider().padding(.vertical, 8)
            gridRow(title: "Hole", values: back.map { "\($0.id)" })
            Divider()
            gridRow(title: "Par", values: back.map { "\($0.par)" })
            Divider()
            gridRow(title: "Score", values: back.map { $0.strokes.map(String.init) ?? "-" })
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
        )
    }

    private func gridRow(title: String, values: [String]) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 48, alignment: .leading)
            ForEach(values.indices, id: \.self) { i in
                Text(values[i])
                    .font(.body)
                    .foregroundStyle(.primary)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(.vertical, 8)
    }

    private var recapActions: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                actionButton(title: "Print", systemImage: "printer")
                actionButton(title: "Save", systemImage: "square.and.arrow.down")
                actionButton(title: "Share", systemImage: "square.and.arrow.up")
            }
            Button(action: { goHome() }) {
                Text("Back to Home")
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
                    .background(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(Color.white)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Color.black.opacity(0.1), lineWidth: 1)
                            )
                    )
            }
            .buttonStyle(.plain)
        }
    }

    private func actionButton(title: String, systemImage: String) -> some View {
        Button(action: {}) {
            HStack(spacing: 8) {
                Image(systemName: systemImage)
                Text(title)
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.white)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.black.opacity(0.1), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    RoundPlayView(
        courseName: "Whiskey Creek Golf Club",
        city: "Frederick",
        state: "MD",
        teeName: "White Tees",
        fallbackPar: 72,
        fallbackRating: 74.2,
        fallbackSlope: 135,
        holesToPlay: 18
    )
}

// MARK: - Color helper used by the project
extension Color {
    static func hex(_ hex: UInt, alpha: Double = 1.0) -> Color {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b).opacity(alpha)
    }
}

// MARK: - Environment fallback for goHome
private struct GoHomeKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var goHome: () -> Void {
        get { self[GoHomeKey.self] }
        set { self[GoHomeKey.self] = newValue }
    }
}
