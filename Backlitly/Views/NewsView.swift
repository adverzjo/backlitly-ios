import SwiftUI

struct NewsView: View {
    @Environment(AppStore.self) private var store
    @State private var topic: Topic?
    @State private var query = ""

    private var items: [NewsItem] {
        let base = store.news(for: topic)
        guard !query.isEmpty else { return base }
        return base.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            chip("Tutte", value: nil)
                            ForEach(store.orderedTopics) { chip($0.title, value: $0) }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowSeparator(.hidden)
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

    private func chip(_ title: String, value: Topic?) -> some View {
        let on = topic == value
        return Button(title) { topic = value }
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

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let source = item.source {
                Label(source.name, systemImage: source.topic.icon)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(source.topic.color)
            }
            Text(item.title)
                .font(.system(isLead ? .title2 : .headline, design: .serif).weight(.semibold))
            Text(item.date, format: .relative(presentation: .named))
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding(.vertical, 6)
    }
}

struct NewsDetailView: View {
    let item: NewsItem

    private enum Phase { case idle, loading, done([NoteLine]), failed }
    @State private var phase: Phase = .idle

    var body: some View {
        List {
            Section {
                NewsRow(item: item, isLead: true)
                Link(destination: item.link) {
                    Label("Leggi sul sito della fonte", systemImage: "safari")
                }
            }
            if let source = item.source {
                Section("Chi lo dice") {
                    LabeledContent("Tipo", value: source.kind.label)
                    LabeledContent("Lingua", value: source.language)
                    Text(source.kind.note).font(.subheadline).foregroundStyle(.secondary)
                }
            }
            if item.excerpt.count > 40 {
                Section {
                    switch phase {
                    case .idle, .loading: ProgressView()
                    case .done(let lines): ForEach(lines) { NoteLineView(line: $0) }
                    case .failed: Text("Spiegazione non riuscita. Apri la fonte originale.")
                    }
                } header: {
                    Text(item.source?.topic == .tecnologia ? "La tecnologia in breve" : "In breve")
                } footer: {
                    Text(Explainer.isAvailable
                         ? "Scritto dall'AI sul tuo iPhone: può sbagliare, controlla la fonte."
                         : "Serve un iPhone con Apple Intelligence attiva.")
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await explain() }
    }

    private func explain() async {
        guard case .idle = phase, item.excerpt.count > 40 else { return }
        guard Explainer.isAvailable else { phase = .failed; return }
        phase = .loading
        do {
            if item.source?.topic == .tecnologia {
                let n = try await Explainer.tech(item)
                phase = .done([NoteLine(title: "Cos'è", text: n.what), NoteLine(title: "A cosa serve", text: n.use),
                               NoteLine(title: "Chi la usa", text: n.who)])
            } else {
                phase = .done([NoteLine(title: "", text: try await Explainer.brief(item).summary)])
            }
        } catch {
            phase = .failed
        }
    }
}

struct NoteLine: Identifiable {
    let id = UUID()
    let title: String
    let text: String
}

struct NoteLineView: View {
    let line: NoteLine

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if !line.title.isEmpty { Text(line.title).font(.subheadline.weight(.semibold)).foregroundStyle(.secondary) }
            Text(line.text)
        }
        .padding(.vertical, 2)
    }
}
