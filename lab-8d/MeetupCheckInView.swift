import SwiftUI

// MARK: - Models & Validation State

enum SessionTopic: String, CaseIterable, Identifiable {
    case designSystems = "Design Systems & Layout"
    case asyncFlows = "Modern Async Workflows"
    case appDiagnostics = "Performance & Diagnostics"

    var id: String { rawValue }

    var shortNote: String {
        switch self {
        case .designSystems:
            return "Adaptive containers, spacing, and typography scaling."
        case .asyncFlows:
            return "Structured concurrency, task cancellation, and state safety."
        case .appDiagnostics:
            return "Memory profiling, frame drops, and bottleneck checks."
        }
    }
}

struct MeetupPassDraft {
    var fullName: String = ""
    var emailAddress: String = ""
    var selectedTopic: SessionTopic = .designSystems
    var acceptedGuidelines: Bool = false
}

private struct PassReceipt {
    let referenceID: String
    let attendeeName: String
    let attendeeEmail: String
    let topicTitle: String
}

// MARK: - Main Registration View

struct MeetupCheckInView: View {
    @State private var draft = MeetupPassDraft()
    @State private var attemptedSubmit = false
    @State private var presentingReview = false
    @State private var receipt: PassReceipt?

    private var cleanedName: String {
        draft.fullName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var cleanedEmail: String {
        draft.emailAddress.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var nameValidationMessage: String? {
        guard attemptedSubmit || !draft.fullName.isEmpty else { return nil }
        if cleanedName.isEmpty {
            return "Full name is required."
        }
        if cleanedName.count < 2 {
            return "Enter at least 2 characters for your name."
        }
        return nil
    }

    private var emailValidationMessage: String? {
        guard attemptedSubmit || !draft.emailAddress.isEmpty else { return nil }
        if cleanedEmail.isEmpty {
            return "Email address is required."
        }
        let segments = cleanedEmail.split(separator: "@")
        let validDomain = segments.count == 2 && segments[1].contains(".") && !segments[0].isEmpty
        return validDomain ? nil : "Enter a valid email format (name@example.com)."
    }

    private var guidelinesValidationMessage: String? {
        guard attemptedSubmit && !draft.acceptedGuidelines else { return nil }
        return "Accept the event guidelines to continue."
    }

    private var canProceed: Bool {
        cleanedName.count >= 2 &&
        emailValidationMessage == nil &&
        !cleanedEmail.isEmpty &&
        draft.acceptedGuidelines
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        TextField("Full Name", text: $draft.fullName)
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .lineLimit(1)

                        if let nameValidationMessage {
                            Text(nameValidationMessage)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 3)

                    VStack(alignment: .leading, spacing: 6) {
                        TextField("Email Address", text: $draft.emailAddress)
                            .keyboardType(.emailAddress)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .lineLimit(1)

                        if let emailValidationMessage {
                            Text(emailValidationMessage)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .padding(.vertical, 3)
                } header: {
                    Text("Attendee Information")
                }

                Section {
                    Picker("Primary Session", selection: $draft.selectedTopic) {
                        ForEach(SessionTopic.allCases) { topic in
                            Text(topic.rawValue).tag(topic)
                        }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Track Overview")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(draft.selectedTopic.shortNote)
                            .font(.subheadline)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 3)
                } header: {
                    Text("Session Selection")
                }

                Section {
                    Toggle(isOn: $draft.acceptedGuidelines) {
                        Text("I agree to follow venue and community guidelines.")
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.vertical, 3)

                    if let guidelinesValidationMessage {
                        Text(guidelinesValidationMessage)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                } header: {
                    Text("Event Policy")
                }

                Section {
                    Button {
                        attemptedSubmit = true
                        guard canProceed else { return }
                        presentingReview = true
                    } label: {
                        HStack {
                            Spacer()
                            Text("Review & Register")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                    .disabled(!canProceed)
                } footer: {
                    Text("Complete name, valid email, and policy toggle to enable submission.")
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let receipt {
                    Section("Confirmed Pass") {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Pass Reference: \(receipt.referenceID)")
                                .font(.headline)
                            Text("Name: \(receipt.attendeeName)")
                                .font(.subheadline)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Email: \(receipt.attendeeEmail)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("Session: \(receipt.topicTitle)")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Meetup RSVP")
            .sheet(isPresented: $presentingReview) {
                PassSummarySheet(
                    name: cleanedName,
                    email: cleanedEmail,
                    topic: draft.selectedTopic,
                    onEdit: {
                        presentingReview = false
                    },
                    onConfirm: {
                        let codeSuffix = abs((cleanedName + cleanedEmail).hashValue) % 9000 + 1000
                        receipt = PassReceipt(
                            referenceID: "MTP-\(codeSuffix)",
                            attendeeName: cleanedName,
                            attendeeEmail: cleanedEmail,
                            topicTitle: draft.selectedTopic.rawValue
                        )
                        presentingReview = false
                    }
                )
            }
        }
    }
}

// MARK: - Review Sheet (Optional Extension)

private struct PassSummarySheet: View {
    let name: String
    let email: String
    let topic: SessionTopic
    let onEdit: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        NavigationStack {
            List {
                Section("Review Your RSVP") {
                    LabeledContent("Attendee", value: name)
                    LabeledContent("Email", value: email)
                    LabeledContent("Session", value: topic.rawValue)
                }
            }
            .navigationTitle("Confirm Details")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Edit", action: onEdit)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Confirm", action: onConfirm)
                }
            }
        }
    }
}

#Preview {
    MeetupCheckInView()
}
