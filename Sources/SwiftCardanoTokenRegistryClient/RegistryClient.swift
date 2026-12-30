import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
import SwiftCardanoTokenRegistry

/// Read-only client for the Cardano Token Registry's `metadata-server` HTTP API.
///
/// Construct with a network-specific base URL (see [Endpoint]) and an injectable
/// `URLSession` so tests can stub responses via `URLProtocol`.
///
/// The client returns the same `GoguenRegistryEntry` and `Attested<P>` types the
/// rest of the library uses, so a fetched entry can be passed directly to
/// `validate(options:)` and the well-known property accessors.
///
/// A server is not trusted: redirects to another scheme, host or port are not
/// followed, and an oversized answer, or one about another subject, throws.
/// Only `validate(options:)` shows whether an entry was signed under its policy.
public struct RegistryClient: Sendable {
    public let baseURL: URL
    public let session: URLSession
    /// The largest answer accepted, in bytes once decompressed.
    ///
    /// An answer about one subject is held to twice ``RegistryFile/maxBytes``, and
    /// a batch to that for each subject, or to this if it is less.
    public let maxResponseBytes: Int

    /// Room for the largest entry a registry file can hold, however the server
    /// spaces and escapes its JSON.
    static let maxEntryBytes = 2 * RegistryFile.maxBytes

    /// The most of an unsuccessful answer's body that an error keeps.
    static let maxErrorBodyBytes = 4_096

    public init(
        baseURL: URL = Endpoint.mainnet,
        session: URLSession = .shared,
        maxResponseBytes: Int = 64 * 1_024 * 1_024
    ) {
        self.baseURL = baseURL
        self.session = session
        self.maxResponseBytes = maxResponseBytes
    }

    /// `GET /metadata/{subject}` — fetch a single entry.
    ///
    /// Returns `nil` if the server responds with `404` or an empty body (the
    /// registry's "no data found" convention). An entry for any other subject
    /// throws ``ClientError/decoding(underlying:)``.
    public func fetchEntry(subject: Subject) async throws -> GoguenRegistryEntry? {
        let url = baseURL
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)

        guard let body = try await load(URLRequest(url: url)) else { return nil }
        let entry = try decode(GoguenRegistryEntry.self, from: body)
        guard entry.subject == subject else {
            throw ClientError.decoding(
                underlying: "asked for subject \(subject.value), got \(entry.subject?.value ?? "none")")
        }
        return entry
    }

    /// `GET /metadata/{subject}/properties/{property}` — fetch a single attested
    /// property. Returns `nil` if the server doesn't have that property for the subject.
    ///
    /// Usage:
    /// ```swift
    /// let name: Attested<WellKnown.Name>? = try await client.fetchProperty(
    ///     WellKnown.Name.self, for: subject)
    /// ```
    ///
    /// - Warning: The answer holds no policy, so it cannot show that its signatures
    ///   are by the token's issuer. Use ``fetchEntry(subject:)`` and validate the
    ///   entry when that matters.
    public func fetchProperty<P: WellKnownProperty>(
        _ type: P.Type,
        for subject: Subject
    ) async throws -> Attested<P>? {
        let url = baseURL
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
            .appendingPathComponent("properties")
            .appendingPathComponent(P.propertyName.name)

        guard let body = try await load(URLRequest(url: url)) else { return nil }
        return try decode(Attested<P>.self, from: body)
    }

    /// `POST /metadata/query` — batch fetch. `properties` optionally narrows the
    /// response to a subset of attested fields per subject. Subjects the registry
    /// does not know are left out.
    ///
    /// Throws if any one entry in the answer is unusable. To keep the others, use
    /// ``batchQueryResults(subjects:properties:)``.
    public func batchQuery(
        subjects: [Subject],
        properties: [String]? = nil
    ) async throws -> [GoguenRegistryEntry] {
        let results = try await batchQueryResults(subjects: subjects, properties: properties)
        if let failure = results.failures.first { throw failure.error }
        return results.entries
    }

    /// `POST /metadata/query` — batch fetch that keeps the good entries when
    /// others in the answer are unusable, and says which those are.
    ///
    /// An entry fails when it breaks the rules for its fields, when it is for a
    /// subject that was not asked for, or when it repeats a subject. Subjects the
    /// registry does not know are in neither list. An entry narrowed by
    /// `properties` holds its policy only if `"policy"` is among them, and without
    /// one it does not validate.
    ///
    /// - Throws: ``ClientError`` when the answer as a whole is unusable, which
    ///   includes a `404`: the endpoint answers unknown subjects with an empty list.
    public func batchQueryResults(
        subjects: [Subject],
        properties: [String]? = nil
    ) async throws -> BatchQueryResults {
        let url = baseURL
            .appendingPathComponent("metadata")
            .appendingPathComponent("query")

        var awaited: Set<Subject> = []
        let unique = subjects.filter { awaited.insert($0).inserted }
        let payload = BatchQueryRequest(subjects: unique, properties: properties)
        let encoded = try JSONEncoder().encode(payload)

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = encoded

        guard let body = try await load(request, entries: unique.count, notFoundIsEmpty: false) else {
            return BatchQueryResults()
        }
        var results = BatchQueryResults()
        for element in try decode(BatchQueryElements.self, from: body).subjects {
            switch element.entry {
            case .failure(let error):
                results.failures.append(BatchQueryFailure(
                    subject: element.subject, error: .decoding(underlying: String(describing: error))))
            case .success(let entry):
                if let subject = entry.subject, awaited.remove(subject) != nil {
                    results.entries.append(entry)
                } else {
                    results.failures.append(BatchQueryFailure(
                        subject: entry.subject,
                        error: .decoding(
                            underlying: "got an entry that was not asked for, or a second one, for subject \(entry.subject?.value ?? "none")")))
                }
            }
        }
        return results
    }

    // MARK: - Internal

    /// The body of the answer to `request`, or nil when the answer is that there is no data.
    private func load(
        _ request: URLRequest,
        entries: Int = 1,
        notFoundIsEmpty: Bool = true
    ) async throws -> Data? {
        let limit = min(max(entries, 1) * Self.maxEntryBytes, maxResponseBytes)
        let (body, response) = try await ResponseCollector.load(request, session: session, limit: limit)
        guard let http = response as? HTTPURLResponse else {
            throw ClientError.nonJSONResponse(body: Data(body.prefix(Self.maxErrorBodyBytes)))
        }
        switch http.statusCode {
        case 200..<300:
            // Looked at as bytes: a body that is not UTF-8 is malformed, not empty.
            let isBlank = body.allSatisfy { [0x20, 0x09, 0x0A, 0x0D].contains($0) }
            return isBlank ? nil : body
        case 404 where notFoundIsEmpty:
            return nil
        default:
            throw ClientError.httpStatus(
                code: http.statusCode, body: Data(body.prefix(Self.maxErrorBodyBytes)))
        }
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw ClientError.decoding(underlying: String(describing: error))
        }
    }
}
