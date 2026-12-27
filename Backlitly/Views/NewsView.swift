import SwiftUI

struct NewsView: View {
    @Environment(AppStore.self) private var store
    @State private var topic: Topic?
    @State private var area: Area?
    @State private var query = ""
    @State private var path: [NewsItem] = []

    private var items: [NewsItem] {
        var base = store.news(for: topic)
        if let area, area.topic == topic { base = base.filter { $0.belongs(to: area) } }
        guard !query.isEmpty else { return base }
        return base.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || store.title(of: $0).localizedCaseInsensitiveContains(query)
        }
    }

    private var days: [(day: Date, items: [NewsItem])] {
        Dictionary(grouping: items) { Calendar.current.startOfDay(for: $0.date) }
            .sorted { $0.key > $1.key }
            .map { (day: $0.key, items: Self.mixed($0.value)) }
    }

    /// Alterna le fonti, partendo da quelle scritte per tutti, così nessuna occupa tutta la giornata.
    private static func mixed(_ items: [NewsItem]) -> [NewsItem] {
        var queues = Dictionary(grouping: items, by: \.sourceID).values
            .map { Array($0) }
            .sorted { a, b in
                let x = a[0].source?.forEveryone ?? false, y = b[0].source?.forEveryone ?? false
                return x == y ? a[0].date > b[0].date : x
            }
        var result: [NewsItem] = []
        while !queues.isEmpty {
            for i in queues.indices { result.append(queues[i].removeFirst()) }
            queues.removeAll { $0.isEmpty }
        }
        return result
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    filters
                    if store.translationFailed { translationHint }
                    ForEach(days, id: \.day) { group in
                        DayHeader(day: group.day)
                        ForEach(group.items) { item in
                            NavigationLink(value: item) {
                                NewsCard(item: item, isLead: item.id == group.items.first?.id && query.isEmpty)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    if !store.failedNames.isEmpty {
                        Text("Non aggiornate: \(store.failedNames.joined(separator: ", ")).")
                            .font(.footnote).foregroundStyle(Theme.muted)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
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
                   let first = store.news(for: .futuro).first { path = [first] }
                if let name = UserDefaults.standard.string(forKey: "tema") { topic = Topic(rawValue: name) }
            }
            #endif
        }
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
        if isLead {
            LeadCard(label: item.label, title: title, source: source, date: item.date,
                     symbol: item.symbol, tint: item.tint)
        } else {
            StoryCard(label: item.label, title: title, source: source, date: item.date,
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
