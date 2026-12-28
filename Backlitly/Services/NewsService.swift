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
    private static func limit(for topic: Topic) -> Int {
        switch topic {
        case .tecnologia: return 8
        case .citta: return 25
        case .politica: return 20
        default: return 12
        }
    }

    static func fetch(_ source: Source) async throws -> [NewsItem] {
        guard let url = URL(string: source.feed) else { return [] }
        var request = URLRequest(url: url, timeoutInterval: 25)
        request.setValue("Backlitly/0.7 (app iOS)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 { throw FetchError.status(http.statusCode) }
        return FeedParser(sourceID: source.id).parse(data, limit: limit(for: source.topic))
    }
}
