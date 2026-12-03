import Foundation

/// Just enough MIME to turn a raw email into sender, subject, date and readable text.
/// Handles multipart, base64, quoted-printable, encoded-word headers and the
/// Chinese charsets 163 mail often uses (GBK / GB2312 / GB18030).
nonisolated enum MIMEMessage {
    struct Parsed {
        var from: String
        var subject: String
        var date: Date
        var body: String
    }

    static func parse(_ raw: Data) -> Parsed {
        let (headers, body) = split(raw)
        let text = bestText(headers: headers, body: body)
        return Parsed(from: decodeWords(headers["from"] ?? ""),
                      subject: decodeWords(headers["subject"] ?? ""),
                      date: parseDate(headers["date"]) ?? .now,
                      body: String(cleanup(text).prefix(4000)))
    }

    // MARK: Structure

    /// Headers (lower-cased names, folded lines joined) and the body bytes.
    static func split(_ data: Data) -> ([String: String], Data) {
        let crlf = Data("\r\n\r\n".utf8), lf = Data("\n\n".utf8)
        let range = data.firstRange(of: crlf) ?? data.firstRange(of: lf)
        let headData = range.map { data[data.startIndex..<$0.lowerBound] } ?? data[...]
        let body = range.map { Data(data[$0.upperBound...]) } ?? Data()
        let headText = String(decoding: headData, as: UTF8.self)
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\n ", with: " ")
            .replacingOccurrences(of: "\n\t", with: " ")
        var headers: [String: String] = [:]
        for line in headText.split(separator: "\n") {
            guard let colon = line.firstIndex(of: ":") else { continue }
            let name = line[..<colon].trimmingCharacters(in: .whitespaces).lowercased()
            let value = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
            if headers[name] == nil { headers[name] = value }
        }
        return (headers, body)
    }

    /// Prefers text/plain anywhere in the message, else stripped HTML.
    private static func bestText(headers: [String: String], body: Data) -> String {
        var plain: String?
        var html: String?
        collect(headers: headers, body: body, plain: &plain, html: &html, depth: 0)
        if let plain, !plain.trimmed.isEmpty { return plain }
        if let html { return stripHTML(html) }
        return String(decoding: body, as: UTF8.self)
    }

    private static func collect(headers: [String: String], body: Data, plain: inout String?, html: inout String?, depth: Int) {
        let type = (headers["content-type"] ?? "text/plain").lowercased()
        if type.hasPrefix("multipart/"), depth < 6, let boundary = param("boundary", in: headers["content-type"] ?? "") {
            for part in parts(of: body, boundary: boundary) {
                let (h, b) = split(part)
                collect(headers: h, body: b, plain: &plain, html: &html, depth: depth + 1)
            }
            return
        }
        let isAttachment = (headers["content-disposition"] ?? "").lowercased().hasPrefix("attachment")
        guard !isAttachment, type.hasPrefix("text/") else { return }
        let decoded = decodeTransfer(body, encoding: headers["content-transfer-encoding"])
        let text = decodeCharset(decoded, charset: param("charset", in: headers["content-type"] ?? ""))
        if type.hasPrefix("text/html") { if html == nil { html = text } }
        else if plain == nil { plain = text }
    }

    /// Splits a multipart body. Latin-1 maps bytes 1:1, so slicing as text keeps the bytes intact.
    private static func parts(of body: Data, boundary: String) -> [Data] {
        guard let text = String(data: body, encoding: .isoLatin1) else { return [] }
        return text.components(separatedBy: "--" + boundary)
            .dropFirst()
            .filter { !$0.hasPrefix("--") }
            .compactMap { part in
                var p = Substring(part)
                while let c = p.first, c.isNewline { p = p.dropFirst() }
                return String(p).data(using: .isoLatin1)
            }
    }

    static func param(_ name: String, in header: String) -> String? {
        let pattern = "(?i)(?:^|;)\\s*" + name + "\\s*=\\s*(\"([^\"]*)\"|[^;\\s]+)"
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let m = regex.firstMatch(in: header, range: NSRange(header.startIndex..., in: header)) else { return nil }
        if let r = Range(m.range(at: 2), in: header) { return String(header[r]) }
        if let r = Range(m.range(at: 1), in: header) { return String(header[r]) }
        return nil
    }

    // MARK: Decoding

    static func decodeTransfer(_ data: Data, encoding: String?) -> Data {
        switch (encoding ?? "").lowercased().trimmed {
        case "base64":
            var cleaned = String(decoding: data, as: UTF8.self).filter { !$0.isWhitespace }
            cleaned = String(cleaned.prefix(cleaned.count - cleaned.count % 4))   // tolerate a cut-off fetch
            return Data(base64Encoded: cleaned, options: .ignoreUnknownCharacters) ?? data
        case "quoted-printable":
            return quotedPrintable(data, underscoreIsSpace: false)
        default:
            return data
        }
    }

    static func quotedPrintable(_ data: Data, underscoreIsSpace: Bool) -> Data {
        let bytes = [UInt8](data)
        var out: [UInt8] = []
        out.reserveCapacity(bytes.count)
        var i = 0
        func hex(_ b: UInt8) -> UInt8? {
            switch b {
            case 48...57: b - 48
            case 65...70: b - 55
            case 97...102: b - 87
            default: nil
            }
        }
        while i < bytes.count {
            let b = bytes[i]
            if b == 61 { // "="
                if i + 1 < bytes.count, bytes[i + 1] == 10 { i += 2; continue }
                if i + 2 < bytes.count, bytes[i + 1] == 13, bytes[i + 2] == 10 { i += 3; continue }
                if i + 2 < bytes.count, let h = hex(bytes[i + 1]), let l = hex(bytes[i + 2]) {
                    out.append(h << 4 | l); i += 3; continue
                }
            }
            out.append(underscoreIsSpace && b == 95 ? 32 : b)
            i += 1
        }
        return Data(out)
    }

    static func decodeCharset(_ data: Data, charset: String?) -> String {
        let name = (charset ?? "utf-8").lowercased().trimmed
        let encoding: String.Encoding
        switch name {
        case "gbk", "gb2312", "gb18030", "x-gbk", "cp936":
            encoding = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.GB_18030_2000.rawValue)))
        case "big5":
            encoding = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.big5.rawValue)))
        case "iso-8859-1", "latin1": encoding = .isoLatin1
        case "us-ascii", "ascii": encoding = .utf8
        default: encoding = .utf8
        }
        return String(data: data, encoding: encoding) ?? String(decoding: data, as: UTF8.self)
    }

    /// "=?UTF-8?B?5L2g5aW9?=" → "你好". Joins adjacent encoded words.
    static func decodeWords(_ value: String) -> String {
        guard value.contains("=?") else { return value }
        let joined = value.replacingOccurrences(of: #"\?=\s+=\?"#, with: "?==?", options: .regularExpression)
        guard let regex = try? NSRegularExpression(pattern: #"=\?([^?]+)\?([BbQq])\?([^?]*)\?="#) else { return value }
        var result = joined
        for m in regex.matches(in: joined, range: NSRange(joined.startIndex..., in: joined)).reversed() {
            guard let whole = Range(m.range, in: joined),
                  let cs = Range(m.range(at: 1), in: joined),
                  let enc = Range(m.range(at: 2), in: joined),
                  let txt = Range(m.range(at: 3), in: joined) else { continue }
            let payload = String(joined[txt])
            let bytes: Data
            if joined[enc].uppercased() == "B" {
                bytes = Data(base64Encoded: payload, options: .ignoreUnknownCharacters) ?? Data(payload.utf8)
            } else {
                bytes = quotedPrintable(Data(payload.utf8), underscoreIsSpace: true)
            }
            let decoded = decodeCharset(bytes, charset: String(joined[cs]))
            if let target = Range(NSRange(whole, in: joined), in: result) { result.replaceSubrange(target, with: decoded) }
        }
        return result
    }

    static func parseDate(_ value: String?) -> Date? {
        guard var value else { return nil }
        if let paren = value.firstIndex(of: "(") { value = String(value[..<paren]).trimmed }
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        for format in ["EEE, d MMM yyyy HH:mm:ss Z", "d MMM yyyy HH:mm:ss Z", "EEE, d MMM yyyy HH:mm Z"] {
            f.dateFormat = format
            if let d = f.date(from: value) { return d }
        }
        return nil
    }

    static func stripHTML(_ html: String) -> String {
        var s = html
        for pattern in ["(?is)<(style|script|head)[^>]*>.*?</\\1>", "(?i)<br\\s*/?>", "(?i)</(p|div|tr|li|h[1-6])>"] {
            let replacement = pattern.contains("style") ? "" : "\n"
            s = s.replacingOccurrences(of: pattern, with: replacement, options: .regularExpression)
        }
        s = s.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        let entities = ["&nbsp;": " ", "&amp;": "&", "&lt;": "<", "&gt;": ">", "&quot;": "\"", "&#39;": "'", "&rsquo;": "’", "&ldquo;": "“", "&rdquo;": "”"]
        for (k, v) in entities { s = s.replacingOccurrences(of: k, with: v) }
        return s
    }

    private static func cleanup(_ text: String) -> String {
        text.replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "[ \t]+\n", with: "\n", options: .regularExpression)
            .replacingOccurrences(of: "\n{3,}", with: "\n\n", options: .regularExpression)
            .trimmed
    }
}
