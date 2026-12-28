import Foundation

/// Legge RSS 2.0 e Atom con il parser XML di sistema.
final class FeedParser: NSObject, XMLParserDelegate {
    private let sourceID: String
    private var items: [NewsItem] = []
    private var inside = false
    private var text = ""
    private var title = ""
    private var link = ""
    private var date = ""
    private var excerpt = ""

    init(sourceID: String) { self.sourceID = sourceID }

    func parse(_ data: Data, limit: Int) -> [NewsItem] {
        let parser = XMLParser(data: data)
        parser.delegate = self
        parser.parse()
        return Array(items.sorted { $0.date > $1.date }.prefix(limit))
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
                qualifiedName: String?, attributes: [String: String]) {
        text = ""
        if name == "item" || name == "entry" {
            inside = true
            title = ""; link = ""; date = ""; excerpt = ""
        } else if inside, name == "link", let href = attributes["href"] {
            let rel = attributes["rel"] ?? "alternate"
            if rel == "alternate" && link.isEmpty { link = href }
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) { text += string }

    func parser(_ parser: XMLParser, foundCDATA block: Data) {
        text += String(data: block, encoding: .utf8) ?? ""
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        guard inside else { return }
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch name {
        case "title": if title.isEmpty { title = value }
        case "link": if link.isEmpty { link = value }
        // La data di pubblicazione vale più di quella di aggiornamento.
        case "pubDate", "published", "dc:date": if !value.isEmpty { date = value }
        case "updated", "a10:updated": if date.isEmpty { date = value }
        case "description", "summary", "content", "content:encoded": if value.count > excerpt.count { excerpt = value }
        case "item", "entry":
            inside = false
            append()
        default: break
        }
        text = ""
    }

    private func append() {
        let source = Catalog.source(sourceID)
        let cleanTitle = NewsFilter.clean(TextTools.plain(title))
        guard !cleanTitle.isEmpty,
              let url = Self.absolute(link, source: source), url.scheme == "https" || url.scheme == "http",
              let when = TextTools.date(date),
              NewsFilter.keeps(title: cleanTitle, link: url, date: when, topic: source?.topic), Language.isReadable(cleanTitle),
              !(source?.language == "IT" && Language.isSurelyEnglish(cleanTitle)),
              source?.section.map({ url.path.contains($0) }) ?? true else { return }
        items.append(NewsItem(id: link, title: cleanTitle, link: url, date: when, sourceID: sourceID,
                              excerpt: String(TextTools.plain(String(excerpt.prefix(40_000))).prefix(6000))))
    }

    /// Alcuni feed scrivono i link senza il nome del sito.
    private static func absolute(_ link: String, source: Source?) -> URL? {
        if link.hasPrefix("http") { return URL(string: link) }
        guard let host = source.flatMap({ URL(string: $0.feed)?.host() }) else { return nil }
        return URL(string: "https://\(host)/" + link.drop { $0 == "/" })
    }
}
