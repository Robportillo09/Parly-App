import SwiftUI

// Convenience initializer for hex colors used below
extension Color {
    init(hexRGB: UInt32, alpha: Double = 1.0) {
        let r = Double((hexRGB >> 16) & 0xFF) / 255.0
        let g = Double((hexRGB >> 8) & 0xFF) / 255.0
        let b = Double(hexRGB & 0xFF) / 255.0
        self = Color(red: r, green: g, blue: b, opacity: alpha)
    }
}

struct Tee: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let yardage: Int
    let rating: Double
    let slope: Int
    let color: Color
}

struct CourseDetail {
    let name: String
    let city: String
    let state: String
    let par: Int
    let defaultRating: Double
    let defaultSlope: Int
    let tees: [Tee]
    let supportsNineHoles: Bool
}

struct CourseDetailView: View {
    let name: String
    let city: String
    let state: String
    let fallbackPar: Int
    let fallbackRating: Double
    let fallbackSlope: Int

    @State private var selectedTeeIndex: Int = 0
    @State private var holesSelection: Int = 18
    @State private var pinMode: Int = 0 // 0 quick, 1 custom
    @State private var visibility: Int = 1 // 0 private, 1 public, 2 friends

    @AppStorage("nextTeeTimeJSON") private var nextTeeTimeJSON: String = ""
    @State private var showingScheduleSheet: Bool = false
    @State private var scheduledDate: Date = {
        let now = Date()
        let cal = Calendar.current
        let minutes = cal.component(.minute, from: now)
        let add = 30 - (minutes % 30)
        return cal.date(byAdding: .minute, value: add, to: now) ?? now
    }()

    private var detail: CourseDetail {
        CourseDetailView.details[name] ?? CourseDetail(
            name: name,
            city: city,
            state: state,
            par: fallbackPar,
            defaultRating: fallbackRating,
            defaultSlope: fallbackSlope,
            tees: [Tee(name: "Default", yardage: 0, rating: fallbackRating, slope: fallbackSlope, color: .gray)],
            supportsNineHoles: true
        )
    }

    private var selectedTee: Tee {
        let tees = detail.tees
        if selectedTeeIndex >= 0 && selectedTeeIndex < tees.count {
            return tees[selectedTeeIndex]
        }
        if let first = tees.first {
            return first
        }
        return Tee(
            name: "Default",
            yardage: 0,
            rating: detail.defaultRating,
            slope: detail.defaultSlope,
            color: .gray
        )
    }

    private var teeSelectionCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Select Tee Box")
                .font(.headline)
                .padding(.horizontal, 20)
                .padding(.top, 16)

