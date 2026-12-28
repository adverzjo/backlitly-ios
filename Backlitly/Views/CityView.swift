import SwiftUI

struct CityView: View {
    @Environment(AppStore.self) private var store
    @State private var choosing = false

    var body: some View {
        NavigationStack {
            Group {
                if store.city == nil && store.papers.isEmpty {
                    ContentUnavailableView {
                        Label("Le notizie della tua città", systemImage: "mappin.and.ellipse")
                    } description: {
                        Text("Scrivi il nome del tuo comune: l'app trova le testate locali della provincia. Non usa la tua posizione.")
                    } actions: {
                        Button("Scegli la città") { choosing = true }.buttonStyle(.borderedProminent)
                    }
                } else {
                    list
                }
            }
            .background(Theme.paper)
            .navigationTitle(store.city?.name ?? "La tua città")
            .navigationDestination(for: NewsItem.self) { NewsDetailView(item: $0) }
            .toolbar {
                if store.city != nil || !store.papers.isEmpty {
                    Button("Cambia città o fonti", systemImage: "slider.horizontal.3") { choosing = true }
                }
            }
            .sheet(isPresented: $choosing) { CityPicker() }
            .refreshable { await store.refreshNews() }
        }
    }

    private var list: some View {
        let news = store.localNews
        let near = store.city.map { city in news.filter(city.isMentioned) } ?? []
        let nearIDs = Set(near.map(\.id))
        let rest = news.filter { !nearIDs.contains($0.id) }
        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 12) {
                if let city = store.city {
                    if store.localSources.isEmpty {
                        note("Per la provincia di \(city.provinceName) non ho ancora una testata. Aggiungi tu il sito di un giornale locale con il pulsante in alto.")
                    } else if news.isEmpty {
                        note(store.isLoading ? "Raccolgo le notizie…" : "Nessuna notizia recente. Trascina in basso per aggiornare.")
                    }
                }
                section(store.city.map { "Si parla di \($0.name)" } ?? "", near, lead: true)
                section(store.city.map { near.isEmpty ? "Provincia di \($0.provinceName)" : "Dal resto della provincia" } ?? "Dalle tue fonti",
                        rest, lead: near.isEmpty)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).foregroundStyle(Theme.muted).padding(.top, 8)
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [NewsItem], lead: Bool) -> some View {
        if !items.isEmpty {
            SectionTitle(text: title)
            ForEach(items) { item in
                NavigationLink(value: item) { NewsCard(item: item, isLead: lead && item.id == items.first?.id) }
                    .buttonStyle(.plain)
            }
        }
    }
}

/// Scelta del comune e delle testate locali.
struct CityPicker: View {
    @Environment(AppStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var address = ""
    @State private var searching = false
    @State private var message = ""

    var body: some View {
        NavigationStack {
            List {
                if !query.isEmpty {
                    let found = Places.search(query)
                    ForEach(found) { city in
                        Button {
                            store.city = city
                            Task { await store.refreshNews() }
                            dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(city.name).foregroundStyle(Theme.ink)
                                Text("\(city.provinceName), \(city.region)").font(.footnote).foregroundStyle(Theme.muted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    if found.isEmpty && query.count > 1 { Text("Nessun comune italiano con questo nome.") }
                } else {
                    if let city = store.city {
                        Section("Città scelta") {
                            LabeledContent(city.name, value: city.provinceName)
                            Button("Togli la città", role: .destructive) { store.city = nil }
                        }
                    }
                    Section {
                        ForEach(store.papers) { Text($0.name) }
                            .onDelete { store.papers.remove(atOffsets: $0) }
                        TextField("www.giornalelocale.it", text: $address)
                            .keyboardType(.URL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        Button(searching ? "Cerco le notizie del sito…" : "Aggiungi testata") { add() }
                            .disabled(searching || address.isEmpty)
                    } header: {
                        Text("Le tue testate locali")
                    } footer: {
                        Text(message.isEmpty ? "Scrivi l'indirizzo di un giornale locale. Funziona se il sito pubblica un feed RSS. Elenco dei comuni: Istat, CC BY 3.0 IT." : message)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle("La tua città")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Cerca un comune")
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Fine") { dismiss() } } }
        }
    }

    private func add() {
        searching = true
        message = ""
        Task {
            if let paper = await CustomPaper.discover(address) {
                if !store.papers.contains(paper) { store.papers.append(paper) }
                message = "\(paper.name) aggiunto."
                address = ""
                await store.refreshNews()
            } else {
                message = "Non ho trovato un feed RSS con notizie recenti su questo sito."
            }
            searching = false
        }
    }
}
