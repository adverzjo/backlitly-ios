import Foundation
import NaturalLanguage
import Translation

struct NoteLine: Identifiable, Hashable {
    let title: String
    let text: String
    var id: String { title + text }
}

struct Digest {
    enum Origin { case ai, extract, none }
    let lines: [NoteLine]
    let origin: Origin
    let note: String
}

/// Prepara la sintesi: con l'AI del telefono se c'è, altrimenti con un breve estratto tradotto.
enum Digester {
    static func news(_ item: NewsItem, inDepth: Bool) async -> Digest {
        let digest = await prepare(item, inDepth: inDepth)
        let caution: String
        switch item.source?.topic {
        case .scienza: caution = " Non è un consiglio medico: per la tua salute parla con il medico."
        case .psicologia: caution = " Non sostituisce il parere di uno psicologo o di un medico."
        default: return digest
        }
        return Digest(lines: digest.lines, origin: digest.origin, note: digest.note + caution)
    }

    private static func prepare(_ item: NewsItem, inDepth: Bool) async -> Digest {
        var text = item.excerpt
        if text.count < 1500, let page = try? await ArticleReader.text(at: item.link), page.count > text.count {
            text = page
        }
        text = afterTitle(text, title: item.title)
        guard text.count > 80 else { return empty("La fonte non pubblica un testo leggibile dall'app: apri l'articolo completo.") }

        if Explainer.isAvailable {
            let topic = item.source?.topic
            if topic == .mercati {
                if let n = try? await Explainer.market(title: item.title, text: text) {
                    return ai([NoteLine(title: "", text: n.summary), NoteLine(title: "Cosa si prevede", text: n.forecast),
                               NoteLine(title: "Cosa può cambiare per famiglie e imprese", text: n.impact),
                               NoteLine(title: "Cosa resta incerto", text: n.uncertainty)],
                              extra: " Le previsioni sono della fonte, non dell'app, e non sono consigli di investimento.")
                }
            } else if topic == .politica {
                if let n = try? await Explainer.law(title: item.title, text: text) {
                    return ai([NoteLine(title: "", text: n.summary), NoteLine(title: "A che punto è", text: n.status),
                               NoteLine(title: "Chi riguarda", text: n.who), NoteLine(title: "Cosa cambia", text: n.change)],
                              extra: " Non è una consulenza legale.")
                }
            } else if topic == .scienza {
                if let n = try? await Explainer.science(title: item.title, text: text) {
                    return ai([NoteLine(title: "", text: n.summary), NoteLine(title: "A che punto è", text: n.stage),
                               NoteLine(title: "Chi può trarne beneficio", text: n.benefits),
                               NoteLine(title: "Limiti e prossimi passi", text: n.limits)])
                }
            } else if topic == .psicologia {
                if let n = try? await Explainer.mind(title: item.title, text: text) {
                    return ai([NoteLine(title: "", text: n.summary), NoteLine(title: "Su cosa si basa", text: n.evidence),
                               NoteLine(title: "Nella vita di tutti i giorni", text: n.practice),
                               NoteLine(title: "Limiti e cautele", text: n.limits)])
                }
            } else if inDepth {
                if let n = try? await Explainer.tech(title: item.title, text: text) {
                    return ai([NoteLine(title: "", text: n.summary), NoteLine(title: "A cosa serve", text: n.use),
                               NoteLine(title: "Chi la usa", text: n.who),
                               NoteLine(title: "Per chi lavora nell'informatica", text: n.professional)])
                }
            } else if topic == .futuro || topic == .tecnologia {
                if let n = try? await Explainer.everyday(title: item.title, text: text) {
                    return ai([NoteLine(title: "", text: n.summary), NoteLine(title: "Che benefici porta", text: n.benefits),
                               NoteLine(title: "Cosa può cambiare", text: n.impact),
                               NoteLine(title: "Limiti e rischi", text: n.limits)])
                }
            } else if let n = try? await Explainer.brief(title: item.title, text: text) {
                return ai([NoteLine(title: "", text: n.summary)])
            }
            if let summary = try? await Explainer.plain(title: item.title, text: text) {
                return ai([NoteLine(title: "", text: summary)])
            }
        }
        return await extract(text)
    }

