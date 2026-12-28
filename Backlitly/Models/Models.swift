import Foundation
import SwiftUI

enum Topic: String, CaseIterable, Codable, Identifiable {
    case futuro, scienza, psicologia, mercati, tecnologia, attualita, politica
    case citta

    /// I temi tra cui scegliere: la città ha una sua sezione.
    static let choices: [Topic] = allCases.filter { $0 != .citta }

    var id: String { rawValue }

    var title: String {
        switch self {
        case .futuro: return "Futuro e innovazione"
        case .scienza: return "Scienza e medicina"
        case .psicologia: return "Mente e crescita"
        case .tecnologia: return "Tecnologia"
        case .mercati: return "Economia e mercati"
        case .attualita: return "Attualità"
        case .politica: return "Leggi e direttive"
        case .citta: return "La tua città"
        }
    }

    var subtitle: String {
        switch self {
        case .futuro: return "Tecnologie emergenti, benefici e impatti"
        case .scienza: return "Ricerche, scoperte e invenzioni, anche mediche"
        case .psicologia: return "Psicologia e crescita personale basate su studi"
        case .tecnologia: return "Per chi ci lavora: AI, robotica, sviluppo, sicurezza, cloud"
        case .mercati: return "Previsioni, tassi, lavoro e famiglie"
        case .attualita: return "Dati sull'Italia e storie dal mondo"
        case .politica: return "Unione europea, Stati Uniti e Cina a confronto"
        case .citta: return "Notizie dalle testate locali"
        }
    }

    var icon: String {
        switch self {
        case .futuro: return "lightbulb.fill"
        case .scienza: return "testtube.2"
        case .psicologia: return "figure.mind.and.body"
        case .tecnologia: return "cpu"
        case .mercati: return "chart.line.uptrend.xyaxis"
        case .attualita: return "globe.europe.africa"
        case .politica: return "building.columns.fill"
        case .citta: return "mappin.and.ellipse"
        }
    }

    var color: Color {
        switch self {
        case .futuro: return Theme.dynamic(light: 0x7D4AA8, dark: 0x9E6BCB)
        case .scienza: return Theme.dynamic(light: 0x14809A, dark: 0x2BA3C0)
        case .psicologia: return Theme.dynamic(light: 0xC2477F, dark: 0xDC6A9D)
        case .tecnologia: return Theme.dynamic(light: 0xD3201A, dark: 0xF0392F)
        case .mercati: return Theme.dynamic(light: 0x1E7F6D, dark: 0x2FA08B)
        case .attualita: return Theme.dynamic(light: 0xDF8412, dark: 0xF09A2C)
        case .politica: return Theme.dynamic(light: 0x3558B8, dark: 0x5B7FE0)
        case .citta: return Theme.dynamic(light: 0xD3201A, dark: 0xF0392F)
        }
    }
}

/// Il tipo di fonte dice al lettore chi sta parlando.
enum SourceKind: String, Codable {
    case ricerca, istituzione, azienda, giornalismo

    var label: String {
        switch self {
        case .ricerca: return "Ricerca"
        case .istituzione: return "Fonte ufficiale"
        case .azienda: return "Annuncio aziendale"
        case .giornalismo: return "Giornalismo"
        }
    }

    var note: String {
        switch self {
        case .ricerca:
            return "Risultato di ricerca: di solito è ancora lontano da un prodotto in vendita."
        case .istituzione:
            return "Pubblicato direttamente dall'istituzione che ha preso la decisione o raccolto i dati."
        case .azienda:
            return "È l'azienda che parla di sé: utile per sapere cosa annuncia, non per un giudizio indipendente."
        case .giornalismo:
            return "Articolo di una redazione, non un documento ufficiale."
        }
    }
}

/// Le aree dentro un tema, riconosciute dalle parole del titolo.
enum Area: String, CaseIterable, Identifiable {
    case energia, salute, societa
    case terapie, invenzioni, ricerca, natura
    case mente, relazioni, crescita
    case previsioni, tassi, lavoro
    case ai, robotica, sviluppo, sicurezza, cloud
    case ue, usa, cina

    var id: String { rawValue }

    static func of(_ topic: Topic?) -> [Area] { allCases.filter { $0.topic == topic } }

    var topic: Topic {
        switch self {
        case .energia, .salute, .societa: return .futuro
        case .terapie, .invenzioni, .ricerca, .natura: return .scienza
        case .mente, .relazioni, .crescita: return .psicologia
        case .previsioni, .tassi, .lavoro: return .mercati
        case .ai, .robotica, .sviluppo, .sicurezza, .cloud: return .tecnologia
        case .ue, .usa, .cina: return .politica
        }
    }

