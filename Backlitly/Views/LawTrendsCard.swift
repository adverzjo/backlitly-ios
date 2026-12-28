import SwiftUI

/// Confronto degli argomenti normativi tra Unione europea, Stati Uniti e Cina.
struct LawTrendsCard: View {
    let news: [NewsItem]
    @Binding var theme: LawTheme?
    @Environment(AppStore.self) private var store
    @State private var isThinking = false

    private struct Row: Identifiable {
        let theme: LawTheme
        let shares: [(area: Area, percent: Int)]
        var id: String { theme.id }
        var total: Int { shares.reduce(0) { $0 + $1.percent } }
    }

    /// Le testate di analisi parlano anche d'altro: nel confronto contano solo le fonti di norme.
    private var groups: [(Area, [NewsItem])] {
        let acts = news.filter { !["geopolitechs", "diplomat"].contains($0.sourceID) }
        return Area.of(.politica).map { area in (area, acts.filter { $0.mainArea == area }) }
    }

    private var rows: [Row] {
        let groups = groups
        let all = LawTheme.allCases.map { theme in
            Row(theme: theme, shares: groups.map { area, items in
                (area, items.isEmpty ? 0 : Int((Double(items.filter(theme.matches).count) / Double(items.count) * 100).rounded()))
            })
        }
        return Array(all.filter { $0.total > 0 }.sorted { $0.total > $1.total }.prefix(5))
    }

    var body: some View {
        let shown = rows
        if !shown.isEmpty {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Di cosa si occupano").font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
                    Text("Quota dei titoli raccolti negli ultimi tre mesi: \(groups.map { "\($0.0.title) \($0.1.count)" }.joined(separator: ", ")). Tocca un argomento per filtrarlo.")
                        .font(.footnote).foregroundStyle(Theme.muted)
                }
                ForEach(shown) { row in
                    Button { theme = theme == row.theme ? nil : row.theme } label: { rowView(row) }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(theme == row.theme ? .isSelected : [])
                }
                if let digest = store.lawTrends {
                    Divider()
                    ForEach(digest.lines) { line in
                        VStack(alignment: .leading, spacing: 3) {
                            Text(line.title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.muted)
                            Text(line.text).foregroundStyle(Theme.ink)
                        }
                    }
                    Text(digest.note).font(.footnote).foregroundStyle(Theme.muted)
                } else if Explainer.isAvailable {
                    Button {
                        isThinking = true
                        Task {
                            store.lawTrends = await Digester.trends(news)
                            isThinking = false
                        }
                    } label: {
                        Label(isThinking ? "Leggo i titoli…" : "Riassumi le tendenze", systemImage: "sparkles")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.red)
                    .disabled(isThinking)
                }
            }
            .padding(18)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
    }

    private func rowView(_ row: Row) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(row.theme.title).font(.headline).foregroundStyle(Theme.ink)
                Spacer()
                if theme == row.theme {
                    Image(systemName: "line.3.horizontal.decrease.circle.fill").foregroundStyle(Theme.red)
                }
            }
            ForEach(row.shares, id: \.area) { share in
                HStack(spacing: 8) {
                    Text(share.area == .ue ? "UE" : share.area == .usa ? "USA" : "Cina")
                        .font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                        .frame(width: 36, alignment: .leading)
                    GeometryReader { box in
                        Capsule().fill(share.area.color)
                            .frame(width: max(3, box.size.width * CGFloat(share.percent) / 100))
                    }
                    .frame(height: 8)
                    Text("\(share.percent)%").font(.footnote.monospacedDigit()).foregroundStyle(Theme.ink)
                        .frame(width: 42, alignment: .trailing)
                }
            }
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
