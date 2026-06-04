import Foundation
import SwiftCardanoTokenRegistry

/// Read-only client for the Cardano Token Registry's `metadata-server` HTTP API.
///
/// Construct with a network-specific base URL (see [Endpoint]) and an injectable
/// `URLSession` so tests can stub responses via `URLProtocol`.
///
/// The client returns the same `GoguenRegistryEntry` and `Attested<P>` types the
/// rest of the library uses, so a fetched entry can be passed directly to
/// `validate(options:)` and the well-known property accessors.
public struct RegistryClient: Sendable {
    public let baseURL: URL
    public let session: URLSession

    public init(baseURL: URL = Endpoint.mainnet, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
    }

    /// `GET /metadata/{subject}` — fetch a single entry.
    ///
    /// Returns `nil` if the server responds with `404` or an empty body (the
    /// registry's "no data found" convention).
    public func fetchEntry(subject: Subject) async throws -> GoguenRegistryEntry? {
        let url = baseURL
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)

        let (data, response) = try await session.data(from: url)
        switch try classify(response: response, body: data, subject: subject.value) {
        case .empty: return nil
        case .ok(let body):
            return try decode(GoguenRegistryEntry.self, from: body)
        }
    }

    /// `GET /metadata/{subject}/properties/{property}` — fetch a single attested
    /// property. Returns `nil` if the server doesn't have that property for the subject.
    ///
    /// Usage:
    /// ```swift
    /// let name: Attested<WellKnown.Name>? = try await client.fetchProperty(
    ///     WellKnown.Name.self, for: subject)
    /// ```
    public func fetchProperty<P: WellKnownProperty>(
        _ type: P.Type,
        for subject: Subject
    ) async throws -> Attested<P>? {
        let url = baseURL
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
            .appendingPathComponent("properties")
            .appendingPathComponent(P.propertyName.name)

        let (data, response) = try await session.data(from: url)
        switch try classify(response: response, body: data, subject: subject.value) {
        case .empty: return nil
        case .ok(let body):
            return try decode(Attested<P>.self, from: body)
        }
    }

    /// `POST /metadata/query` — batch fetch. `properties` optionally narrows the
    /// response to a subset of attested fields per subject.
    public func batchQuery(
        subjects: [Subject],
        properties: [String]? = nil
    ) async throws -> [GoguenRegistryEntry] {
        let url = baseURL
            .appendingPathComponent("metadata")
            .appendingPathComponent("query")

        let payload = BatchQueryRequest(subjects: subjects, properties: properties)
        let encoded = try JSONEncoder().encode(payload)

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.httpBody = encoded

        let (data, response) = try await session.data(for: request)
        switch try classify(response: response, body: data, subject: nil) {
        case .empty: return []
        case .ok(let body):
            return try decode(BatchQueryResponse.self, from: body).subjects
        }
    }

    // MARK: - Internal

    private enum Classified {
        case ok(Data)
        case empty
    }

    private func classify(
        response: URLResponse,
        body: Data,
        subject: String?
    ) throws -> Classified {
        guard let http = response as? HTTPURLResponse else {
            throw ClientError.nonJSONResponse(body: body)
        }
        switch http.statusCode {
        case 200..<300:
            let trimmed = String(data: body, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed?.isEmpty ?? true { return .empty }
            return .ok(body)
        case 404:
            if let subject = subject {
                throw ClientError.notFound(subject: subject)
            }
            return .empty
        default:
            throw ClientError.httpStatus(code: http.statusCode, body: body)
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
