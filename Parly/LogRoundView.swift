import SwiftUI

struct LogRoundView: View {
    @State private var navigationSelection: NavigationDestination?

    private enum NavigationDestination: Hashable {
        case pickCourse
        case manualEntry
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    cards
                    Spacer(minLength: 16)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 40)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(.hidden, for: .navigationBar)
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationDestination(for: NavigationDestination.self) { destination in
                switch destination {
                case .pickCourse:
                    EnterRoundView(mode: .pick)
                case .manualEntry:
                    EnterRoundView(mode: .manual)
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Log a Round")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Color.hex(0x0D1B2A))
            Text("Choose how you want to enter your round")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var cards: some View {
        VStack(spacing: 14) {
            Button {
                navigationSelection = .pickCourse
            } label: {
                card(icon: "list.bullet", title: "Pick a Course", subtitle: "Select from your course list")
            }
            .buttonStyle(.plain)

            Button {
                navigationSelection = .manualEntry
            } label: {
                card(icon: "square.and.pencil", title: "Manual Entry", subtitle: "Type in course details")
            }
            .buttonStyle(.plain)
        }
        .navigationDestination(isPresented: Binding(
            get: { navigationSelection != nil },
            set: { isActive in if !isActive { navigationSelection = nil } }
        )) {
            if let destination = navigationSelection {
                switch destination {
                case .pickCourse:
                    EnterRoundView(mode: .pick)
                case .manualEntry:
                    EnterRoundView(mode: .manual)
                }
            } else {
                EmptyView()
            }
        }
    }

    private func card(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.black)
                Image(systemName: icon)
                    .foregroundStyle(.white)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Color.hex(0x0D1B2A))
                Text(subtitle)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.secondary)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color.white)
                .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
        )
    }
}

// Assuming EnterRoundView is defined somewhere else in the project.
// We add this mode enum extension to match the requested interface:

extension EnterRoundView {
    enum Mode {
        case pick
        case manual
    }

    init(mode: Mode) {
        self.init()
        // Insert mode handling here if EnterRoundView supports it; placeholder for now.
        // If not supported, refactor EnterRoundView accordingly.
    }
}

#Preview { LogRoundView() }
