import Foundation

/// Archivio pubblico e gratuito della SEC. Regole: massimo 10 richieste al secondo
/// e un'email di contatto nell'intestazione User-Agent.
struct EdgarService {
    let email: String

    private struct Submissions: Decodable {
        struct Filings: Decodable { let recent: Recent }
        struct Recent: Decodable {
            let accessionNumber: [String]
            let filingDate: [String]
            let form: [String]
            let items: [String]
            let primaryDocument: [String]
        }
        let filings: Filings
    }

    private struct Folder: Decodable {
        struct Directory: Decodable { let item: [Entry] }
        struct Entry: Decodable { let name: String }
        let directory: Directory
    }

    private func get(_ address: String) async throws -> Data {
        guard let url = URL(string: address) else { throw FetchError.empty }
        var request = URLRequest(url: url, timeoutInterval: 25)
        request.setValue("Backlitly \(email)", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, http.statusCode != 200 { throw FetchError.status(http.statusCode) }
        return data
    }

    func decisions(for company: Company, limit: Int = 8) async throws -> [Decision] {
        let cik = String(format: "%010d", company.cik)
        let data = try await get("https://data.sec.gov/submissions/CIK\(cik).json")
        let recent = try JSONDecoder().decode(Submissions.self, from: data).filings.recent
        let count = [recent.accessionNumber.count, recent.filingDate.count, recent.form.count,
                     recent.items.count, recent.primaryDocument.count].min() ?? 0
        var result: [Decision] = []
        for i in 0..<count where recent.form[i] == "8-K" {
            guard let day = TextTools.date(recent.filingDate[i]) else { continue }
            let codes = recent.items[i].split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
            result.append(Decision(accession: recent.accessionNumber[i], cik: company.cik, date: day,
                                   items: codes, primaryDocument: recent.primaryDocument[i]))
            if result.count == limit { break }
        }
        return result
    }

    /// Il testo utile sta quasi sempre nel comunicato allegato (allegato 99), non nel modulo.
    func text(of decision: Decision) async throws -> String {
        var name = decision.primaryDocument
        if let data = try? await get("\(decision.folder)/index.json"),
           let folder = try? JSONDecoder().decode(Folder.self, from: data) {
            let pages = folder.directory.item.map(\.name).filter { $0.lowercased().hasSuffix(".htm") }
            let release = pages.first {
                $0.lowercased().range(of: "ex(hibit)?[-_]?99", options: .regularExpression) != nil
            }
            name = release ?? name
        }
        guard !name.isEmpty else { throw FetchError.empty }
        let data = try await get("\(decision.folder)/\(name)")
        let html = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
        let text = TextTools.plain(html)
        guard text.count > 80 else { throw FetchError.empty }
        return text
    }
}
