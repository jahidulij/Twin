import Foundation
final class RSSParser: NSObject, XMLParserDelegate {
    private var items: [Article] = []
    private let fallbackSource: String
    private var inItem = false
    private var text = ""
    private var title = ""
    private var link = ""
    private var desc = ""
    private var dateText = ""
    private var source = ""
    init(fallbackSource: String) {
        self.fallbackSource = fallbackSource
    }
    static func parse(_ data: Data, fallbackSource: String) -> [Article] {
        let delegate = RSSParser(fallbackSource: fallbackSource)
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.items
    }
    static func clean(_ html: String) -> String {
        var result = html.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
        let entities: [(String, String)] = [
            ("&nbsp;", " "), ("&quot;", "\""), ("&#39;", "'"), ("&#x27;", "'"),
            ("&apos;", "'"), ("&lt;", "<"), ("&gt;", ">"), ("&amp;", "&")
        ]
        for (entity, replacement) in entities {
            result = result.replacingOccurrences(of: entity, with: replacement)
        }
        result = result.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    static func parseDate(_ text: String) -> Date? {
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        if let date = ISO8601DateFormatter().date(from: value) {
            return date
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        let formats = [
            "EEE, dd MMM yyyy HH:mm:ss Z",
            "EEE, dd MMM yyyy HH:mm:ss zzz",
            "dd MMM yyyy HH:mm:ss Z"
        ]
        for format in formats {
            formatter.dateFormat = format
            if let date = formatter.date(from: value) {
                return date
            }
        }
        return nil
    }
    private func reset() {
        title = ""
        link = ""
        desc = ""
        dateText = ""
        source = ""
        text = ""
    }
    private func finishItem() {
        let cleanLink = link.trimmingCharacters(in: .whitespacesAndNewlines)
        var cleanTitle = RSSParser.clean(title)
        let cleanSource = RSSParser.clean(source)
        let sourceName = cleanSource.isEmpty ? fallbackSource : cleanSource
        guard !cleanTitle.isEmpty, cleanLink.hasPrefix("http"), URL(string: cleanLink) != nil else {
            reset()
            return
        }
        let suffix = " - " + sourceName
        if cleanTitle.hasSuffix(suffix) {
            cleanTitle = String(cleanTitle.dropLast(suffix.count))
        }
        var snippet = RSSParser.clean(desc)
        if cleanLink.contains("news.google.com") {
            snippet = ""
        }
        if snippet.count > 400 {
            snippet = String(snippet.prefix(400)) + "…"
        }
        let date = RSSParser.parseDate(dateText) ?? Date()
        items.append(Article(title: cleanTitle, link: cleanLink, source: sourceName, date: date, snippet: snippet))
        reset()
    }
    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        if elementName == "item" || elementName == "entry" {
            inItem = true
            reset()
            return
        }
        guard inItem else { return }
        text = ""
        if elementName == "link", link.isEmpty, let href = attributeDict["href"] {
            link = href
        }
    }
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inItem {
            text += string
        }
    }
    func parser(_ parser: XMLParser, foundCDATA CDATABlock: Data) {
        if inItem, let string = String(data: CDATABlock, encoding: .utf8) {
            text += string
        }
    }
    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        guard inItem else { return }
        let value = text.trimmingCharacters(in: .whitespacesAndNewlines)
        switch elementName {
        case "item", "entry":
            finishItem()
            inItem = false
            return
        case "title":
            if title.isEmpty { title = value }
        case "link":
            if link.isEmpty { link = value }
        case "description", "summary":
            if desc.isEmpty { desc = value }
        case "pubDate", "updated", "published", "dc:date":
            if dateText.isEmpty { dateText = value }
        case "source":
            if source.isEmpty { source = value }
        default:
            break
        }
        text = ""
    }
}
