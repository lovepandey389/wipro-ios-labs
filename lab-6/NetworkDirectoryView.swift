import SwiftUI

@MainActor
final class NetworkDirectoryViewModel: ObservableObject {
    enum LoadState {
        case idle
        case loading
        case loaded([DirectoryMember])
        case failure(String)
    }

    @Published private(set) var state: LoadState = .idle
    @Published var searchText: String = ""

    private let service: DirectoryServiceProtocol
    private var activeTask: Task<Void, Never>?

    init(service: DirectoryServiceProtocol = PublicDirectoryService()) {
        self.service = service
    }

    deinit {
        activeTask?.cancel()
    }

    func loadDirectory(forceRefresh: Bool = false) {
        if !forceRefresh, case .loaded = state, searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return
        }

        activeTask?.cancel()
        let query = searchText

        activeTask = Task {
            state = .loading
            do {
                let members = try await service.fetchMembers(searchQuery: query)
                guard !Task.isCancelled else { return }
                state = .loaded(members)
            } catch is CancellationError {
                return
            } catch let fetchError as DirectoryFetchError {
                guard !Task.isCancelled else { return }
                state = .failure(fetchError.errorDescription ?? "Unable to load directory.")
            } catch {
                guard !Task.isCancelled else { return }
                state = .failure(error.localizedDescription)
            }
        }
    }

    func scheduleDebouncedSearch() {
        activeTask?.cancel()
        let query = searchText

        activeTask = Task {
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            state = .loading
            do {
                let members = try await service.fetchMembers(searchQuery: query)
                guard !Task.isCancelled else { return }
                state = .loaded(members)
            } catch is CancellationError {
                return
            } catch let fetchError as DirectoryFetchError {
                guard !Task.isCancelled else { return }
                state = .failure(fetchError.errorDescription ?? "Unable to load directory.")
            } catch {
                guard !Task.isCancelled else { return }
                state = .failure(error.localizedDescription)
            }
        }
    }
}

struct NetworkDirectoryView: View {
    @StateObject private var viewModel = NetworkDirectoryViewModel()

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.state {
                case .idle, .loading:
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Fetching directory entries...")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                case .failure(let message):
                    VStack(spacing: 14) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.largeTitle)
                            .foregroundStyle(.orange)
                        Text(message)
                            .font(.body)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        Button("Retry") {
                            viewModel.loadDirectory(forceRefresh: true)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                case .loaded(let members):
                    List(members) { member in
                        NavigationLink(value: member) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(member.name)
                                    .font(.headline)
                                Text(member.primaryRoleLabel)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                    .refreshable {
                        viewModel.loadDirectory(forceRefresh: true)
                    }
                }
            }
            .navigationTitle("Team Directory")
            .searchable(text: $viewModel.searchText, prompt: "Filter by name, email, or company")
            .onChange(of: viewModel.searchText) { _, _ in
                viewModel.scheduleDebouncedSearch()
            }
            .navigationDestination(for: DirectoryMember.self) { member in
                MemberProfileDetailView(member: member)
            }
            .task {
                viewModel.loadDirectory()
            }
        }
    }
}

private struct MemberProfileDetailView: View {
    let member: DirectoryMember

    var body: some View {
        Form {
            Section("Identity") {
                LabeledContent("Name", value: member.name)
                LabeledContent("Username", value: "@\(member.username)")
            }
            Section("Contact") {
                LabeledContent("Email", value: member.email)
                LabeledContent("Phone", value: member.phone)
                LabeledContent("Website", value: member.website)
            }
            Section("Organization") {
                LabeledContent("Company", value: member.company.name)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Tagline")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(member.company.catchPhrase)
                        .font(.body)
                }
            }
        }
        .navigationTitle(member.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NetworkDirectoryView()
}
