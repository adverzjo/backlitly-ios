import SwiftUI

struct NewsView: View {
    @Environment(AppStore.self) private var store
    @State private var topic: Topic?
    @State private var area: Area?
    @State private var theme: LawTheme?
    @State private var query = ""
    @State private var path: [NewsItem] = []

    private var items: [NewsItem] {
        var base = store.news(for: topic)
        if let area, area.topic == topic { base = base.filter { $0.belongs(to: area) } }
        if topic == .politica, let theme { base = base.filter(theme.matches) }
        guard !query.isEmpty else { return base }
        return base.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || store.title(of: $0).localizedCaseInsensitiveContains(query)
        }
    }

    private var days: [(day: Date, items: [NewsItem])] {
        let shown = Set(highlights.map(\.id))
        return Dictionary(grouping: items.filter { !shown.contains($0.id) }) { Calendar.current.startOfDay(for: $0.date) }
            .sorted { $0.key > $1.key }
            .map { (day: $0.key, items: Self.mixed($0.value)) }
    }

    /// In apertura, le notizie più recenti scritte per tutti: una per fonte, alternando i temi.
    private var highlights: [NewsItem] {
        guard topic == nil, query.isEmpty else { return [] }
        var used = Set<String>()
        let candidates = items.filter { $0.source?.forEveryone == true && used.insert($0.sourceID).inserted }
        let order: [Topic] = [.futuro, .scienza, .mercati, .psicologia, .attualita]
        // Se c'è una città, la seconda scheda arriva da lì.
        let local = store.city.flatMap { city in store.localNews.first(where: city.isMentioned) }
        var result: [NewsItem] = []
        for t in order {
            if let next = candidates.first(where: { c in
                c.source?.topic == t && !result.contains { $0.id == c.id }
            }) { result.append(next) }
        }
        if let local { result.insert(local, at: min(1, result.count)) }
        return result
    }

    /// Alterna le fonti, partendo da quelle scritte per tutti, così nessuna occupa tutta la giornata.
    private static func mixed(_ items: [NewsItem]) -> [NewsItem] {
        var queues = Dictionary(grouping: items, by: \.sourceID).values
            .map { Array($0) }
            .sorted { a, b in
                let x = a[0].source?.forEveryone ?? false, y = b[0].source?.forEveryone ?? false
                if x != y { return x }
                return a[0].date == b[0].date ? a[0].sourceID < b[0].sourceID : a[0].date > b[0].date
            }
        var result: [NewsItem] = []
        while !queues.isEmpty {
            for i in queues.indices { result.append(queues[i].removeFirst()) }
            queues.removeAll { $0.isEmpty }
        }
        return result
    }

    var body: some View {
        let top = highlights
        let groups = days
        // Una sola scheda grande: la prima dell'elenco.
        let leadID = query.isEmpty ? (top.first ?? groups.first?.items.first)?.id : nil
        NavigationStack(path: $path) {
            ScrollView {
                filters
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                LazyVStack(alignment: .leading, spacing: 12) {
                    if store.translationFailed { translationHint }
                    if topic == .politica, query.isEmpty {
                        LawTrendsCard(news: store.news(for: .politica), theme: $theme)
                    }
                    if !top.isEmpty {
                        SectionTitle(text: "In evidenza")
                        ForEach(top) { card($0, isLead: $0.id == leadID) }
                    }
                    ForEach(groups, id: \.day) { group in
                        DayHeader(day: group.day)
                        ForEach(group.items) { card($0, isLead: $0.id == leadID) }
                    }
                    if !store.failedNames.isEmpty {
                        Text("Non aggiornate: \(store.failedNames.joined(separator: ", ")).")
                            .font(.footnote).foregroundStyle(Theme.muted)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
                // Cambiando tema o area l'elenco riparte da capo.
                .id("\(topic?.rawValue ?? "")-\(area?.rawValue ?? "")")
                .onChange(of: topic) { theme = nil }
            }
            .background(Theme.paper)
            .overlay {
                if items.isEmpty {
                    if store.isLoading {
                        ProgressView("Raccolgo le notizie…")
                    } else if !query.isEmpty {
                        ContentUnavailableView.search(text: query)
                    } else {
                        ContentUnavailableView("Nessuna notizia", systemImage: "newspaper",
                                               description: Text("Trascina in basso per aggiornare."))
                    }
                }
            }
            .navigationTitle("Notizie")
            .navigationDestination(for: NewsItem.self) { NewsDetailView(item: $0) }
            .searchable(text: $query, prompt: "Cerca nei titoli")
            .refreshable { await store.refreshNews() }
            .onChange(of: store.topics) {
                if let t = topic, !store.topics.contains(t) { topic = nil }
                Task { await store.refreshNews() }
            }
            #if DEBUG
            // Solo per le anteprime automatiche: apre la prima notizia di tecnologia.
            .onChange(of: store.lastUpdate) {
                if UserDefaults.standard.bool(forKey: "apriPrima"), path.isEmpty,
                   let first = store.news(for: .politica).first { path = [first] }
                if let name = UserDefaults.standard.string(forKey: "tema") { topic = Topic(rawValue: name) }
            }
            #endif
        }
    }

    private func card(_ item: NewsItem, isLead: Bool) -> some View {
        NavigationLink(value: item) { NewsCard(item: item, isLead: isLead) }
            .buttonStyle(.plain)
    }

    private var filters: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    Chip(title: "Tutte", on: topic == nil) { topic = nil }
                    ForEach(store.orderedTopics) { t in
                        Chip(title: t.title, on: topic == t) { topic = t }
                    }
                }
            }
            .scrollClipDisabled()
            if !Area.of(topic).isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Chip(title: "Tutto", on: area?.topic != topic) { area = nil }
                        ForEach(Area.of(topic)) { a in
                            Chip(title: a.title, on: area == a) { area = a }
                        }
                    }
                }
                .scrollClipDisabled()
            }
        }
    }

    private var translationHint: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Titoli non tradotti: l'iPhone deve scaricare inglese e italiano.")
                .font(.footnote).foregroundStyle(Theme.muted)
            Button("Riprova la traduzione") { store.translationRequest += 1 }
                .font(.footnote.weight(.semibold))
        }
    }
}

