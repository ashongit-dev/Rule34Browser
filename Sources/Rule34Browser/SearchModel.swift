import Foundation
import Combine

@MainActor
final class SearchModel: ObservableObject {
    @Published private(set) var posts: [Rule34Post] = []
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var searchedTags: [String] = []
    @Published private(set) var hasSearched = false

    private var page = 0

    func search(tags input: String, credentials: APICredentials?) async {
        let tags = Self.parseTags(input)
        activeCredentials = nil
        guard !tags.isEmpty else {
            errorMessage = "Enter one or more tags to search."
            return
        }
        guard let credentials else {
            searchedTags = tags
            posts = []
            hasSearched = true
            errorMessage = "Set up API access with your Rule34 user ID and API key to search."
            return
        }

        searchedTags = tags
        posts = []
        page = 0
        hasSearched = true
        await loadPage(credentials: credentials)
    }

    func loadMore() async {
        guard hasSearched, !isLoading else { return }
        page += 1
        guard let credentials = activeCredentials else {
            page -= 1
            return
        }
        await loadPage(credentials: credentials)
    }

    nonisolated static func parseTags(_ input: String) -> [String] {
        var seen = Set<String>()
        return input
            .split(whereSeparator: { $0.isWhitespace || $0 == "," })
            .map(String.init)
            .filter { !$0.isEmpty && seen.insert($0.lowercased()).inserted }
    }

    private var activeCredentials: APICredentials?

    private func loadPage(credentials: APICredentials) async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        activeCredentials = credentials
        defer { isLoading = false }

        do {
            let fetchedPosts = try await Rule34API.fetch(
                tags: searchedTags,
                page: page,
                credentials: credentials
            )
            posts.append(contentsOf: fetchedPosts.filter { !posts.contains($0) })
        } catch {
            if page > 0 { page -= 1 }
            errorMessage = error.localizedDescription
        }
    }
}

private enum Rule34API {
    static func fetch(
        tags: [String],
        page: Int,
        credentials: APICredentials
    ) async throws -> [Rule34Post] {
        var components = URLComponents(string: "https://api.rule34.xxx/index.php")!
        components.queryItems = [
            URLQueryItem(name: "page", value: "dapi"),
            URLQueryItem(name: "s", value: "post"),
            URLQueryItem(name: "q", value: "index"),
            URLQueryItem(name: "json", value: "1"),
            URLQueryItem(name: "tags", value: tags.joined(separator: " ")),
            URLQueryItem(name: "pid", value: String(page)),
            URLQueryItem(name: "user_id", value: credentials.userID),
            URLQueryItem(name: "api_key", value: credentials.apiKey)
        ]
        guard let url = components.url else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 30
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let response = response as? HTTPURLResponse,
              (200..<300).contains(response.statusCode) else {
            throw URLError(.badServerResponse)
        }
        do {
            return try JSONDecoder().decode([Rule34Post].self, from: data)
        } catch {
            if let message = try? JSONDecoder().decode(String.self, from: data) {
                throw Rule34APIError.serverMessage(message)
            }
            throw error
        }
    }
}

private enum Rule34APIError: LocalizedError {
    case serverMessage(String)

    var errorDescription: String? {
        switch self {
        case .serverMessage(let message):
            return message
        }
    }
}
