import Foundation
import PDFKit
import UniformTypeIdentifiers

/// Pulls plain text out of an imported file for the experience library.
/// PDF, TXT and Markdown are read on the phone. Word and Pages need converting
/// (to PDF) for now; scanned PDFs without a text layer need text recognition later.
enum DocumentImporter {
    static let markdown = UTType(filenameExtension: "md") ?? .plainText
    static let docx = UTType(filenameExtension: "docx") ?? .data
    static let pages = UTType(filenameExtension: "pages") ?? .data
    static let allowedTypes: [UTType] = [.pdf, .plainText, markdown, docx, pages]

    enum ImportError: LocalizedError {
        case needsConversion(String)
        case noText
        case unreadable

        var errorDescription: String? {
            switch self {
            case .needsConversion(let ext):
                "\(ext.uppercased()) files can’t be read yet. Export it as a PDF, then import the PDF."
            case .noText:
                "This file has no readable text. If it’s a scan, export it with text recognition first."
            case .unreadable:
                "This file couldn’t be opened."
            }
        }
    }

    static func extractText(from url: URL) throws -> String {
        let accessing = url.startAccessingSecurityScopedResource()
        defer { if accessing { url.stopAccessingSecurityScopedResource() } }

        let ext = url.pathExtension.lowercased()
        let text: String
        switch ext {
        case "pdf":
            guard let doc = PDFDocument(url: url) else { throw ImportError.unreadable }
            text = (0..<doc.pageCount).compactMap { doc.page(at: $0)?.string }.joined(separator: "\n")
        case "txt", "md", "markdown":
            guard let s = try? String(contentsOf: url, encoding: .utf8) else { throw ImportError.unreadable }
            text = s
        case "docx", "doc", "pages":
            throw ImportError.needsConversion(ext)
        default:
            guard let s = try? String(contentsOf: url, encoding: .utf8) else { throw ImportError.unreadable }
            text = s
        }
        guard !text.trimmed.isEmpty else { throw ImportError.noText }
        return text
    }
}