struct NewsCard: View {
    let item: NewsItem
    let isLead: Bool
    @Environment(AppStore.self) private var store

    var body: some View {
        let title = store.title(of: item)
        let source = item.source?.name ?? ""
        // Per le notizie locali il nome della città dice più dell'argomento.
        let label = item.source?.topic == .citta ? store.city?.name ?? item.label : item.label
        if isLead {
            LeadCard(label: label, title: title, source: source, date: item.date,
                     symbol: item.symbol, tint: item.tint)
        } else {
            StoryCard(label: label, title: title, source: source, date: item.date,
                      symbol: item.symbol, tint: item.tint)
        }
    }
}

struct NewsDetailView: View {
    let item: NewsItem
    @Environment(AppStore.self) private var store
    @State private var digest: Digest?
    @AppStorage("approfondito") private var inDepth = false

    private var hasLevels: Bool { item.source?.topic == .tecnologia || item.source?.topic == .futuro }
    private var cacheKey: String { item.id + (hasLevels && inDepth ? "#tecnico" : "") }

    var body: some View {
        List {
            Section {
                NewsCard(item: item, isLead: true)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            if hasLevels && Explainer.isAvailable {
                Picker("Livello della sintesi", selection: $inDepth) {
                    Text("Semplice").tag(false)
                    Text("Tecnico").tag(true)
                }
                .pickerStyle(.segmented)
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            DigestSection(digest: digest, loading: "Leggo l'articolo…")

            Section {
                Link(destination: item.link) {
                    Label("Leggi l'articolo completo", systemImage: "safari")
                }
            }

            if let source = item.source {
                Section("La fonte") {
                    LabeledContent("Tipo", value: source.kind.label)
                    LabeledContent("Data dell'articolo", value: item.date.formatted(.dateTime.day().month(.wide).year()))
                    LabeledContent("Lingua", value: source.language)
                    if store.italianTitles[item.id] != nil {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Titolo originale").font(.subheadline).foregroundStyle(.secondary)
                            Text(item.title)
                        }
                    }
                    Text(source.kind.note).font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.paper)
        .navigationBarTitleDisplayMode(.inline)
        .task(id: inDepth) {
            let key = cacheKey
            if let ready = store.digests[key] { digest = ready; return }
            digest = nil
            let new = await Digester.news(item, inDepth: hasLevels && inDepth)
            guard !Task.isCancelled else { return }
            digest = new
            if new.origin != .none { store.digests[key] = new }
        }
    }
}

/// Sintesi di una notizia o di un comunicato, sempre con l'indicazione di chi l'ha scritta.
struct DigestSection: View {
    let digest: Digest?
    let loading: String

    var body: some View {
        Section {
            if let digest {
                ForEach(digest.lines) { line in
                    VStack(alignment: .leading, spacing: 4) {
                        if !line.title.isEmpty {
                            Text(line.title).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                        }
                        Text(line.text).lineSpacing(3)
                    }
                    .padding(.vertical, 2)
                }
                if digest.lines.isEmpty { Text("Sintesi non disponibile per questo contenuto.") }
            } else {
                ProgressView(loading)
            }
        } header: {
            Text(digest?.origin == .extract ? "Estratto" : "Sintesi")
        } footer: {
            if let digest { Text(digest.note) }
        }
    }
}
