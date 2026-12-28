import Foundation

struct City: Codable, Hashable, Identifiable {
    let name: String
    let province: String
    let provinceName: String
    let region: String

    var id: String { name + province }
    var isCapital: Bool { provinceName.hasPrefix(name) }

    /// Riconosce la città nel testo come parola intera.
    func isMentioned(in item: NewsItem) -> Bool {
        let pattern = "\\b\(NSRegularExpression.escapedPattern(for: name))\\b"
        return "\(item.title) \(item.excerpt.prefix(600))".range(of: pattern, options: .regularExpression) != nil
    }
}

/// Comuni italiani e testate locali, contenuti nell'app: nessun servizio esterno e nessuna posizione.
/// Elenco dei comuni: dati Istat, licenza CC BY 3.0 IT, da github.com/matteocontrini/comuni-json.
enum Places {
    private static func lines(_ file: String) -> [Substring] {
        guard let url = Bundle.main.url(forResource: file, withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }
        return text.split(separator: "\n")
    }

    static let cities: [City] = {
        var provinces: [String: (String, String)] = [:]
        var result: [City] = []
        for line in lines("comuni") {
            let f = line.split(separator: "|").map(String.init)
            if line.hasPrefix("#"), f.count == 3 {
                provinces[String(f[0].dropFirst())] = (f[1], f[2])
            } else if f.count == 2, let p = provinces[f[1]] {
                result.append(City(name: f[0], province: f[1], provinceName: p.0, region: p.1))
            }
        }
        return result
    }()

    private static let papers: [(provinces: [String], source: Source)] = lines("testate").compactMap { line in
        let f = line.split(separator: "|").map(String.init)
        guard f.count == 3 else { return nil }
        return (f[0].split(separator: ",").map(String.init),
                Source(id: "locale-\(f[1])", name: f[1], feed: f[2], topic: .citta,
                       kind: .giornalismo, language: "IT", forEveryone: true))
    }

    static let allSources: [Source] = papers.map(\.source)

    static func sources(for city: City) -> [Source] {
        papers.filter { $0.provinces.contains(city.province) }.map(\.source)
    }

    /// Prima i nomi che iniziano con il testo, poi quelli che lo contengono.
    static func search(_ text: String) -> [City] {
        let key = fold(text)
        guard key.count >= 2 else { return [] }
        let found = cities.filter { fold($0.name).contains(key) }
        return Array(found.sorted {
            let a = fold($0.name), b = fold($1.name)
            let x = a.hasPrefix(key), y = b.hasPrefix(key)
            if x != y { return x }
            return a.count == b.count ? a < b : a.count < b.count
        }.prefix(25))
    }

    private static func fold(_ s: String) -> String {
        s.trimmingCharacters(in: .whitespaces)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "it"))
    }
}

/// Una testata aggiunta dall'utente.
struct CustomPaper: Codable, Hashable, Identifiable {
    let name: String
    let feed: String
    var id: String { feed }

    var source: Source {
        Source(id: "mia-\(feed)", name: name, feed: feed, topic: .citta, kind: .giornalismo, language: "IT", forEveryone: true)
    }

    /// Dall'indirizzo di un sito trova il suo feed: quello dichiarato nella pagina o gli indirizzi più comuni.
    static func discover(_ address: String) async -> CustomPaper? {
        var text = address.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        text = text.replacingOccurrences(of: "http://", with: "https://")
        if !text.hasPrefix("https://") { text = "https://" + text }
        guard let site = URL(string: text), let host = site.host(), host.contains(".") else { return nil }
        let name = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        var candidates = [site]
        if let html = try? await page(site) {
            let tag = "(?is)<link[^>]+application/(rss|atom)\\+xml[^>]*>"
            if let range = html.range(of: tag, options: .regularExpression) {
                let link = String(html[range])
                if let h = link.range(of: "(?i)href=[\"'][^\"']+", options: .regularExpression) {
                    let href = String(link[h].dropFirst(6)).replacingOccurrences(of: "&amp;", with: "&")
                    if let url = URL(string: href, relativeTo: site)?.absoluteURL { candidates.append(url) }
                }
            }
        }
        candidates += ["feed/", "rss", "rss.xml"].compactMap { URL(string: "https://\(host)/\($0)") }
        for url in candidates where url.scheme == "https" {
            let paper = CustomPaper(name: name, feed: url.absoluteString)
            if let items = try? await NewsService.fetch(paper.source), !items.isEmpty { return paper }
        }
        return nil
    }

    private static func page(_ url: URL) async throws -> String {
        let (data, _) = try await URLSession.shared.data(for: URLRequest(url: url, timeoutInterval: 15))
        return String(decoding: data.prefix(400_000), as: UTF8.self)
    }
}
