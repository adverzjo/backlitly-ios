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

    @State private var digest: Digest?

    private var companyName: String { decision.company?.name ?? "Azienda" }

    var body: some View {
        List {
            Section { DecisionRow(decision: decision) }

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
