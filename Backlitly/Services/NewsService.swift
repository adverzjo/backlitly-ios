import Foundation

enum FetchError: LocalizedError {
    case status(Int)
    case empty

    var errorDescription: String? {
        switch self {
        case .status(let code): return "Il sito ha risposto con l'errore \(code)."
        case .empty: return "Nessun contenuto disponibile."
        }
    }
}

enum NewsService {
    static func fetch(_ source: Source) async throws -> [NewsItem] {
        guard let url = URL(string: source.feed) else { return [] }
        var request = URLRequest(url: url, timeoutInterval: 25)
        request.setValue("Backlitly/0.2 (app iOS)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 { throw FetchError.status(http.statusCode) }
        return FeedParser(sourceID: source.id).parse(data, limit: source.topic == .tecnologia ? 8 : 12)
    }
}
