import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    // Persisted Settings
    @AppStorage("userFullName") private var userFullName: String = "Jordan Smith"
    @AppStorage("username") private var username: String = "jordan"
    @AppStorage("userBio") private var userBio: String = ""

    @AppStorage("units") private var units: String = "Yards" // Yards or Meters
    @AppStorage("defaultTees") private var defaultTees: String = "White"
    @AppStorage("scoringStableford") private var scoringStableford: Bool = false

    @AppStorage("notifRoundReminders") private var notifRoundReminders: Bool = true
    @AppStorage("notifFriendActivity") private var notifFriendActivity: Bool = true
    @AppStorage("hapticsEnabled") private var hapticsEnabled: Bool = true

    @AppStorage("discoverable") private var discoverable: Bool = true
    @AppStorage("sharingAuto") private var sharingAuto: Bool = false
    @AppStorage("blockedUsersCount") private var blockedUsersCount: Int = 0

    @AppStorage("appearance") private var appearance: String = "System"
    @AppStorage("locationEnabled") private var locationEnabled: Bool = true
    @AppStorage("experimentalFeatures") private var experimentalFeatures: Bool = false

    @AppStorage("icloudSync") private var icloudSync: Bool = false
    
    @State private var showLogin: Bool = false

    var body: some View {
        ZStack {
            Color(uiColor: .systemGroupedBackground).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    VStack(spacing: 14) {
                        SettingsSectionCard(icon: "person.circle", iconBG: Color.blue.opacity(0.12), iconFG: Color.blue, title: "Profile & Account", subtitle: "Personal information and bio", defaultExpanded: true) {
                            VStack(spacing: 10) {
                                editableRow(title: "Name", value: $userFullName)
                                editableRow(title: "Username", value: $username, prefix: "@")
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Bio")
                                        .foregroundStyle(.secondary)
                                    TextField("Enter a short bio", text: $userBio, axis: .vertical)
                                        .textFieldStyle(.roundedBorder)
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color(uiColor: .secondarySystemBackground))
                                )
                            }
                        }
                        SettingsSectionCard(icon: "slider.horizontal.3", iconBG: Color.green.opacity(0.12), iconFG: Color.green, title: "Game Preferences", subtitle: "Units, defaults, and scoring") {
                            VStack(spacing: 10) {
                                pickerRow(title: "Units", selection: $units, options: ["Yards", "Meters"])
                                pickerRow(title: "Default tees", selection: $defaultTees, options: ["Red", "Gold", "White", "Blue", "Black"]) 
                                toggleRow(title: "Scoring: Stableford", isOn: $scoringStableford)
                            }
                        }
                        SettingsSectionCard(icon: "bell", iconBG: Color.purple.opacity(0.12), iconFG: Color.purple, title: "Notifications", subtitle: "Alerts and haptic feedback") {
                            VStack(spacing: 10) {
                                toggleRow(title: "Round reminders", isOn: $notifRoundReminders)
                                toggleRow(title: "Friend activity", isOn: $notifFriendActivity)
                                toggleRow(title: "Haptics", isOn: $hapticsEnabled)
                            }
                        }
                        SettingsSectionCard(icon: "person.2", iconBG: Color.orange.opacity(0.12), iconFG: Color.orange, title: "Privacy & Social", subtitle: "Friends and sharing settings") {
                            VStack(spacing: 10) {
                                toggleRow(title: "Discoverability", isOn: $discoverable)
                                toggleRow(title: "Sharing", isOn: $sharingAuto)
                                HStack {
                                    Text("Blocked users")
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Stepper(value: $blockedUsersCount, in: 0...999) { Text("\(blockedUsersCount)") }
                                        .labelsHidden()
                                }
                                .padding(12)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Color(uiColor: .secondarySystemBackground))
                                )
                            }
                        }
                        SettingsSectionCard(icon: "externaldrive", iconBG: Color.teal.opacity(0.12), iconFG: Color.teal, title: "Data & Storage", subtitle: "Export, import, and manage data") {
                            VStack(spacing: 10) {
                                toggleRow(title: "iCloud sync", isOn: $icloudSync)
                                buttonRow(title: "Export data") { /* hook up exporter */ }
                                buttonRow(title: "Manage storage") { /* hook up storage manager */ }
                            }
                        }
                        SettingsSectionCard(icon: "questionmark.circle", iconBG: Color.pink.opacity(0.12), iconFG: Color.pink, title: "Support & Help", subtitle: "Get help and contact us") {
                            VStack(spacing: 10) {
                                buttonRow(title: "FAQ") { /* open FAQ */ }
                                buttonRow(title: "Contact support") { /* open mailto */ }
                                buttonRow(title: "Feedback") { /* open feedback form */ }
                            }
                        }
                    }
                    .padding(.horizontal, 16)

                    signOutRow
                        .padding(.horizontal, 16)
                        .padding(.top, 8)

                    Spacer(minLength: 12)
                }
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showLogin) {
            NavigationStack {
                LoginScreen()
            }
        }
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .foregroundStyle(Color.hex(0x0D1B2A))
                        .frame(width: 36, height: 36)
                        .contentShape(Rectangle())
                }
            }
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("Settings")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(Color.hex(0x0D1B2A))
                    Text("Customize your experience")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func placeholderRows(_ titles: [String]) -> some View {
        VStack(spacing: 10) {
            ForEach(titles, id: \.self) { t in
                HStack {
                    Text(t)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                }
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(uiColor: .secondarySystemBackground))
                )
            }
        }
        .padding(.top, 6)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("General")
                .font(.title2).bold()
                .foregroundStyle(Color.hex(0x0D1B2A))
            Text("Manage your profile, preferences, and app settings")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    private var signOutRow: some View {
        Button(action: { showLogin = true }) {
            HStack(spacing: 10) {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .foregroundStyle(.red)
                Text("Sign Out")
                    .fontWeight(.semibold)
                    .foregroundStyle(.red)
                Spacer()
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color.black.opacity(0.06), radius: 6, x: 0, y: 2)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Row Helpers
    private func editableRow(title: String, value: Binding<String>, prefix: String? = nil) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            HStack(spacing: 6) {
                if let prefix = prefix { Text(prefix).foregroundStyle(.secondary) }
                TextField(title, text: value)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .foregroundStyle(Color.hex(0x0D1B2A))
                    .frame(minWidth: 80)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    private func toggleRow(title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Toggle("", isOn: isOn).labelsHidden()
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    private func pickerRow(title: String, selection: Binding<String>, options: [String]) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer()
            Picker(title, selection: selection) {
                ForEach(options, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color(uiColor: .secondarySystemBackground))
        )
    }

    private func buttonRow(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.secondary)
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color(uiColor: .secondarySystemBackground))
            )
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsSectionCard<Content: View>: View {
    let icon: String
    let iconBG: Color
    let iconFG: Color
    let title: String
    let subtitle: String
    @ViewBuilder var content: Content

    @State private var expanded: Bool

    init(icon: String, iconBG: Color, iconFG: Color, title: String, subtitle: String, defaultExpanded: Bool = false, @ViewBuilder content: () -> Content) {
        self.icon = icon
        self.iconBG = iconBG
        self.iconFG = iconFG
        self.title = title
        self.subtitle = subtitle
        self.content = content()
        self._expanded = State(initialValue: defaultExpanded)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                ZStack {
                    Circle().fill(iconBG)
                    Image(systemName: icon)
                        .foregroundStyle(iconFG)
                }
                .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(Color.hex(0x0D1B2A))
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: expanded ? "chevron.up" : "chevron.down")
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .onTapGesture { withAnimation(.easeInOut(duration: 0.25)) { expanded.toggle() } }

            if expanded {
                content
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
                .overlay(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .stroke(Color.black.opacity(0.08), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.06), radius: 8, x: 0, y: 3)
        )
    }
}

// Local fallback for Color.hex used across the app, defined here in case it doesn't exist in this file's scope.
private extension Color {
    static func hex(_ hex: UInt32, alpha: Double = 1.0) -> Color {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        return Color(red: r, green: g, blue: b).opacity(alpha)
    }
}

#Preview {
    SettingsView()
}
