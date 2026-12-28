import Foundation

/// Argomenti con cui confrontare le norme di Unione europea, Stati Uniti e Cina.
enum LawTheme: String, CaseIterable, Identifiable {
    case ai, dati, commercio, finanza, energia, salute, lavoro, sicurezza, giustizia

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ai: return "AI e digitale"
        case .dati: return "Privacy e dati"
        case .commercio: return "Commercio e dazi"
        case .finanza: return "Banche e concorrenza"
        case .energia: return "Energia e ambiente"
        case .salute: return "Salute e cibo"
        case .lavoro: return "Lavoro e sociale"
        case .sicurezza: return "Difesa e sicurezza"
        case .giustizia: return "Giustizia e diritti"
        }
    }

    private var pattern: String {
        switch self {
        case .ai: return "ai|artificial intelligence|intelligenza artificiale|digital\\w*|platforms?|piattaform\\w*|online|chips?|semiconductors?|cloud|algorithm\\w*|cyber\\w*"
        case .dati: return "privacy|data|dati|personal information"
        case .commercio: return "tariffs?|trade|imports?|exports?|dazi|commerci\\w*|customs|offshoring|supply chains?|price wars?"
        case .finanza: return "banks?|banc\\w*|financ\\w*|finanz\\w*|markets?|competition|antitrust|merger\\w*|tax\\w*|securities|investment\\w*|euro"
        case .energia: return "energ\\w*|climat\\w*|environment\\w*|ambient\\w*|emission\\w*|coal|oil|gas|nuclear\\w*|chemical\\w*|water|green|raw materials"
        case .salute: return "health\\w*|salute|drugs?|medic\\w*|food|nutrition|alimentar\\w*|agricultur\\w*|agricol\\w*|telemedicine|pharma\\w*"
        case .lavoro: return "work\\w*|labou?r|jobs?|employ\\w*|lavor\\w*|social\\w*|pension\\w*|housing|education|children\\S*|minori"
        case .sicurezza: return "defen[cs]e|difesa|military|security|sicurezza|sanction\\w*|sanzion\\w*|border\\w*|migra\\w*|extremism|terroris\\w*"
        case .giustizia: return "criminal\\w*|crimes?|courts?|litigation|corruption|justice|giustizia|rights?|diritti|law enforcement|procedur\\w*|rule of law"
        }
    }

    func matches(_ item: NewsItem) -> Bool {
        item.title.range(of: "\\b(\(pattern))\\b", options: [.regularExpression, .caseInsensitive]) != nil
    }
}
