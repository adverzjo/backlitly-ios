import Foundation

/// Fonti e aziende dell'app. Per aggiungere una fonte basta una riga,
/// dopo aver controllato che il sito permetta il riuso del feed.
enum Catalog {
    static let sources: [Source] = [
        Source(id: "mit-ai", name: "MIT News · AI", feed: "https://news.mit.edu/topic/mitartificial-intelligence2-rss.xml",
               topic: .tecnologia, kind: .ricerca, language: "EN", area: .ai),
        Source(id: "huggingface", name: "Hugging Face", feed: "https://huggingface.co/blog/feed.xml",
               topic: .tecnologia, kind: .azienda, language: "EN", area: .ai),
        Source(id: "nvidia", name: "NVIDIA Blog", feed: "https://blogs.nvidia.com/feed/",
               topic: .tecnologia, kind: .azienda, language: "EN", area: .ai),
        Source(id: "mit-robot", name: "MIT News · Robotica", feed: "https://news.mit.edu/topic/mitrobotics-rss.xml",
               topic: .tecnologia, kind: .ricerca, language: "EN", area: .robotica),
        Source(id: "ieee-robot", name: "IEEE Spectrum · Robotica", feed: "https://spectrum.ieee.org/feeds/topic/robotics.rss",
               topic: .tecnologia, kind: .giornalismo, language: "EN", area: .robotica),
        Source(id: "infoq", name: "InfoQ", feed: "https://feed.infoq.com/",
               topic: .tecnologia, kind: .giornalismo, language: "EN", area: .sviluppo),
        Source(id: "github", name: "GitHub Blog", feed: "https://github.blog/feed/",
               topic: .tecnologia, kind: .azienda, language: "EN", area: .sviluppo),
        Source(id: "csirt", name: "CSIRT Italia", feed: "https://www.acn.gov.it/portale/feedrss/-/journal/rss/20119/723192",
               topic: .tecnologia, kind: .istituzione, language: "IT", area: .sicurezza),
        Source(id: "nist", name: "NIST", feed: "https://www.nist.gov/news-events/information%20technology/rss.xml",
               topic: .tecnologia, kind: .istituzione, language: "EN", area: .sicurezza),
        Source(id: "cloudflare", name: "Cloudflare Blog", feed: "https://blog.cloudflare.com/rss/",
               topic: .tecnologia, kind: .azienda, language: "EN", area: .cloud),
        Source(id: "aws", name: "AWS News Blog", feed: "https://aws.amazon.com/blogs/aws/feed/",
               topic: .tecnologia, kind: .azienda, language: "EN", area: .cloud),
        Source(id: "bce", name: "Banca centrale europea", feed: "https://www.ecb.europa.eu/rss/press.html",
               topic: .mercati, kind: .istituzione, language: "EN"),
        Source(id: "fed", name: "Federal Reserve", feed: "https://www.federalreserve.gov/feeds/press_all.xml",
               topic: .mercati, kind: .istituzione, language: "EN"),
        Source(id: "istat", name: "Istat", feed: "https://www.istat.it/feed/",
               topic: .attualita, kind: .istituzione, language: "IT"),
        Source(id: "globalvoices", name: "Global Voices", feed: "https://it.globalvoices.org/feed/",
               topic: .attualita, kind: .giornalismo, language: "IT"),
        Source(id: "conversation", name: "The Conversation", feed: "https://theconversation.com/europe/articles.atom",
               topic: .attualita, kind: .giornalismo, language: "EN"),
        Source(id: "commissione", name: "Commissione europea",
               feed: "https://ec.europa.eu/commission/presscorner/api/rss?language=it",
               topic: .politica, kind: .istituzione, language: "IT/EN"),
        Source(id: "parlamento", name: "Parlamento europeo",
               feed: "https://www.europarl.europa.eu/rss/doc/press-releases/it.xml",
               topic: .politica, kind: .istituzione, language: "IT/EN")
    ]

    static let companies: [Company] = [
        Company(cik: 320193, name: "Apple", ticker: "AAPL"),
        Company(cik: 789019, name: "Microsoft", ticker: "MSFT"),
        Company(cik: 1045810, name: "NVIDIA", ticker: "NVDA"),
        Company(cik: 1652044, name: "Alphabet (Google)", ticker: "GOOGL"),
        Company(cik: 1018724, name: "Amazon", ticker: "AMZN"),
        Company(cik: 1326801, name: "Meta", ticker: "META"),
        Company(cik: 1318605, name: "Tesla", ticker: "TSLA"),
        Company(cik: 1730168, name: "Broadcom", ticker: "AVGO"),
        Company(cik: 2488, name: "AMD", ticker: "AMD"),
        Company(cik: 50863, name: "Intel", ticker: "INTC"),
        Company(cik: 804328, name: "Qualcomm", ticker: "QCOM"),
        Company(cik: 1341439, name: "Oracle", ticker: "ORCL"),
        Company(cik: 1108524, name: "Salesforce", ticker: "CRM"),
        Company(cik: 796343, name: "Adobe", ticker: "ADBE"),
        Company(cik: 51143, name: "IBM", ticker: "IBM"),
        Company(cik: 858877, name: "Cisco", ticker: "CSCO"),
        Company(cik: 1065280, name: "Netflix", ticker: "NFLX"),
        Company(cik: 1744489, name: "Disney", ticker: "DIS"),
        Company(cik: 19617, name: "JPMorgan Chase", ticker: "JPM"),
        Company(cik: 70858, name: "Bank of America", ticker: "BAC"),
        Company(cik: 886982, name: "Goldman Sachs", ticker: "GS"),
        Company(cik: 1067983, name: "Berkshire Hathaway", ticker: "BRK.B"),
        Company(cik: 1403161, name: "Visa", ticker: "V"),
        Company(cik: 1141391, name: "Mastercard", ticker: "MA"),
        Company(cik: 104169, name: "Walmart", ticker: "WMT"),
        Company(cik: 21344, name: "Coca-Cola", ticker: "KO"),
        Company(cik: 34088, name: "ExxonMobil", ticker: "XOM"),
        Company(cik: 200406, name: "Johnson & Johnson", ticker: "JNJ"),
        Company(cik: 78003, name: "Pfizer", ticker: "PFE"),
        Company(cik: 12927, name: "Boeing", ticker: "BA")
    ]

    static let defaultFollowed: Set<Int> = [320193, 789019, 1045810, 1652044, 1018724, 1326801, 1318605]

    static func source(_ id: String) -> Source? { sources.first { $0.id == id } }
    static func company(_ cik: Int) -> Company? { companies.first { $0.cik == cik } }
}
