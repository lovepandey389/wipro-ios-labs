import SwiftUI

struct FitnessClassItem: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let instructor: String
    let schedule: String
}

struct ClassBookingView: View {
    private let classes = [
        FitnessClassItem(title: "Morning Mobility", instructor: "Rohan", schedule: "07:00 AM"),
        FitnessClassItem(title: "Core Conditioning", instructor: "Ananya", schedule: "06:00 PM")
    ]

    @State private var selectedClassID: UUID?
    @State private var memberName = ""
    @State private var statusText = "Ready to book"

    private var activeClassID: UUID {
        selectedClassID ?? classes[0].id
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Class Selection") {
                    Picker("Class", selection: Binding(
                        get: { activeClassID },
                        set: { selectedClassID = $0 }
                    )) {
                        ForEach(classes) { item in
                            Text(item.title).tag(item.id)
                        }
                    }
                    .accessibilityIdentifier("classPicker")
                }

                Section("Member Details") {
                    TextField("Member Name", text: $memberName)
                        .accessibilityIdentifier("memberNameField")
                }

                Section {
                    Button("Reserve Spot") {
                        let trimmed = memberName.trimmingCharacters(in: .whitespacesAndNewlines)
                        if trimmed.isEmpty {
                            statusText = "Error: Enter a member name first."
                        } else {
                            let bookedClass = classes.first(where: { $0.id == activeClassID })?.title ?? "Class"
                            statusText = "Booked \(bookedClass) for \(trimmed)"
                        }
                    }
                    .accessibilityIdentifier("reserveSpotButton")
                }

                Section("Status") {
                    Text(statusText)
                        .accessibilityIdentifier("bookingStatusLabel")
                }
            }
            .navigationTitle("Class Booking")
        }
    }
}

#Preview {
    ClassBookingView()
}
