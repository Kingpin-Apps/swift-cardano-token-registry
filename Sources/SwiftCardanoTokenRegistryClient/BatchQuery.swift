import Foundation
import SwiftCardanoTokenRegistry

/// Request body for `POST /metadata/query`. `subjects` is required; `properties`
/// optionally narrows the response to a subset of attested fields per subject.
public struct BatchQueryRequest: Sendable, Codable {
    public var subjects: [String]
    public var properties: [String]?

    public init(subjects: [Subject], properties: [String]? = nil) {
        self.subjects = subjects.map(\.value)
        self.properties = properties
    }

    public init(subjects: [String], properties: [String]? = nil) {
        self.subjects = subjects
        self.properties = properties
    }
}

/// Response body for `POST /metadata/query`.
public struct BatchQueryResponse: Sendable, Codable {
    public var subjects: [GoguenRegistryEntry]

    public init(subjects: [GoguenRegistryEntry]) {
        self.subjects = subjects
    }
}

/// What a batch query found: the entries that could be read, and those that could not.
public struct BatchQueryResults: Sendable, Equatable {
    /// The entries, one at most for each subject asked for.
    public var entries: [GoguenRegistryEntry]
    /// The entries in the answer that could not be used.
    public var failures: [BatchQueryFailure]

    public init(entries: [GoguenRegistryEntry] = [], failures: [BatchQueryFailure] = []) {
        self.entries = entries
        self.failures = failures
    }
}

/// An entry in a batch query's answer that could not be used.
public struct BatchQueryFailure: Error, Equatable {
    /// The subject the entry gives, or nil when that cannot be read.
    public var subject: Subject?
    /// What is wrong with it.
    public var error: ClientError

    public init(subject: Subject?, error: ClientError) {
        self.subject = subject
        self.error = error
    }
}

/// The answer to a batch query, each entry decoded on its own.
struct BatchQueryElements: Decodable {
    var subjects: [Element]

    struct Element: Decodable {
        var subject: Subject?
        var entry: Result<GoguenRegistryEntry, any Error>

        init(from decoder: Decoder) throws {
            entry = Result { try GoguenRegistryEntry(from: decoder) }
            let container = try? decoder.container(keyedBy: GoguenRegistryEntry.CodingKeys.self)
            subject = try? container?.decode(Subject.self, forKey: .subject)
        }
    }
}
