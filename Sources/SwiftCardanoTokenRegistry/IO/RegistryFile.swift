import Foundation

public enum RegistryFile {
    public static let maxBytes = 380_000
    public static let canonicalExtension = "json"
    public static let draftExtension = "json.draft"

    public static func canonicalURL(for subject: Subject, in directory: URL) -> URL {
        directory.appendingPathComponent(subject.value).appendingPathExtension(canonicalExtension)
    }

    public static func draftURL(for subject: Subject, in directory: URL) -> URL {
        directory.appendingPathComponent("\(subject.value).\(draftExtension)")
    }

    public static func load(from url: URL) throws -> GoguenRegistryEntry {
        let data = try Data(contentsOf: url)
        guard data.count <= maxBytes else {
            throw TokenRegistryError.validation(
                "file \(url.lastPathComponent) is \(data.count) bytes, exceeds maximum \(maxBytes)"
            )
        }
        return try JSONDecoder().decode(GoguenRegistryEntry.self, from: data)
    }

    public static func save(_ entry: GoguenRegistryEntry, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(entry)
        guard data.count <= maxBytes else {
            throw TokenRegistryError.validation(
                "encoded entry is \(data.count) bytes, exceeds maximum \(maxBytes)"
            )
        }
        try data.write(to: url, options: .atomic)
    }

    /// Move `<subject>.json.draft` to `<subject>.json`. Returns the final URL.
    public static func finalize(draftAt draftURL: URL) throws -> URL {
        let finalURL = draftURL.deletingPathExtension()
        if FileManager.default.fileExists(atPath: finalURL.path) {
            try FileManager.default.removeItem(at: finalURL)
        }
        try FileManager.default.moveItem(at: draftURL, to: finalURL)
        return finalURL
    }

    /// Check that the file's basename (without extension or .draft suffix) equals the subject.
    /// Returns nil if valid, otherwise a `ValidationIssue`.
    public static func checkFileName(_ url: URL, matches subject: Subject) -> ValidationIssue? {
        var name = url.lastPathComponent
        if name.hasSuffix(".\(draftExtension)") {
            name.removeLast(draftExtension.count + 1)
        } else if name.hasSuffix(".\(canonicalExtension)") {
            name.removeLast(canonicalExtension.count + 1)
        }
        if name == subject.value {
            return nil
        }
        return .fileNameDoesNotMatchSubject(baseName: name, subject: subject.value)
    }
}