    /// Tendenze ricavate solo dai titoli raccolti, un gruppo per ciascun Paese.
    static func trends(_ news: [NewsItem]) async -> Digest {
        guard Explainer.isAvailable else { return empty(Explainer.unavailableReason) }
        let groups = Area.of(.politica).map { area in
            "\(area.title):\n" + news.filter { $0.mainArea == area }.prefix(14).map { "- \($0.title.prefix(110))" }.joined(separator: "\n")
        }
        guard let n = try? await Explainer.trends(groups.joined(separator: "\n\n")) else {
            return empty("L'AI non è riuscita a riassumere le tendenze: riprova più tardi.")
        }
        return ai([NoteLine(title: "Unione europea", text: n.ue), NoteLine(title: "Stati Uniti", text: n.usa),
                   NoteLine(title: "Cina", text: n.cina), NoteLine(title: "A confronto", text: n.comparison)],
                  extra: " Si basa solo sui titoli raccolti.")
    }

    /// Alcune pagine ripetono menu e titolo prima dell'articolo: si parte da dopo il titolo.
    private static func afterTitle(_ text: String, title: String) -> String {
        guard let range = text.range(of: title, options: .caseInsensitive),
              text.distance(from: text.startIndex, to: range.lowerBound) < 400 else { return text }
        let rest = text[range.upperBound...].trimmingCharacters(in: .whitespacesAndNewlines)
        return rest.count > 200 ? rest : text
    }

    private static func ai(_ lines: [NoteLine], extra: String = "") -> Digest {
        let useful = lines.filter { !$0.text.lowercased().hasPrefix("non indicato") }
        return Digest(lines: useful, origin: .ai,
                      note: "Scritta dall'AI sul tuo iPhone a partire dalla fonte: può sbagliare, controlla l'originale.\(extra)")
    }

    private static func empty(_ reason: String) -> Digest { Digest(lines: [], origin: .none, note: reason) }

    /// Al massimo tre frasi, le prime abbastanza lunghe da dire qualcosa.
    private static func extract(_ text: String) async -> Digest {
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        var chosen: [String] = []
        var length = 0
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            let sentence = text[range].trimmingCharacters(in: .whitespacesAndNewlines)
            if sentence.count >= 40 && sentence.count <= 400 {
                if !chosen.isEmpty && length + sentence.count > 450 { return false }
                chosen.append(sentence)
                length += sentence.count
            }
            return chosen.count < 3
        }
        guard !chosen.isEmpty else { return empty(Explainer.unavailableReason) }
        var result = chosen.joined(separator: " ")
        var how = "Prime frasi della fonte."
        if Language.isEnglish(result) {
            let session = TranslationSession(installedSource: Locale.Language(identifier: "en"),
                                             target: Locale.Language(identifier: "it"))
            if let translated = try? await session.translate(result).targetText {
                result = translated
                how = "Prime frasi della fonte, tradotte in automatico."
            }
        }
        return Digest(lines: [NoteLine(title: "", text: result)], origin: .extract,
                      note: "\(how) \(Explainer.unavailableReason)")
    }
}

/// Legge i paragrafi di una pagina web quando il feed contiene troppo poco testo.
enum ArticleReader {
    static func text(at url: URL) async throws -> String {
        var request = URLRequest(url: url, timeoutInterval: 20)
        request.setValue("Backlitly/0.7 (app iOS)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              http.mimeType?.contains("html") == true, data.count < 3_000_000 else { throw FetchError.empty }
        var html = String(decoding: data, as: UTF8.self)
        html = html.replacingOccurrences(
            of: "(?is)<(script|style|nav|header|footer|aside|figure|form)\\b.*?</\\1>", with: " ", options: .regularExpression)
        let body = first("(?is)<article\\b.*?</article>", in: html) ?? first("(?is)<main\\b.*?</main>", in: html) ?? html
        guard let regex = try? NSRegularExpression(pattern: "(?is)<p\\b[^>]*>(.*?)</p>") else { throw FetchError.empty }
        let paragraphs = regex.matches(in: body, range: NSRange(body.startIndex..., in: body)).compactMap { match -> String? in
            guard let range = Range(match.range(at: 1), in: body) else { return nil }
            let clean = TextTools.plain(String(body[range]))
            return clean.count > 40 ? clean : nil
        }
        return String(paragraphs.joined(separator: " ").prefix(8000))
    }

    private static func first(_ pattern: String, in text: String) -> String? {
        text.range(of: pattern, options: .regularExpression).map { String(text[$0]) }
    }
}
