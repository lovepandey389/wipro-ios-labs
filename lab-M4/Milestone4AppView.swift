import SwiftUI

// MARK: - Models & Shared State

struct CampusSession: Identifiable, Hashable {
    let id: UUID
    let title: String
    let track: String
    let room: String
    let summary: String
}

enum RSVPStatus: Equatable {
    case idle
    case submitting
    case confirmed(code: String)
    case failed(message: String)
}

@MainActor
final class CampusCatalogStore: ObservableObject {
    @Published var sessions: [CampusSession] = [
        CampusSession(
            id: UUID(),
            title: "Adaptive SwiftUI Stacks",
            track: "UI & Layout",
            room: "Lab 204",
            summary: "Building responsive layouts with NavigationStack, sheets, and dynamic type."
        ),
        CampusSession(
            id: UUID(),
            title: "State & Binding Patterns",
            track: "Architecture",
            room: "Hall B",
            summary: "Keeping multiple views synchronized using single sources of truth."
        ),
        CampusSession(
            id: UUID(),
            title: "Target & Info Settings Walk",
            track: "Configuration",
            room: "Lab 108",
            summary: "Inspecting bundle IDs, deployment targets, build modes, and privacy keys."
        )
    ]

    @Published var favoriteIDs: Set<UUID> = []

    func isFavorite(_ session: CampusSession) -> Bool {
        favoriteIDs.contains(session.id)
    }

    func toggleFavorite(for session: CampusSession) {
        if favoriteIDs.contains(session.id) {
            favoriteIDs.remove(session.id)
        } else {
            favoriteIDs.insert(session.id)
        }
    }
}

// MARK: - Root List & Detail Flow (Tasks 1 & 2)

struct Milestone4AppView: View {
    @StateObject private var store = CampusCatalogStore()
    @State private var showingRSVPForm = false

    var body: some View {
        NavigationStack {
            List {
                Section("Saved Favourites (\(store.favoriteIDs.count))") {
                    let saved = store.sessions.filter { store.isFavorite($0) }
                    if saved.isEmpty {
                        Text("No favourites saved yet. Open any session to bookmark it.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(saved) { session in
                            NavigationLink(value: session) {
                                SessionRowView(
                                    session: session,
                                    isFavorite: true,
                                    onToggleFavorite: { store.toggleFavorite(for: session) }
                                )
                            }
                        }
                    }
                }

                Section("All Sessions") {
                    ForEach(store.sessions) { session in
                        NavigationLink(value: session) {
                            SessionRowView(
                                session: session,
                                isFavorite: store.isFavorite(session),
                                onToggleFavorite: { store.toggleFavorite(for: session) }
                            )
                        }
                    }
                }
            }
            .navigationTitle("Milestone 4 Explorer")
            .navigationDestination(for: CampusSession.self) { session in
                SessionDetailView(
                    session: session,
                    isFavorite: Binding(
                        get: { store.isFavorite(session) },
                        set: { _ in store.toggleFavorite(for: session) }
                    )
                )
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("RSVP Form") {
                        showingRSVPForm = true
                    }
                }
            }
            .sheet(isPresented: $showingRSVPForm) {
                ValidatedRSVPView(sessions: store.sessions)
            }
        }
    }
}

private struct SessionRowView: View {
    let session: CampusSession
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(session.title)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(session.track) · \(session.room)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .foregroundStyle(isFavorite ? .yellow : .gray)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }
}

private struct SessionDetailView: View {
    let session: CampusSession
    @Binding var isFavorite: Bool

    var body: some View {
        Form {
            Section("Session Details") {
                LabeledContent("Title", value: session.title)
                LabeledContent("Track", value: session.track)
                LabeledContent("Location", value: session.room)
            }

            Section("Overview") {
                Text(session.summary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section("Bookmark") {
                Toggle("Mark as Favourite", isOn: $isFavorite)
            }
        }
        .navigationTitle(session.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Validated Form with Async States (Task 3)

struct ValidatedRSVPView: View {
    let sessions: [CampusSession]

    @Environment(\.dismiss) private var dismiss
    @State private var studentName = ""
    @State private var studentEmail = ""
    @State private var chosenSessionID: UUID?
    @State private var status: RSVPStatus = .idle

    private var trimmedName: String {
        studentName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var trimmedEmail: String {
        studentEmail.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var isInputValid: Bool {
        trimmedName.count >= 2 &&
        trimmedEmail.contains("@") &&
        trimmedEmail.contains(".") &&
        (chosenSessionID != nil || !sessions.isEmpty)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Attendee") {
                    TextField("Student Name", text: $studentName)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()

                    TextField("Student Email", text: $studentEmail)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("Preferred Session") {
                    Picker("Session", selection: Binding(
                        get: { chosenSessionID ?? sessions.first?.id ?? UUID() },
                        set: { chosenSessionID = $0 }
                    )) {
                        ForEach(sessions) { session in
                            Text(session.title).tag(session.id)
                        }
                    }
                }

                Section {
                    Button {
                        Task { await submitRSVP() }
                    } label: {
                        HStack {
                            Spacer()
                            if case .submitting = status {
                                ProgressView()
                            } else {
                                Text("Confirm Seat")
                                    .fontWeight(.semibold)
                            }
                            Spacer()
                        }
                    }
                    .disabled(!isInputValid || status == .submitting)
                }

                switch status {
                case .idle:
                    EmptyView()
                case .submitting:
                    Section("Status") {
                        Text("Submitting registration...")
                            .foregroundStyle(.secondary)
                    }
                case .confirmed(let code):
                    Section("Confirmed") {
                        LabeledContent("Confirmation ID", value: code)
                        LabeledContent("Attendee", value: trimmedName)
                    }
                case .failed(let message):
                    Section("Validation / Submission Error") {
                        Text(message)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .navigationTitle("Session RSVP")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private func submitRSVP() async {
        guard trimmedName.count >= 2 else {
            status = .failed(message: "Enter at least 2 characters for your name.")
            return
        }
        guard trimmedEmail.contains("@"), trimmedEmail.contains(".") else {
            status = .failed(message: "Enter a valid email address before submitting.")
            return
        }

        status = .submitting
        try? await Task.sleep(for: .milliseconds(500))

        let suffix = abs((trimmedName + trimmedEmail).hashValue) % 9000 + 1000
        status = .confirmed(code: "M4-\(suffix)")
    }
}

#Preview {
    Milestone4AppView()
}
