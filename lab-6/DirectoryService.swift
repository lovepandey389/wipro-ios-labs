import Foundation

struct DirectoryMember: Codable, Identifiable, Hashable {
    let id: Int
    let name: String
    let username: String
    let email: String
    let phone: String
    let website: String
    let company: DirectoryCompany

    var primaryRoleLabel: String {
        "\(company.name) · @\(username)"
    }
}

struct DirectoryCompany: Codable, Hashable {
    let name: String
    let catchPhrase: String
}

enum DirectoryFetchError: LocalizedError {
    case invalidEndpoint
    case badStatus(Int)
    case decodingFailed
    case emptyDirectory
    case transportFailure(String)

    var errorDescription: String? {
        switch self {
        case .invalidEndpoint:
            return "Could not construct a valid directory request URL."
        case .badStatus(let code):
            return "Server returned an unexpected HTTP status (\(code))."
        case .decodingFailed:
            return "Received unexpected data format from the directory service."
        case .emptyDirectory:
            return "No directory records matched your request."
        case .transportFailure(let detail):
            return "Network request failed: \(detail)"
        }
    }
}

protocol DirectoryServiceProtocol {
    func fetchMembers(searchQuery: String) async throws -> [DirectoryMember]
}

struct PublicDirectoryService: DirectoryServiceProtocol {
    static let endpointURLString = "https://jsonplaceholder.typicode.com/users"

    private let session: URLSession
    private let decoder: JSONDecoder

    init(session: URLSession = .shared, decoder: JSONDecoder = JSONDecoder()) {
        self.session = session
        self.decoder = decoder
    }

    func fetchMembers(searchQuery: String) async throws -> [DirectoryMember] {
        guard var components = URLComponents(string: Self.endpointURLString) else {
            throw DirectoryFetchError.invalidEndpoint
        }

        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            components.queryItems = [URLQueryItem(name: "q", value: trimmed)]
        }

        guard let requestURL = components.url else {
            throw DirectoryFetchError.invalidEndpoint
        }

        var request = URLRequest(url: requestURL)
        request.httpMethod = "GET"
        request.timeoutInterval = 20

        let data: Data
        let response: URLResponse

        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw DirectoryFetchError.transportFailure(error.localizedDescription)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw DirectoryFetchError.badStatus(-1)
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw DirectoryFetchError.badStatus(httpResponse.statusCode)
        }

        let decodedMembers: [DirectoryMember]
        do {
            decodedMembers = try decoder.decode([DirectoryMember].self, from: data)
        } catch {
            throw DirectoryFetchError.decodingFailed
        }

        let filteredMembers: [DirectoryMember]
        if trimmed.isEmpty {
            filteredMembers = decodedMembers
        } else {
            let needle = trimmed.lowercased()
            filteredMembers = decodedMembers.filter { member in
                member.name.lowercased().contains(needle) ||
                member.email.lowercased().contains(needle) ||
                member.company.name.lowercased().contains(needle)
            }
        }

        guard !filteredMembers.isEmpty else {
            throw DirectoryFetchError.emptyDirectory
        }

        return filteredMembers
    }
}
