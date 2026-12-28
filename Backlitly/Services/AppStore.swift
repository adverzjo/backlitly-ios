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
    var failedNames: [String] = []
    var isLoading = false
    var lastUpdate: Date?
    /// Titoli tradotti sul telefono, per identificativo della notizia.
    var italianTitles: [String: String] = [:]
    var translationFailed = false
    var translationRequest = 0
    @ObservationIgnored private var needsAnother = false
    @ObservationIgnored var digests: [String: Digest] = [:]

    var hasOnboarded: Bool = false { didSet { defaults.set(hasOnboarded, forKey: "onboarded") } }
    var topics: Set<Topic> = [] { didSet { defaults.set(topics.map(\.rawValue), forKey: "topics") } }
    var city: City? { didSet { store(city, key: "citta") } }
    var papers: [CustomPaper] = [] { didSet { store(papers, key: "testate"); Catalog.custom = papers.map(\.source) } }
    var lawTrends: Digest?

    @ObservationIgnored private let defaults = UserDefaults.standard

    private struct Cache: Codable {
        var news: [NewsItem]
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
            topics = Set(Topic.choices)
        }
        d.set(true, forKey: "temaFuturo")
        d.set(true, forKey: "temiScienzaMente")
        // L'email serviva solo alla vecchia sezione Decisioni: non va conservata.
        d.removeObject(forKey: "email")
        d.removeObject(forKey: "followed")
        city = Self.load(City.self, key: "citta")
        #if DEBUG
        // Solo per le anteprime automatiche.
        if let name = d.string(forKey: "cittaProva") { city = Places.cities.first { $0.name == name } }
        #endif
        papers = Self.load([CustomPaper].self, key: "testate") ?? []
        Catalog.custom = papers.map(\.source)
        if let data = try? Data(contentsOf: Self.cacheURL),
           let cache = try? JSONDecoder().decode(Cache.self, from: data) {
            news = cache.news.filter(NewsFilter.keeps)
            lastUpdate = cache.date
            italianTitles = cache.titles ?? [:]
        }
    }

    private func store<T: Encodable>(_ value: T?, key: String) {
        defaults.set(value.flatMap { try? JSONEncoder().encode($0) }, forKey: key)
    }

    private static func load<T: Decodable>(_ type: T.Type, key: String) -> T? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    /// Testate della provincia più quelle aggiunte a mano.
    var localSources: [Source] { (city.map(Places.sources) ?? []) + papers.map(\.source) }

    var localNews: [NewsItem] {
        let ids = Set(localSources.map(\.id))
        return news.filter { ids.contains($0.sourceID) }
    }

    var orderedTopics: [Topic] { Topic.choices.filter { topics.contains($0) } }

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

    func refreshNews() async {
        guard !isLoading else { needsAnother = true; return }
        isLoading = true
        defer {
            isLoading = false
            // La città può cambiare mentre si scarica: in quel caso si ricomincia.
            if needsAnother { needsAnother = false; Task { await refreshNews() } }
        }
        let wanted = Catalog.sources.filter { topics.contains($0.topic) } + localSources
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

    private func save() {
        let cache = Cache(news: news, date: lastUpdate, titles: italianTitles)
        guard let data = try? JSONEncoder().encode(cache) else { return }
        try? FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
        try? data.write(to: Self.cacheURL, options: .atomic)
    }
}
