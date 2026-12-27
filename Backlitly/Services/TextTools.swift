import Foundation

enum TextTools {
    /// Toglie i tag e le entità più comuni dall'HTML di feed e documenti.
    static func plain(_ html: String) -> String {
        var s = html
        for pattern in ["(?is)<ix:header.*?</ix:header>", "(?is)<style.*?</style>", "(?is)<script.*?</script>",
                        "(?s)<!--.*?-->", "(?s)<[^>]+>"] {
            s = s.replacingOccurrences(of: pattern, with: " ", options: .regularExpression)
        }
        let entities = ["&nbsp;": " ", "&#160;": " ", "&lt;": "<", "&gt;": ">", "&quot;": "\"",
                        "&#39;": "'", "&#8217;": "’", "&#8216;": "‘", "&#8220;": "“", "&#8221;": "”",
                        "&#8211;": "–", "&#8212;": "—", "&#8230;": "…", "&rsquo;": "’", "&amp;": "&"]
        // &amp; va sostituita per ultima, altrimenti crea nuove entità.
        for (k, v) in entities where k != "&amp;" { s = s.replacingOccurrences(of: k, with: v) }
        s = s.replacingOccurrences(of: "&amp;", with: "&")
        s = s.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static let mailFormats = ["EEE, d MMM yyyy HH:mm:ss Z", "EEE, d MMM yyyy HH:mm:ss zzz",
                                      "EEE, d MMM yyyy HH:mm Z", "yyyy-MM-dd",
                                      "MM/dd/yyyy, HH:mm", "MM/dd/yyyy - HH:mm"]

    static func date(_ raw: String) -> Date? {
        let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = iso.date(from: text) { return d }
        iso.formatOptions = [.withInternetDateTime]
        if let d = iso.date(from: text) { return d }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        for format in mailFormats {
            f.dateFormat = format
            if let d = f.date(from: text) { return d }
        }
        return nil
    }
}
