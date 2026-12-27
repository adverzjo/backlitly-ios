import SwiftUI

struct DecisionsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        NavigationStack {
            Group {
                if store.hasEmail {
                    ScrollView {
                        LazyVStack(spacing: 12) {
                            ForEach(store.followedDecisions) { decision in
                                NavigationLink(value: decision) {
                                    DecisionCard(decision: decision,
                                                 isLead: decision.id == store.followedDecisions.first?.id)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                    }
                } else {
                    List { EmailSection() }.scrollContentBackground(.hidden)
                }
            }
            .background(Theme.paper)
            .overlay {
                if store.hasEmail && store.followedDecisions.isEmpty {
                    if store.isLoadingDecisions {
                        ProgressView("Cerco le decisioni…")
                    } else {
                        ContentUnavailableView("Nessuna decisione", systemImage: "building.2",
                                               description: Text("Scegli le aziende da seguire, poi trascina in basso per aggiornare."))
                    }
                }
            }
            .navigationTitle("Decisioni")
            .navigationDestination(for: Decision.self) { DecisionDetailView(decision: $0) }
            .refreshable { await store.refreshDecisions() }
        }
    }
}

/// La SEC chiede un contatto a chi legge i suoi dati in automatico.
struct EmailSection: View {
    @Environment(AppStore.self) private var store
    @State private var draft = ""

    var body: some View {
        Section {
            TextField("nome@esempio.it", text: $draft)
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
            Button("Salva e aggiorna") {
                store.email = draft.trimmingCharacters(in: .whitespaces)
                Task { await store.refreshDecisions() }
            }
        } header: {
            Text("Email di contatto")
        } footer: {
            Text("L'archivio pubblico della SEC chiede un'email a chi legge i dati con un'app. Resta sul telefono e viene inviata solo alla SEC.")
        }
        .onAppear { draft = store.email }
    }
}

struct DecisionCard: View {
    let decision: Decision
    let isLead: Bool

    var body: some View {
        let name = decision.company?.name ?? "Azienda"
        let event = decision.mainEvent
        if isLead {
            LeadCard(label: name, title: event.title, source: "SEC EDGAR", date: decision.date,
                     symbol: event.icon, tint: Theme.red)
        } else {
            StoryCard(label: name, title: event.title, source: "SEC EDGAR", date: decision.date,
                      symbol: event.icon, tint: Theme.red)
        }
    }
}

struct DecisionDetailView: View {
    let decision: Decision
    @Environment(AppStore.self) private var store

    @State private var digest: Digest?

    private var companyName: String { decision.company?.name ?? "Azienda" }

    var body: some View {
        List {
            Section {
                DecisionCard(decision: decision, isLead: true)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section("Cosa è successo") {
                ForEach(decision.events, id: \.self) { Label($0.title, systemImage: $0.icon) }
            }

            if store.hasEmail { DigestSection(digest: digest, loading: "Leggo il comunicato…") }

            Section {
                Text(decision.mainEvent.meaning)
            } header: {
                Text("Perché conta")
            } footer: {
                Text("Spiegazione generale per questo tipo di evento, non un giudizio su questo caso né un consiglio di investimento.")
            }

            Section("La fonte") {
                LabeledContent("Archivio", value: "SEC EDGAR")
                LabeledContent("Data del documento", value: decision.date.formatted(.dateTime.day().month(.wide).year()))
                if let url = decision.documentURL {
                    Link(destination: url) { Label("Apri il documento ufficiale", systemImage: "doc.text.magnifyingglass") }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.paper)
        .navigationTitle(companyName)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard store.hasEmail else { return }
            if let ready = store.digests[decision.id] { digest = ready; return }
            let new = await Digester.decision(decision, company: companyName, email: store.email)
            guard !Task.isCancelled else { return }
            digest = new
            if new.origin != .none { store.digests[decision.id] = new }
        }
    }
}