    var title: String {
        switch self {
        case .energia: return "Energia e clima"
        case .salute: return "Salute"
        case .societa: return "Vita e società"
        case .terapie: return "Cure e farmaci"
        case .invenzioni: return "Invenzioni"
        case .ricerca: return "Ricerca medica"
        case .natura: return "Spazio e natura"
        case .mente: return "Mente ed emozioni"
        case .relazioni: return "Relazioni"
        case .crescita: return "Crescita personale"
        case .previsioni: return "Previsioni"
        case .tassi: return "Tassi e prezzi"
        case .lavoro: return "Lavoro e famiglie"
        case .ai: return "AI"
        case .robotica: return "Robotica"
        case .sviluppo: return "Sviluppo"
        case .sicurezza: return "Sicurezza"
        case .cloud: return "Cloud e chip"
        case .ue: return "Unione europea"
        case .usa: return "Stati Uniti"
        case .cina: return "Cina"
        }
    }

    var icon: String {
        switch self {
        case .energia: return "leaf.fill"
        case .salute: return "heart.fill"
        case .societa: return "person.3.fill"
        case .terapie: return "pills.fill"
        case .invenzioni: return "stethoscope"
        case .ricerca: return "waveform.path.ecg"
        case .natura: return "sparkles"
        case .mente: return "figure.mind.and.body"
        case .relazioni: return "person.2.fill"
        case .crescita: return "arrow.up.forward"
        case .previsioni: return "chart.line.uptrend.xyaxis"
        case .tassi: return "percent"
        case .lavoro: return "briefcase.fill"
        case .ai: return "brain.head.profile"
        case .robotica: return "gearshape.2.fill"
        case .sviluppo: return "chevron.left.forwardslash.chevron.right"
        case .sicurezza: return "lock.shield.fill"
        case .cloud: return "cpu.fill"
        case .ue: return "building.columns.fill"
        case .usa: return "star.fill"
        case .cina: return "globe.asia.australia.fill"
        }
    }

    var color: Color {
        switch self {
        case .ricerca, .natura: return Theme.dynamic(light: 0x14809A, dark: 0x2BA3C0)
        case .mente, .relazioni: return Theme.dynamic(light: 0xC2477F, dark: 0xDC6A9D)
        case .ai, .salute, .terapie, .usa: return Theme.dynamic(light: 0xD3201A, dark: 0xF0392F)
        case .robotica, .lavoro, .crescita, .cina: return Theme.dynamic(light: 0xDF8412, dark: 0xF09A2C)
        case .sviluppo, .tassi, .invenzioni, .ue: return Theme.dynamic(light: 0x3558B8, dark: 0x5B7FE0)
        case .sicurezza, .energia, .previsioni: return Theme.dynamic(light: 0x1E7F6D, dark: 0x2FA08B)
        case .cloud, .societa: return Theme.dynamic(light: 0x7D4AA8, dark: 0x9E6BCB)
        }
    }