            VStack(spacing: 0) {
                ForEach(detail.tees.indices, id: \.self) { idx in
                    Button {
                        withAnimation {
                            selectedTeeIndex = idx
                        }
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: selectedTeeIndex == idx ? "largecircle.fill.circle" : "circle")
                                .foregroundColor(selectedTeeIndex == idx ? .black : .gray)
                                .font(.title3)

                            Circle()
                                .fill(detail.tees[idx].color)
                                .frame(width: 16, height: 16)

                            Text(detail.tees[idx].name)
                                .font(.body)
                                .foregroundColor(.primary)

                            Spacer()

                            Text("\(detail.tees[idx].yardage) yds")
                                .font(.subheadline)
                                .foregroundColor(.secondary)

                            Capsule()
                                .fill(Color.black.opacity(0.05))
                                .frame(height: 24)
                                .overlay(
                                    Text(String(format: "%.1f/%d", detail.tees[idx].rating, detail.tees[idx].slope))
                                        .font(.footnote)
                                        .foregroundColor(.primary)
                                        .padding(.horizontal, 8)
                                )
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                    }
                    if idx != detail.tees.indices.last {
                        Divider()
                            .padding(.leading, 44)
                    }
                }
            }
            .background(Color.white)
            .cornerRadius(22)
            .shadow(color: Color.black.opacity(0.07), radius: 5, x: 0, y: 5)
            .padding(.horizontal, 0)
        }
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.07), radius: 5, x: 0, y: 5)
        .padding(.horizontal, 0)
    }

    private var holesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Number of Holes")
                .font(.headline)
                .padding(.horizontal, 20)
                .padding(.top, 16)

            Picker("", selection: $holesSelection) {
                Text("9 Holes").tag(9)
                Text("18 Holes").tag(18)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.07), radius: 5, x: 0, y: 5)
        .padding(.horizontal, 0)
    }

    private var pinPositionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pin Positions")
                .font(.headline)
                .padding(.horizontal, 20)
                .padding(.top, 16)

            Picker("", selection: $pinMode) {
                Text("Quick Setup").tag(0)
                Text("Custom Per Hole").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.07), radius: 5, x: 0, y: 5)
        .padding(.horizontal, 0)
    }

    private var visibilityCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Round Visibility")
                .font(.headline)
                .padding(.horizontal, 20)
                .padding(.top, 16)

            VStack(spacing: 12) {
                Button {
                    visibility = 1
                } label: {
                    HStack {
                        Image(systemName: visibility == 1 ? "largecircle.fill.circle" : "circle")
                            .foregroundColor(visibility == 1 ? .black : .gray)
                        Text("Public")
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                }

                Button {
                    visibility = 2
                } label: {
                    HStack {
                        Image(systemName: visibility == 2 ? "largecircle.fill.circle" : "circle")
                            .foregroundColor(visibility == 2 ? .black : .gray)
                        Text("Friends")
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                }

                Button {
                    visibility = 0
                } label: {
                    HStack {
                        Image(systemName: visibility == 0 ? "largecircle.fill.circle" : "circle")
                            .foregroundColor(visibility == 0 ? .black : .gray)
                        Text("Private")
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                }
            }
            .padding(.bottom, 16)
        }
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.07), radius: 5, x: 0, y: 5)
        .padding(.horizontal, 0)
    }

    private var footerCard: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Date / Time")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text(Date.now.formatted(date: .abbreviated, time: .shortened))
                    .font(.headline)
                    .foregroundStyle(Color(hexRGB: 0x0D1B2A))

                NavigationLink {
                    RoundPlayView(
                        courseName: detail.name,
                        city: detail.city,
                        state: detail.state,
                        teeName: selectedTee.name,
                        fallbackPar: detail.par,
                        fallbackRating: selectedTee.rating,
                        fallbackSlope: selectedTee.slope,
                        holesToPlay: holesSelection
                    )
                } label: {
                    Text("Start Round")
                        .fontWeight(.semibold)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(Color.black)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)

                Button {
                    showingScheduleSheet = true
                } label: {
                    Text("Schedule Tee Time")
                        .fontWeight(.semibold)
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .frame(height: 48)
                        .background(Color.white)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .stroke(Color.black.opacity(0.15), lineWidth: 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("scheduleTeeTimeButton")
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .background(Color.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.07), radius: 5, x: 0, y: 5)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .sheet(isPresented: $showingScheduleSheet) {
            NavigationStack {
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Schedule Tee Time")
                            .font(.title3).bold()
                        Text(detail.name)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    DatePicker("Date & Time", selection: $scheduledDate, displayedComponents: [.date, .hourAndMinute])
                        .datePickerStyle(.graphical)

                    Spacer()

                    HStack(spacing: 12) {
                        Button("Cancel") { showingScheduleSheet = false }
                            .frame(maxWidth: .infinity)
                            .frame(height: 48)
                            .background(Color(uiColor: .secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                        Button {
                            saveScheduledTeeTime()
                            showingScheduleSheet = false
                        } label: {
                            Text("Save")
                                .fontWeight(.semibold)
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(Color.black)
                                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                }
                .padding(20)
                .navigationTitle("Schedule")
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }

    var body: some View {
        VStack(spacing: 20) {
            ScrollView {
                VStack(spacing: 20) {
                    // Par / Slope / Rating / Yardage card
                    headerStats

                    // Select Tee Box card
                    teeSelectionCard

                    // Number of Holes card
                    holesCard

                    // Pin Positions card
                    pinPositionsCard

                    // Round Visibility card
                    visibilityCard
                }
                .padding(.horizontal, 16)
                .padding(.top, 20)
                .padding(.bottom, 16)
            }

            footerCard
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(detail.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarBackground(Color(.systemGroupedBackground), for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
    }

    private var headerStats: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(spacing: 4) {
                    Text("Par")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    Text("\(detail.par)")
                        .font(.title2.bold())
                        .foregroundColor(.primary)
                }
                Spacer()
                VStack(spacing: 4) {
                    Text("Slope")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    Text("\(selectedTee.slope)")
                        .font(.title2.bold())
                        .foregroundColor(.primary)
                }
                Spacer()
                VStack(spacing: 4) {
                    Text("Rating")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    Text(String(format: "%.1f", selectedTee.rating))
                        .font(.title2.bold())
                        .foregroundColor(.primary)
                }
                Spacer()
                VStack(spacing: 4) {
                    Text("Yardage")
                        .font(.footnote)
                        .foregroundColor(.secondary)
                    Text("\(selectedTee.yardage) yds")
                        .font(.title2.bold())
                        .foregroundColor(.primary)
                }
            }
        }
        .padding()
        .background(.white)
        .cornerRadius(22)
        .shadow(color: Color.black.opacity(0.07), radius: 5, x: 0, y: 5)
    }

    private func saveScheduledTeeTime() {
        struct TeeTime: Codable {
            var courseName: String
            var city: String
            var state: String
            var date: Date
            var par: Int?
            var slope: Int?
            var rating: Double?
        }
        let payload = TeeTime(
            courseName: detail.name,
            city: detail.city,
            state: detail.state,
            date: scheduledDate,
            par: detail.par,
            slope: selectedTee.slope,
            rating: selectedTee.rating
        )
        if let data = try? JSONEncoder().encode(payload),
           let json = String(data: data, encoding: .utf8) {
            nextTeeTimeJSON = json
        }
    }
}

extension View {
    func navigationSubtitle(_ subtitle: String) -> some View {
        self.modifier(NavigationSubtitle(subtitle: subtitle))
    }
}

struct NavigationSubtitle: ViewModifier {
    let subtitle: String

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    VStack {
                        Spacer()
                        Text(subtitle)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .frame(width: geo.size.width)
                            .padding(.bottom, 7)
                    }
                    .allowsHitTesting(false)
                }
            )
    }
}

extension CourseDetailView {
    static let details: [String: CourseDetail] = {
        var map: [String: CourseDetail] = [:]
        func tee(_ name: String, _ yardage: Int, _ rating: Double, _ slope: Int, _ color: Color) -> Tee {
            Tee(name: name, yardage: yardage, rating: rating, slope: slope, color: color)
        }

        map["Little Bennett Golf Course"] = CourseDetail(
            name: "Little Bennett Golf Course",
            city: "Clarksburg",
            state: "MD",
            par: 72,
            defaultRating: 72.4,
            defaultSlope: 131,
            tees: [
                tee("Blue", 6770, 72.4, 131, .blue),
                tee("White", 6125, 71.0, 128, .gray),
                tee("Gold", 5303, 68.2, 121, .yellow),
                tee("Red", 4818, 66.0, 114, .red)
            ],
            supportsNineHoles: false
        )

        map["Rattlewood Golf Course"] = CourseDetail(
            name: "Rattlewood Golf Course",
            city: "Mount Airy",
            state: "MD",
            par: 72,
            defaultRating: 71.2,
            defaultSlope: 129,
            tees: [
                tee("Blue", 6661, 71.2, 129, .blue),
                tee("White", 6104, 70.1, 126, .gray),
                tee("Gold", 5725, 69.0, 124, .yellow),
                tee("Red", 5092, 66.8, 118, .red)
            ],
            supportsNineHoles: false
        )

        map["Laytonsville Golf Course"] = CourseDetail(
            name: "Laytonsville Golf Course",
            city: "Laytonsville",
            state: "MD",
            par: 72,
            defaultRating: 71.2,
            defaultSlope: 127,
            tees: [
                tee("Blue", 6542, 71.2, 127, .blue),
                tee("White", 6207, 70.4, 124, .gray),
                tee("Gold", 5714, 69.5, 122, .yellow),
                tee("Red", 4936, 67.2, 116, .red)
            ],
            supportsNineHoles: false
        )

        map["Poolesville Golf Course"] = CourseDetail(
            name: "Poolesville Golf Course",
            city: "Poolesville",
            state: "MD",
            par: 72,
            defaultRating: 71.4,
            defaultSlope: 124,
            tees: [
                tee("Blue", 6405, 71.4, 124, .blue),
                tee("White", 6027, 70.2, 122, .gray),
                tee("Gold", 5596, 69.1, 120, .yellow),
                tee("Red", 4990, 67.0, 115, .red)
            ],
            supportsNineHoles: false
        )

        map["Hampshire Greens Golf Course"] = CourseDetail(
            name: "Hampshire Greens Golf Course",
            city: "Ashton",
            state: "MD",
            par: 72,
            defaultRating: 73.1,
            defaultSlope: 134,
            tees: [
                tee("Black", 6815, 73.1, 134, .black),
                tee("Blue", 6512, 72.0, 131, .blue),
                tee("Green", 5921, 70.0, 126, .green),
                tee("Tan", 5048, 67.0, 118, .brown)
            ],
            supportsNineHoles: false
        )

        map["Needwood Golf Course"] = CourseDetail(
            name: "Needwood Golf Course",
            city: "Derwood",
            state: "MD",
            par: 70,
            defaultRating: 68.8,
            defaultSlope: 122,
            tees: [
                tee("Blue", 6246, 68.8, 122, .blue),
                tee("White", 5971, 67.9, 120, .gray),
                tee("Gold", 5580, 66.8, 118, .yellow),
                tee("Red", 4586, 64.2, 112, .red)
            ],
            supportsNineHoles: true
        )

        map["Northwest Golf Course"] = CourseDetail(
            name: "Northwest Golf Course",
            city: "Silver Spring",
            state: "MD",
            par: 72,
            defaultRating: 74.9,
            defaultSlope: 131,
            tees: [
                tee("Black", 7376, 74.9, 131, .black),
                tee("Blue", 6827, 73.4, 128, .blue),
                tee("White", 6341, 72.0, 126, .gray),
                tee("Gold", 5211, 69.0, 118, .yellow)
            ],
            supportsNineHoles: true
        )

        map["Sligo Creek Golf Course"] = CourseDetail(
            name: "Sligo Creek Golf Course",
            city: "Silver Spring",
            state: "MD",
            par: 33,
            defaultRating: 62.3,
            defaultSlope: 109,
            tees: [
                tee("Blue", 2341, 62.3, 109, .blue),
                tee("White", 2246, 61.5, 107, .gray),
                tee("Gold", 2078, 60.7, 105, .yellow),
                tee("Red", 1907, 59.0, 100, .red)
            ],
            supportsNineHoles: true
        )

        map["Enterprise Golf Course"] = CourseDetail(
            name: "Enterprise Golf Course",
            city: "Mitchellville",
            state: "MD",
            par: 72,
            defaultRating: 71.5,
            defaultSlope: 120,
            tees: [
                tee("Blue", 6750, 71.5, 120, .blue),
                tee("White", 6335, 70.6, 118, .gray),
                tee("Gold", 5647, 69.2, 116, .yellow),
                tee("Red", 5027, 67.4, 112, .red)
            ],
            supportsNineHoles: true
        )

        map["Whiskey Creek Golf Club"] = CourseDetail(
            name: "Whiskey Creek Golf Club",
            city: "Frederick",
            state: "MD",
            par: 72,
            defaultRating: 74.6,
            defaultSlope: 138,
            tees: [
                tee("Black", 7001, 74.6, 138, .black),
                tee("Blue", 6591, 71.9, 128, .blue),
                tee("White", 5979, 69.5, 122, .gray),
                tee("Red", 5015, 71.2, 120, .red)
            ],
            supportsNineHoles: true
        )

        map["Maryland National Golf Club"] = CourseDetail(
            name: "Maryland National Golf Club",
            city: "Middletown",
            state: "MD",
            par: 71,
            defaultRating: 73.6,
            defaultSlope: 139,
            tees: [
                tee("Black", 6811, 73.6, 139, .black),
                tee("Gold", 6474, 72.1, 136, .yellow),
                tee("White", 6069, 70.8, 133, .gray),
                tee("Green", 5549, 69.2, 129, .green),
                tee("Red", 4844, 67.5, 124, .red)
            ],
            supportsNineHoles: true
        )

        map["Worthington Manor Golf Club"] = CourseDetail(
            name: "Worthington Manor Golf Club",
            city: "Urbana",
            state: "MD",
            par: 72,
            defaultRating: 74.0,
            defaultSlope: 139,
            tees: [
                tee("Championship", 7165, 74.0, 139, .black),
                tee("Black", 7034, 73.6, 138, .black),
                tee("Blue", 6525, 72.2, 135, .blue),
                tee("White", 6002, 70.9, 132, .gray),
                tee("Gold", 5403, 69.1, 128, .yellow)
            ],
            supportsNineHoles: true
        )

        map["Clustered Spires Golf Club"] = CourseDetail(
            name: "Clustered Spires Golf Club",
            city: "Frederick",
            state: "MD",
            par: 72,
            defaultRating: 72.7,
            defaultSlope: 130,
            tees: [
                tee("Black", 6893, 72.7, 130, .black),
                tee("White", 6203, 71.0, 128, .gray),
                tee("Green", 5401, 69.0, 122, .green),
                tee("Red", 5230, 67.8, 119, .red)
            ],
            supportsNineHoles: true
        )

        map["Richland Golf Club"] = CourseDetail(
            name: "Richland Golf Club",
            city: "Middletown",
            state: "MD",
            par: 72,
            defaultRating: 71.3,
            defaultSlope: 132,
            tees: [
                tee("Blue", 6764, 71.3, 132, .blue),
                tee("White", 6401, 70.2, 129, .gray),
                tee("Gold", 5976, 69.1, 126, .yellow),
                tee("Red", 5223, 67.4, 120, .red)
            ],
            supportsNineHoles: true
        )

        map["The Links at Challedon"] = CourseDetail(
            name: "The Links at Challedon",
            city: "Mount Airy",
            state: "MD",
            par: 72,
            defaultRating: 71.9,
            defaultSlope: 127,
            tees: [
                tee("Black", 6709, 71.9, 127, .black),
                tee("Gold", 6250, 70.8, 125, .yellow),
                tee("Silver", 5901, 69.8, 123, .gray),
                tee("Red", 5355, 68.0, 118, .red)
            ],
            supportsNineHoles: true
        )

        map["Oakmont Green Golf Course"] = CourseDetail(
            name: "Oakmont Green Golf Course",
            city: "Hampstead",
            state: "MD",
            par: 72,
            defaultRating: 71.6,
            defaultSlope: 128,
            tees: [
                tee("Blue", 6669, 71.6, 128, .blue),
                tee("White", 6408, 70.5, 126, .gray),
                tee("Gold", 5610, 69.2, 122, .yellow),
                tee("Red", 5129, 67.6, 118, .red)
            ],
            supportsNineHoles: true
        )

        map["River Downs Golf Club"] = CourseDetail(
            name: "River Downs Golf Club",
            city: "Finksburg",
            state: "MD",
            par: 72,
            defaultRating: 71.2,
            defaultSlope: 132,
            tees: [
                tee("Black", 6775, 71.2, 132, .black),
                tee("Blue", 6438, 70.5, 130, .blue),
                tee("White", 5989, 69.4, 127, .gray),
                tee("Gold", 5205, 68.0, 122, .yellow)
            ],
            supportsNineHoles: true
        )

        map["University of Maryland Golf Course"] = CourseDetail(
            name: "University of Maryland Golf Course",
            city: "College Park",
            state: "MD",
            par: 71,
            defaultRating: 73.7,
            defaultSlope: 137,
            tees: [
                tee("Terps", 7007, 73.7, 137, .red),
                tee("Black", 6672, 72.4, 134, .black),
                tee("White", 6094, 70.8, 130, .gray),
                tee("Red", 5742, 69.8, 126, .red)
            ],
            supportsNineHoles: true
        )

        return map
    }()
}

struct CourseDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            CourseDetailView(
                name: "Little Bennett Golf Course",
                city: "Clarksburg",
                state: "MD",
                fallbackPar: 72,
                fallbackRating: 72.4,
                fallbackSlope: 131
            )
        }
    }
}

