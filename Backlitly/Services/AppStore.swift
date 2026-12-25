import Foundation
import Observation

@MainActor
@Observable
final class AppStore {
    var news: [NewsItem] = []
    var decisions: [Decision] = []
    var failedNames: [String] = []
    var isLoading = false
    var isLoadingDecisions = false
    var lastUpdate: Date?

    var hasOnboarded: Bool = false { didSet { defaults.set(hasOnboarded, forKey: "onboarded") } }
    var topics: Set<Topic> = [] { didSet { defaults.set(topics.map(\.rawValue), forKey: "topics") } }
    var followed: Set<Int> = [] { didSet { defaults.set(Array(followed), forKey: "followed") } }
    /// Resta sul telefono e viene inviata solo alla SEC, che la richiede.
    var email: String = "" { didSet { defaults.set(email, forKey: "email") } }

    @ObservationIgnored private let defaults = UserDefaults.standard

    private struct Cache: Codable {
        var news: [NewsItem]
        var decisions: [Decision]
        var date: Date?
    }

    private static var cacheURL: URL {
        URL.applicationSupportDirectory.appending(path: "cache.json")
    }

    init() {
        let d = UserDefaults.standard
        hasOnboarded = d.bool(forKey: "onboarded")
        if let saved = d.stringArray(forKey: "topics") {
            topics = Set(saved.compactMap(Topic.init(rawValue:)))
        } else {
            topics = Set(Topic.allCases)
        }
        if let saved = d.array(forKey: "followed") as? [Int] {
            followed = Set(saved)
        } else {
            followed = Catalog.defaultFollowed
        }
        email = d.string(forKey: "email") ?? ""
        if let data = try? Data(contentsOf: Self.cacheURL),
           let cache = try? JSONDecoder().decode(Cache.self, from: data) {
            news = cache.news
            decisions = cache.decisions
            lastUpdate = cache.date
        }
    }

    var hasEmail: Bool {
        email.range(of: "^[^@\\s]+@[^@\\s]+\\.[^@\\s]+$", options: .regularExpression) != nil
    }

    var orderedTopics: [Topic] { Topic.allCases.filter { topics.contains($0) } }

    var followedDecisions: [Decision] { decisions.filter { followed.contains($0.cik) } }

    func news(for topic: Topic?) -> [NewsItem] {
        news.filter { item in
            guard let t = item.source?.topic else { return false }
            return topic == nil ? topics.contains(t) : t == topic
        }
    }

    func refreshAll() async {
        await refreshNews()
        await refreshDecisions()
    }

    func refreshNews() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        let wanted = Catalog.sources.filter { topics.contains($0.topic) }
        var fresh: [String: [NewsItem]] = [:]
        var failed: [String] = []
        await withTaskGroup(of: (Source, [NewsItem]?).self) { group in
            for source in wanted {
                group.addTask { (source, try? await NewsService.fetch(source)) }
            }
            for await (source, items) in group {
                if let items { fresh[source.id] = items } else { failed.append(source.name) }
            }
        }
        // Una fonte che non risponde mantiene le notizie già scaricate.
        let kept = news.filter { fresh[$0.sourceID] == nil }
        var seen = Set<String>()
        news = (fresh.values.flatMap { $0 } + kept)
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.date > $1.date }
        failedNames = failed.sorted()
        if !fresh.isEmpty { lastUpdate = .now }
        save()
    }

    func refreshDecisions() async {
        guard hasEmail, !isLoadingDecisions else { return }
        isLoadingDecisions = true
        defer { isLoadingDecisions = false }
        let service = EdgarService(email: email)
        for company in Catalog.companies where followed.contains(company.cik) {
            // Una richiesta alla volta, ben sotto il limite della SEC.
            if let found = try? await service.decisions(for: company) {
                decisions = (decisions.filter { $0.cik != company.cik } + found).sorted { $0.date > $1.date }
            }
            try? await Task.sleep(for: .milliseconds(150))
        }
        save()
    }

    private func save() {
        let cache = Cache(news: news, decisions: decisions, date: lastUpdate)
        guard let data = try? JSONEncoder().encode(cache) else { return }
        try? FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
        try? data.write(to: Self.cacheURL, options: .atomic)
    }
}
