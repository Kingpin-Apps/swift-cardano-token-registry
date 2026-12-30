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
        let file = try FileHandle(forReadingFrom: url)
        defer { try? file.close() }
        // One byte past the limit shows that a file is too large, however large.
        let data = try file.read(upToCount: maxBytes + 1) ?? Data()
        guard data.count <= maxBytes else {
            throw TokenRegistryError.validation(
                "file \(url.lastPathComponent) exceeds maximum \(maxBytes) bytes"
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

    /// Move `<subject>.json.draft` to `<subject>.json`, in one step that replaces
    /// a file already there. Returns the final URL.
    ///
    /// - Throws: When `draftURL` does not end in `.json.draft`, or cannot be
    ///   moved; a file already at the final URL is then left as it was.
    public static func finalize(draftAt draftURL: URL) throws -> URL {
        guard draftURL.lastPathComponent.hasSuffix(".\(draftExtension)") else {
            throw TokenRegistryError.validation(
                "\(draftURL.lastPathComponent) is not a draft: its name must end in .\(draftExtension)"
            )
        }
        let finalURL = draftURL.deletingPathExtension()
        guard rename(draftURL.path, finalURL.path) == 0 else {
            let code = errno
            throw CocoaError(
                code == ENOENT ? .fileNoSuchFile : .fileWriteUnknown,
                userInfo: [
                    NSFilePathErrorKey: draftURL.path,
                    NSUnderlyingErrorKey: NSError(domain: NSPOSIXErrorDomain, code: Int(code)),
                ])
        }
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
