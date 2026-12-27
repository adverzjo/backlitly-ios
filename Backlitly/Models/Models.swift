import Foundation
import SwiftUI

enum Topic: String, CaseIterable, Codable, Identifiable {
    case futuro, scienza, psicologia, mercati, tecnologia, attualita, politica

    var id: String { rawValue }

    var title: String {
        switch self {
        case .futuro: return "Futuro e innovazione"
        case .scienza: return "Scienza e medicina"
        case .psicologia: return "Mente e crescita"
        case .tecnologia: return "Tecnologia"
        case .mercati: return "Economia e mercati"
        case .attualita: return "Attualità"
        case .politica: return "Politica"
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
        case .politica: return "Atti e comunicati delle istituzioni UE"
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

    var id: String { rawValue }

    static func of(_ topic: Topic?) -> [Area] { allCases.filter { $0.topic == topic } }

    var topic: Topic {
        switch self {
        case .energia, .salute, .societa: return .futuro
        case .terapie, .invenzioni, .ricerca, .natura: return .scienza
        case .mente, .relazioni, .crescita: return .psicologia
        case .previsioni, .tassi, .lavoro: return .mercati
        case .ai, .robotica, .sviluppo, .sicurezza, .cloud: return .tecnologia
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
        }
    }

    var color: Color {
        switch self {
        case .ricerca, .natura: return Theme.dynamic(light: 0x14809A, dark: 0x2BA3C0)
        case .mente, .relazioni: return Theme.dynamic(light: 0xC2477F, dark: 0xDC6A9D)
        case .ai, .salute, .terapie: return Theme.dynamic(light: 0xD3201A, dark: 0xF0392F)
        case .robotica, .lavoro, .crescita: return Theme.dynamic(light: 0xDF8412, dark: 0xF09A2C)
        case .sviluppo, .tassi, .invenzioni: return Theme.dynamic(light: 0x3558B8, dark: 0x5B7FE0)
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

struct Company: Identifiable, Hashable {
    let cik: Int
    let name: String
    let ticker: String
    var id: Int { cik }
}

/// Un modulo 8-K: il documento con cui un'azienda USA comunica un evento rilevante.
struct Decision: Identifiable, Codable, Hashable {
    let accession: String
    let cik: Int
    let date: Date
    let items: [String]
    let primaryDocument: String

    var id: String { accession }
    var company: Company? { Catalog.company(cik) }

    var events: [EventType] { items.compactMap { EventType.all[$0] } }

    /// L'evento più significativo dà il titolo alla scheda.
    var mainEvent: EventType {
        events.min { $0.priority < $1.priority } ?? EventType.other
    }

    var folder: String {
        "https://www.sec.gov/Archives/edgar/data/\(cik)/\(accession.replacingOccurrences(of: "-", with: ""))"
    }

    var documentURL: URL? {
        primaryDocument.isEmpty
            ? URL(string: "\(folder)/\(accession)-index.htm")
            : URL(string: "\(folder)/\(primaryDocument)")
    }
}

struct EventType: Hashable {
    let title: String
    let icon: String
    let meaning: String
    let priority: Int

    static let other = EventType(
        title: "Altra comunicazione", icon: "doc.text",
        meaning: "L'azienda ha comunicato un fatto che considera rilevante: apri il documento per i dettagli.",
        priority: 90)

    static let all: [String: EventType] = [
        "1.01": EventType(title: "Nuovo accordo rilevante", icon: "signature",
                          meaning: "Può cambiare ricavi, costi o alleanze: conta con chi è l'accordo e quanto dura.", priority: 20),
        "1.02": EventType(title: "Fine di un accordo", icon: "xmark.seal",
                          meaning: "Può togliere un cliente, un fornitore o una linea di credito importante.", priority: 21),
        "1.03": EventType(title: "Insolvenza", icon: "exclamationmark.octagon",
                          meaning: "Coinvolge creditori, dipendenti e azionisti: è uno degli eventi più gravi.", priority: 1),
        "1.05": EventType(title: "Incidente informatico", icon: "lock.trianglebadge.exclamationmark",
                          meaning: "L'azienda lo considera abbastanza serio da avvisare il mercato.", priority: 5),
        "2.01": EventType(title: "Acquisizione o cessione completata", icon: "arrow.triangle.merge",
                          meaning: "Cambia il perimetro dell'azienda: cosa possiede e in quali mercati lavora.", priority: 4),
        "2.02": EventType(title: "Risultati economici", icon: "chart.bar.doc.horizontal",
                          meaning: "Mostra l'andamento del periodo. Spesso contano anche le previsioni.", priority: 10),
        "2.03": EventType(title: "Nuovo debito", icon: "banknote",
                          meaning: "L'azienda si impegna a restituire denaro: conta a cosa serve.", priority: 22),
        "2.04": EventType(title: "Debito da rimborsare prima", icon: "calendar.badge.exclamationmark",
                          meaning: "Può mettere sotto pressione la liquidità dell'azienda.", priority: 6),
        "2.05": EventType(title: "Riorganizzazione e tagli", icon: "scissors",
                          meaning: "Di solito comporta costi subito, in cambio di spese minori in futuro.", priority: 7),
        "2.06": EventType(title: "Svalutazione", icon: "arrow.down.right.circle",
                          meaning: "Qualcosa che l'azienda possiede vale meno di quanto era scritto a bilancio.", priority: 8),
        "3.01": EventType(title: "Quotazione a rischio o trasferita", icon: "building.columns",
                          meaning: "Riguarda la permanenza del titolo in borsa.", priority: 9),
        "3.02": EventType(title: "Emissione di azioni", icon: "plus.square.on.square",
                          meaning: "Nuove azioni possono ridurre la quota di chi ne ha già.", priority: 23),
        "3.03": EventType(title: "Diritti degli azionisti modificati", icon: "person.2.badge.gearshape",
                          meaning: "Cambia ciò che spetta a chi possiede azioni.", priority: 24),
        "4.01": EventType(title: "Cambio del revisore", icon: "checkmark.seal",
                          meaning: "Cambia chi controlla i conti: conta il motivo.", priority: 25),
        "4.02": EventType(title: "Bilanci non più affidabili", icon: "exclamationmark.triangle",
                          meaning: "I conti già pubblicati andranno corretti: è un segnale serio.", priority: 2),
        "5.01": EventType(title: "Cambio di controllo", icon: "arrow.left.arrow.right",
                          meaning: "Cambia chi comanda nell'azienda.", priority: 3),
        "5.02": EventType(title: "Cambio ai vertici", icon: "person.crop.circle.badge.questionmark",
                          meaning: "Riguarda dirigenti, consiglieri o i loro compensi. Pesa di più se tocca il CEO o il direttore finanziario.", priority: 11),
        "5.03": EventType(title: "Modifica dello statuto", icon: "doc.badge.gearshape",
                          meaning: "Cambiano le regole interne della società.", priority: 40),
        "5.07": EventType(title: "Voto degli azionisti", icon: "checklist",
                          meaning: "Mostra se gli azionisti sostengono la gestione.", priority: 30),
        "7.01": EventType(title: "Informazioni agli investitori", icon: "megaphone",
                          meaning: "Presentazioni o annunci resi pubblici a tutti nello stesso momento.", priority: 50),
        "8.01": EventType(title: "Altro evento importante", icon: "star.circle",
                          meaning: "Categoria aperta: qui finiscono spesso dividendi, riacquisti di azioni e cause legali.", priority: 45)
    ]
}