    /// Parole cercate nel titolo originale: una notizia può stare in più aree.
    private var pattern: String {
        switch self {
        case .energia: return "\\b(energ\\w*|climat\\w*|batter\\w*|solar\\w*|nuclear\\w*|emission\\w*|carbon\\w*|fuels?|eolic\\w*|rinnovabil\\w*|ambient\\w*|environment\\w*)\\b"
        case .salute: return "\\b(health\\w*|medic\\w*|disease\\w*|drugs?|cancer|genes?|genom\\w*|brain|salute|sanit\\w*|malatti\\w*|cur[ae]|farmac\\w*|vaccin\\w*|tumor\\w*|riabilitazione)\\b"
        case .societa: return "\\b(work\\w*|jobs?|school\\w*|education|societ\\w*|children|privacy|lavor\\w*|scuol\\w*|giovani|diritt\\w*|people|generazion\\w*|relazion\\w*|minori|cittadin\\w*)\\b"
        case .terapie: return "\\b(drugs?|medicines?|therap\\w*|terapi\\w*|treatments?|vaccin\\w*|farmac\\w*|cur[ae]|antibod\\w*|statins?|authoris\\w*|crispr|pillol\\w*)\\b"
        case .invenzioni: return "\\b(devices?|implants?|sensors?|prosthe\\w*|protes\\w*|dispositiv\\w*|monitors?|wearables?|robot\\w*|invent\\w*|invenzion\\w*|deep learning|ai|ia|imaging|surg\\w*|chirurg\\w*)\\b"
        case .ricerca: return "\\b(cancer\\w*|tumor\\w*|diseases?|malatti\\w*|alzheimer\\S*|dementia|demenza|cells?|cellul\\w*|genes?|geni|genetic\\w*|genom\\w*|dna|virus\\w*|immun\\w*|diabet\\w*|cardio\\w*|heart|cuore|brain|cervello|trials?|patients?|pazient\\w*|infect\\w*|infezion\\w*|clinic\\w*|blood|sangue|health|salute|epidemi\\w*|medic\\w*)\\b"
        case .natura: return "\\b(planets?|pianet\\w*|stars?|stell\\w*|asteroid\\w*|space|spazio|spazial\\w*|galax\\w*|universe|universo|species|specie|animal\\w*|insect\\w*|insett\\w*|oceans?|climat\\w*|nature|natura|quantum|physic\\w*|fisic\\w*|math\\w*|matematic\\w*|fossil\\w*)\\b"
        case .mente: return "\\b(anxi\\w*|ansia|stress\\w*|depress\\w*|emotion\\w*|emozion\\w*|mental\\w*|brain|cervello|memory|memoria|sleep|sonno|trauma\\w*|mind\\w*|mente|adhd|paur\\w*|fears?|affective|disorder|disturb\\w*)\\b"
        case .relazioni: return "\\b(relationships?|relazion\\w*|famil\\w*|famigli\\w*|coppi\\w*|partners?|friend\\w*|amic\\w*|parent\\w*|genitor\\w*|child\\w*|bambin\\w*|loved?|amore|lonel\\w*|solitudine|conflict)\\b"
        case .crescita: return "\\b(happi\\w*|felic\\w*|resilien\\w*|habits?|abitudin\\w*|motivat\\w*|motivazion\\w*|goals?|obiettiv\\w*|gratitude|gratitudine|meaning\\w*|self\\S*|autostima|purpose|learn\\w*|pause|play|creativ\\w*|consapevol\\w*|benessere|well-?being)\\b"
        // Per le norme conta la fonte, non le parole.
        case .ue, .usa, .cina: return "(?!)"
        case .previsioni: return "\\b(forecast\\w*|outlook|projection\\w*|prospects?|expect\\w*|predict\\w*|scenarios?|prevision\\w*|prospettiv\\w*|proiezion\\w*|scenari\\w*|andament\\w*|tendenz\\w*|futur\\w*|preparing for|20(2[7-9]|3\\d|40|50))\\b"
        case .tassi: return "\\b(monetary|interest rates?|inflation\\w*|prices?|tass[oi]|inflazion\\w*|prezzi|euro)\\b"
        case .lavoro: return "\\b(wages?|labou?r|employment|households?|consumers?|salar\\w*|occupa\\w*|lavor\\w*|famigli\\w*|pension\\w*|povert\\w*|contratt\\w*)\\b"
        case .ai: return "\\b(ai|a\\.i\\.|llms?|gpt|machine learning|artificial intelligence|neural|agents?|agentic|copilot|deep learning)\\b"
        case .robotica: return "\\b(robot\\w*|humanoids?|drones?|autonomous vehicles?)\\b"
        case .sviluppo: return "\\b(developers?|programming|software|code|coding|open source|api|sdk|python|java|javascript|typescript|rust|swift|xcode|kotlin|devops|git)\\b"
        case .sicurezza: return "\\b(security|vulnerabilit\\w*|cve\\S*|malware|ransomware|phishing|encryption|cryptograph\\w*|cyber\\w*|exploit\\w*|post-quantum)\\b"
        case .cloud: return "\\b(cloud|aws|azure|kubernetes|serverless|gpus?|chips?|semiconductors?|data ?cent(er|re)s?|database|quantum)\\b"
        }
    }

    func matches(_ title: String) -> Bool {
        title.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }
}

struct Source: Identifiable, Hashable {
    let id: String
    let name: String
    let feed: String
    let topic: Topic
    let kind: SourceKind
    let language: String
    var area: Area? = nil
    /// Scritta per tutti: ha la precedenza nell'elenco.
    var forEveryone = false
    /// Se indicato, tiene solo gli articoli di questa sezione del sito.
    var section: String? = nil
}

struct NewsItem: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let link: URL
    let date: Date
    let sourceID: String
    /// Testo del feed: serve a preparare la sintesi sul telefono.
    let excerpt: String

    var source: Source? { Catalog.source(sourceID) }

    /// L'area principale: per le fonti che parlano di tutto decide il titolo.
    var mainArea: Area? {
        guard let source else { return nil }
        let mixed = source.area == nil || ["infoq", "github", "cloudflare", "nvidia"].contains(source.id)
        guard mixed else { return source.area }
        let order: [Area] = source.topic == .tecnologia
            ? [.sicurezza, .robotica, .ai, .cloud, .sviluppo] : Area.of(source.topic)
        return order.first { $0.matches(title) } ?? source.area
    }

    var label: String { mainArea?.title ?? source?.topic.title ?? "Notizia" }
    var symbol: String { mainArea?.icon ?? source?.topic.icon ?? "newspaper" }
    var tint: Color { mainArea?.color ?? source?.topic.color ?? Theme.red }

    func belongs(to area: Area) -> Bool {
        source?.area == area || area.matches(title)
    }
}
