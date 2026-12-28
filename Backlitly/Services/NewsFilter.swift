import Foundation

/// Tiene solo le notizie vere: niente eventi, bandi, agende o contenuti senza testo.
enum NewsFilter {
    /// Sezioni dei siti che non contengono notizie.
    private static let paths = "/(events?|calendar|webinars?|presentations|podcasts?|videos?|films?|portraits|turning-points|concorso-o-selezione|bando-di-gara|microdati|sistema-informativo[^/]*|careers?|jobs)/"

    /// Titoli di inviti, avvisi e rubriche.
    private static let titles = [
        "\\b(workshops?|webinars?|save the date|kick-?off|hackathon|symposium|livestream)\\b",
        "\\b(register|sign up|apply|join us) (now|today|by|for|at)\\b",
        "\\bcall for (papers|proposals|applications|nominations|speakers|participation|evidence)\\b",
        "\\b(concorso|bando|gara d'appalto|avviso pubblico|seminario|convegno|save-the-date|iscrizioni aperte)\\b",
        "^(ep today|video friday|spotlight:|presentation:|podcast:|agenda|daily news|weekly (meetings|agenda|schedule))",
        "\\b(executive director|business hours|end-of-year message|expressions of interest|submissions start)\\b",
        "\\b(our favorite|favorite books|books of 20\\d\\d|libri scelti|top (six|five|\\d+) insights)\\b",
        "\\b(management board|meeting highlights|podcast episodes|must-read books|recensione)\\b",
        "^((joint )?statements? |npc calendar|a decade of npc)|declaration$",
        "^(factsheet|read-out|hugging face memo)|newsletter|weekly roundup|aws heroes|most popular stories",
        "\\b(named (head|dean|director)|step(s|ping)? down as|members elected|statement by the (high representative|leaders))\\b",
        "\\b(we're hiring|cashback|saveback|euro al mese|bonus da \\d+ euro|codice sconto)\\b",
        "^(il punto$|the download|top of the charts|our (most popular|top))|top (five|ten) posts",
        "\\b(conference (&|and) expo|career week|awareness month)\\b"
    ].joined(separator: "|")

    /// Le consultazioni sono notizie solo quando si parla di leggi.
    private static let consultations = "\\b(seeking|seeks|request for|invites?) (public )?comments?\\b|enforcement actions?"

    /// Oltre due mesi non è più una notizia.
    private static let maxAge: TimeInterval = 60 * 24 * 3600

    static func keeps(title: String, link: URL, date: Date, topic: Topic?, now: Date = .now) -> Bool {
        // Una data futura è quella di un evento, non di un articolo.
        let age: TimeInterval = topic == .citta ? 10 * 24 * 3600 : topic == .politica ? maxAge * 1.5 : maxAge
        guard date <= now.addingTimeInterval(3 * 3600), date >= now.addingTimeInterval(-age) else { return false }
        // In città anche bandi, concorsi ed eventi sono utili.
        if topic == .citta { return true }
        let options: String.CompareOptions = [.regularExpression, .caseInsensitive]
        if (link.path + "/").range(of: paths, options: options) != nil { return false }
        let plain = title.replacingOccurrences(of: "’", with: "'")
        if topic != .politica, plain.range(of: consultations, options: options) != nil { return false }
        return plain.range(of: titles, options: options) == nil
    }

    /// Toglie le etichette ripetute davanti ai titoli.
    static func clean(_ title: String) -> String {
        // La Casa Bianca scrive alcuni titoli tutti in maiuscolo.
        let text = title.count > 15 && title == title.uppercased() ? title.capitalized : title
        return text.replacingOccurrences(of: "^(press release|comunicat[oi] stampa|n\\. ?\\d+) [-–] ", with: "",
                                   options: [.regularExpression, .caseInsensitive])
    }

    static func keeps(_ item: NewsItem) -> Bool {
        keeps(title: item.title, link: item.link, date: item.date, topic: item.source?.topic)
    }
}
