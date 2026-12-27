import SwiftUI

struct CompaniesView: View {
    @Environment(AppStore.self) private var store
    @State private var query = ""

    private var companies: [Company] {
        guard !query.isEmpty else { return Catalog.companies }
        return Catalog.companies.filter {
            $0.name.localizedCaseInsensitiveContains(query) || $0.ticker.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                let mine = companies.filter { store.followed.contains($0.cik) }
                let others = companies.filter { !store.followed.contains($0.cik) }
                if !mine.isEmpty { Section("Seguite") { ForEach(mine) { row($0) } } }
                if !others.isEmpty { Section("Altre aziende") { ForEach(others) { row($0) } } }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.paper)
            .navigationTitle("Aziende")
            .searchable(text: $query, prompt: "Nome o sigla")
            .onDisappear { Task { await store.refreshDecisions() } }
        }
    }

    private func row(_ company: Company) -> some View {
        let on = store.followed.contains(company.cik)
        return Button {
            withAnimation {
                if on { store.followed.remove(company.cik) } else { store.followed.insert(company.cik) }
            }
        } label: {
            HStack {
                VStack(alignment: .leading) {
                    Text(company.name).foregroundStyle(Color.primary)
                    Text(company.ticker).font(.footnote).foregroundStyle(Color.secondary)
                }
                Spacer()
                Image(systemName: on ? "star.fill" : "star").foregroundStyle(on ? Color.orange : Color.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(on ? "Smetti di seguire \(company.name)" : "Segui \(company.name)")
    }
}
