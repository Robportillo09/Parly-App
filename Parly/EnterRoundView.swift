import SwiftUI

struct EnterRoundView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("recentRoundJSON") private var recentRoundJSON: String = ""

    // Mode: pick from list or manual
    enum EntryMode: String, CaseIterable, Identifiable { case pick = "Pick Course", manual = "Manual Entry"; var id: String { rawValue } }
    @State private var mode: EntryMode = .pick

    // Shared round fields
    @State private var date: Date = Date()
    @State private var score: String = ""
    @State private var toPar: String = ""
    @State private var note: String = ""

    // Course fields (either selected or manual)
    struct Course: Identifiable, Hashable { let id = UUID(); let name: String; let city: String; let state: String; let par: Int; let slope: Int; let rating: Double; let holes: Int }

    private var courses: [Course] = [
        .init(name: "Little Bennett Golf Course", city: "Clarksburg", state: "MD", par: 72, slope: 126, rating: 71.8, holes: 18),
        .init(name: "Whiskey Creek Golf Club", city: "Frederick", state: "MD", par: 72, slope: 135, rating: 74.2, holes: 18),
        .init(name: "Rattlewood Golf Course", city: "Mount Airy", state: "MD", par: 72, slope: 118, rating: 69.5, holes: 18),
        .init(name: "Bulle Rock Golf Course", city: "Havre de Grace", state: "MD", par: 72, slope: 142, rating: 76.2, holes: 18),
        .init(name: "University of Maryland Golf Course", city: "College Park", state: "MD", par: 71, slope: 126, rating: 71.5, holes: 18),
        .init(name: "Enterprise Golf Course", city: "Mitchellville", state: "MD", par: 72, slope: 124, rating: 70.1, holes: 18),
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

    @State private var selectedCourse: Course? = nil

    // Manual fields
    @State private var manualCourseName: String = ""
    @State private var manualCity: String = ""
    @State private var manualState: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Picker("Mode", selection: $mode) {
                    ForEach(EntryMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }

                Section("Round Details") {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    TextField("Score", text: $score).keyboardType(.numberPad)
                    TextField("To Par (e.g., -1, 0, +3)", text: $toPar).keyboardType(.numbersAndPunctuation)
                    TextField("Notes", text: $note)
                }

                if mode == .pick {
                    Section("Pick Course") {
                        Picker("Course", selection: $selectedCourse) {
                            Text("Select a course").tag(Optional<Course>.none)
                            ForEach(courses) { c in
                                Text(c.name).tag(Optional(c))
                            }
                        }
                    }
                } else {
                    Section("Manual Course Info") {
                        TextField("Course Name", text: $manualCourseName)
                        TextField("City", text: $manualCity)
                        TextField("State", text: $manualState)
                    }
                }
            }
            .navigationTitle("Enter Round")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveRound() }
                        .disabled(!canSave)
                }
            }
        }
    }

    private var canSave: Bool {
        // Validate round fields and course selection/manual entry
        guard Int(score) != nil, Int(toPar.replacingOccurrences(of: "+", with: "")) != nil else { return false }
        switch mode {
        case .pick:
            return selectedCourse != nil
        case .manual:
            return !manualCourseName.trimmingCharacters(in: .whitespaces).isEmpty
        }
    }

    private func saveRound() {
        let scoreVal = Int(score) ?? 0
        let toParVal = Int(toPar.replacingOccurrences(of: "+", with: "")) ?? 0
        let courseName: String
        if mode == .pick, let sc = selectedCourse { courseName = sc.name } else { courseName = manualCourseName }

        struct RecentRound: Codable { var courseName: String; var date: Date; var score: Int; var toPar: Int; var note: String? }
        let rr = RecentRound(courseName: courseName, date: date, score: scoreVal, toPar: toParVal, note: note.isEmpty ? nil : note)
        if let data = try? JSONEncoder().encode(rr), let json = String(data: data, encoding: .utf8) { recentRoundJSON = json }
        dismiss()
    }
}

#Preview { EnterRoundView() }
