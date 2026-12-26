import SwiftUI

struct NewsView: View {
    @Environment(AppStore.self) private var store
    @State private var topic: Topic?
    @State private var area: TechArea?
    @State private var query = ""

    private var items: [NewsItem] {
        var base = store.news(for: topic)
        if topic == .tecnologia, let area { base = base.filter { $0.belongs(to: area) } }
        guard !query.isEmpty else { return base }
        return base.filter {
            $0.title.localizedCaseInsensitiveContains(query)
                || store.title(of: $0).localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            chip("Tutte", on: topic == nil) { topic = nil }
                            ForEach(store.orderedTopics) { t in
                                chip(t.title, on: topic == t) { topic = t }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowSeparator(.hidden)
                    if topic == .tecnologia {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                chip("Tutta", on: area == nil) { area = nil }
                                ForEach(TechArea.allCases) { a in
                                    chip(a.title, on: area == a) { area = a }
                                }
                            }
                        }
                        .listRowSeparator(.hidden)
                    }
                    if store.translationFailed {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Titoli non tradotti: l'iPhone deve scaricare inglese e italiano.")
                                .font(.footnote).foregroundStyle(.secondary)
                            Button("Riprova la traduzione") { store.translationRequest += 1 }
                                .font(.footnote.weight(.semibold))
                        }
                    }
                }
                ForEach(items) { item in
                    NavigationLink(value: item) {
                        NewsRow(item: item, isLead: item.id == items.first?.id && query.isEmpty)
                    }
                }
                if !store.failedNames.isEmpty {
                    Text("Non aggiornate: \(store.failedNames.joined(separator: ", ")).")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .listStyle(.plain)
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
        }
    }

    private func chip(_ title: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(title, action: action)
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .foregroundStyle(on ? Color(.systemBackground) : Color.primary)
            .background(on ? Color.primary : Color(.secondarySystemBackground), in: Capsule())
            .buttonStyle(.plain)
            .accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct NewsRow: View {
    let item: NewsItem
    let isLead: Bool
    @Environment(AppStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let source = item.source {
                Label(source.name, systemImage: source.topic.icon)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(source.topic.color)
            }
            Text(store.title(of: item))
                .font(.system(isLead ? .title2 : .headline, design: .serif).weight(.semibold))
            Text("Pubblicato il \(item.date.formatted(.dateTime.day().month(.wide).year()))")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }
}

struct NewsDetailView: View {
    let item: NewsItem
    @Environment(AppStore.self) private var store
    @State private var digest: Digest?

    var body: some View {
        List {
            Section { NewsRow(item: item, isLead: true) }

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
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if let ready = store.digests[item.id] { digest = ready; return }
            let new = await Digester.news(item)
            guard !Task.isCancelled else { return }
            digest = new
            if new.origin != .none { store.digests[item.id] = new }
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
                        Text(line.text)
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
