import Foundation
import Observation
import NaturalLanguage
import Translation

enum Language {
    /// Le fonti italiane a volte ripubblicano gli articoli tradotti in inglese.
    static func isSurelyEnglish(_ text: String) -> Bool {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.english, .italian]
        recognizer.processString(text)
        return (recognizer.languageHypotheses(withMaximum: 1)[.english] ?? 0) > 0.9
    }

    /// Alcune fonti pubblicano lo stesso articolo in molte lingue: bastano italiano e inglese.
    static func isReadable(_ text: String) -> Bool {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.english, .italian, .french, .german, .spanish, .portuguese]
        recognizer.processString(text)
        let best = recognizer.languageHypotheses(withMaximum: 1).first
        guard let best, best.value > 0.8 else { return true }
        return best.key == .english || best.key == .italian
    }

    static func isEnglish(_ text: String) -> Bool {
        let recognizer = NLLanguageRecognizer()
        recognizer.languageConstraints = [.english, .italian]
        recognizer.processString(text)
        return recognizer.dominantLanguage == .english
    }
}

@MainActor
@Observable
final class AppStore {
    var news: [NewsItem] = []
    var decisions: [Decision] = []
    var failedNames: [String] = []
    var isLoading = false
    var isLoadingDecisions = false
    var lastUpdate: Date?
    /// Titoli tradotti sul telefono, per identificativo della notizia.
    var italianTitles: [String: String] = [:]
    var translationFailed = false
    var translationRequest = 0
    @ObservationIgnored var digests: [String: Digest] = [:]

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
        var titles: [String: String]?
    }

    private static var cacheURL: URL {
        URL.applicationSupportDirectory.appending(path: "cache.json")
    }

    init() {
        let d = UserDefaults.standard
        hasOnboarded = d.bool(forKey: "onboarded")
        if let saved = d.stringArray(forKey: "topics") {
            topics = Set(saved.compactMap(Topic.init(rawValue:)))
            // Chi aveva già l'app trova attivo anche il nuovo tema.
            if !d.bool(forKey: "temaFuturo") { topics.insert(.futuro) }
            if !d.bool(forKey: "temiScienzaMente") { topics.formUnion([.scienza, .psicologia]) }
        } else {
            topics = Set(Topic.allCases)
        }
        if let saved = d.array(forKey: "followed") as? [Int] {
            followed = Set(saved)
        } else {
            followed = Catalog.defaultFollowed
        }
        d.set(true, forKey: "temaFuturo")
        d.set(true, forKey: "temiScienzaMente")
        email = d.string(forKey: "email") ?? ""
        if let data = try? Data(contentsOf: Self.cacheURL),
           let cache = try? JSONDecoder().decode(Cache.self, from: data) {
            news = cache.news.filter(NewsFilter.keeps)
            decisions = cache.decisions
            lastUpdate = cache.date
            italianTitles = cache.titles ?? [:]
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

    func title(of item: NewsItem) -> String { italianTitles[item.id] ?? item.title }

    var untranslated: [NewsItem] {
        news.filter { italianTitles[$0.id] == nil && $0.source?.language != "IT" && Language.isEnglish($0.title) }
    }

    /// Traduce a gruppi, così i titoli in italiano compaiono man mano.
    func translateTitles(with session: TranslationSession) async {
        let waiting = untranslated
        guard !waiting.isEmpty else { return }
        do {
            for start in stride(from: 0, to: waiting.count, by: 30) {
                let group = waiting[start..<min(start + 30, waiting.count)]
                let requests = group.map { TranslationSession.Request(sourceText: $0.title, clientIdentifier: $0.id) }
                for answer in try await session.translations(from: requests) {
                    if let id = answer.clientIdentifier { italianTitles[id] = answer.targetText }
                }
            }
            translationFailed = false
        } catch is CancellationError {
            return
        } catch {
            translationFailed = true
        }
        save()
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
        let kept = news.filter { fresh[$0.sourceID] == nil && $0.source != nil && NewsFilter.keeps($0) }
        var seen = Set<String>()
        news = (fresh.values.flatMap { $0 } + kept)
            .filter { seen.insert($0.id).inserted }
            .sorted { $0.date > $1.date }
        failedNames = failed.sorted()
        if !fresh.isEmpty { lastUpdate = .now }
        let ids = Set(news.map(\.id))
        italianTitles = italianTitles.filter { ids.contains($0.key) }
        translationRequest += 1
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
        let cache = Cache(news: news, decisions: decisions, date: lastUpdate, titles: italianTitles)
        guard let data = try? JSONEncoder().encode(cache) else { return }
        try? FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
        try? data.write(to: Self.cacheURL, options: .atomic)
    }
}
