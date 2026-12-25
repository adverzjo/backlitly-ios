import SwiftUI

struct DecisionsView: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        NavigationStack {
            List {
                if !store.hasEmail { EmailSection() }
                ForEach(store.followedDecisions) { decision in
                    NavigationLink(value: decision) { DecisionRow(decision: decision) }
                }
            }
            .listStyle(.insetGrouped)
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

struct DecisionRow: View {
    let decision: Decision

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: decision.mainEvent.icon)
                .font(.title3).foregroundStyle(Color.accentColor).frame(width: 30)
            VStack(alignment: .leading, spacing: 4) {
                Text(decision.company?.name ?? "Azienda").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
                Text(decision.mainEvent.title).font(.system(.headline, design: .serif))
                Text(decision.date, format: .dateTime.day().month(.wide).year()).font(.footnote).foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct DecisionDetailView: View {
    let decision: Decision
    @Environment(AppStore.self) private var store

    private enum Phase { case idle, loading, done(DecisionNote), failed }
    @State private var phase: Phase = .idle

    private var companyName: String { decision.company?.name ?? "Azienda" }

    var body: some View {
        List {
            Section { DecisionRow(decision: decision) }

            Section("Cosa è successo") {
                ForEach(decision.events, id: \.self) { Label($0.title, systemImage: $0.icon) }
                if case .done(let note) = phase { Text(note.what) }
                if case .loading = phase { ProgressView("Leggo il comunicato…") }
            }

            Section("Chi coinvolge") {
                if case .done(let note) = phase { Text(note.who) } else { Text(companyName) }
            }

            Section {
                Text(decision.mainEvent.meaning)
            } header: {
                Text("Perché conta")
            } footer: {
                Text("Spiegazione generale per questo tipo di evento, non un giudizio su questo caso né un consiglio di investimento.")
            }

            Section {
                if let url = decision.documentURL {
                    Link(destination: url) { Label("Apri il documento ufficiale", systemImage: "doc.text.magnifyingglass") }
                }
            } footer: {
                switch phase {
                case .done: Text("La sintesi è scritta dall'AI sul tuo iPhone: può sbagliare, controlla il documento.")
                case .failed: Text("Sintesi non disponibile: apri il documento ufficiale, in inglese.")
                default: EmptyView()
                }
            }
        }
        .navigationTitle(companyName)
        .navigationBarTitleDisplayMode(.inline)
        .task { await explain() }
    }

    private func explain() async {
        guard case .idle = phase else { return }
        guard Explainer.isAvailable, store.hasEmail else { phase = .failed; return }
        phase = .loading
        do {
            let text = try await EdgarService(email: store.email).text(of: decision)
            phase = .done(try await Explainer.decision(text, company: companyName))
        } catch {
            phase = .failed
        }
    }
}
