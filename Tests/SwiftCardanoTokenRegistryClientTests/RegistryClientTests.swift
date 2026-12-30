import Testing
import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import SwiftCardanoTokenRegistry
@testable import SwiftCardanoTokenRegistryClient

@Suite("RegistryClient", .serialized)
struct RegistryClientTests {

    private func client(baseURL: URL = Endpoint.mainnet) -> RegistryClient {
        RegistryClient(baseURL: baseURL, session: MockURLProtocol.session())
    }

    @Test func fetchEntryDecodesSuccessfulResponse() async throws {
        MockURLProtocol.reset()
        let subject = Fixtures.aliceSubject
        let url = Endpoint.mainnet
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
        MockURLProtocol.setResponse(.ok(Data(Fixtures.aliceEntryJSON.utf8)), for: url)

        let entry = try await client().fetchEntry(subject: subject)
        #expect(entry?.subject == subject)
        #expect(entry?.name?.value.value == "ギル")
    }

    @Test func fetchEntryReturnsNilOnEmptyBody() async throws {
        MockURLProtocol.reset()
        let subject = Fixtures.aliceSubject
        let url = Endpoint.mainnet
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
        MockURLProtocol.setResponse(.ok(Data()), for: url)

        let entry = try await client().fetchEntry(subject: subject)
        #expect(entry == nil)
    }

    @Test func fetchEntryReturnsNilOn404() async throws {
        MockURLProtocol.reset()
        let subject = Fixtures.aliceSubject
        let url = Endpoint.mainnet
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
        MockURLProtocol.setResponse(.status(404, Data()), for: url)

        let entry = try await client().fetchEntry(subject: subject)
        #expect(entry == nil)
    }

    @Test func fetchEntryThrowsOnServerError() async throws {
        MockURLProtocol.reset()
        let subject = Fixtures.aliceSubject
        let url = Endpoint.mainnet
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
        MockURLProtocol.setResponse(.status(500, Data()), for: url)

        await #expect(throws: ClientError.self) {
            _ = try await self.client().fetchEntry(subject: subject)
        }
    }

    @Test func fetchEntryThrowsDecodingOnMalformedJSON() async throws {
        MockURLProtocol.reset()
        let subject = Fixtures.aliceSubject
        let url = Endpoint.mainnet
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
        MockURLProtocol.setResponse(.ok(Data("not json".utf8)), for: url)

        await #expect(throws: ClientError.self) {
            _ = try await self.client().fetchEntry(subject: subject)
        }
    }

    @Test func fetchPropertyDecodesTypedAttested() async throws {
        MockURLProtocol.reset()
        let subject = Fixtures.aliceSubject
        let url = Endpoint.mainnet
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
            .appendingPathComponent("properties")
            .appendingPathComponent("name")
        let body = #"""
        { "value": "ADA Coin", "sequenceNumber": 3, "signatures": [] }
        """#
        MockURLProtocol.setResponse(.ok(Data(body.utf8)), for: url)

        let name: Attested<WellKnown.Name>? = try await client().fetchProperty(
            WellKnown.Name.self, for: subject)
        #expect(name?.value.value == "ADA Coin")
        #expect(name?.sequenceNumber == SequenceNumber(3))
    }

    @Test func fetchPropertyURLUsesPropertyName() async throws {
        MockURLProtocol.reset()
        let subject = Fixtures.aliceSubject
        let url = Endpoint.mainnet
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
            .appendingPathComponent("properties")
            .appendingPathComponent("ticker")
        MockURLProtocol.setResponse(.ok(Data(
            #"{"value":"ADA","sequenceNumber":0,"signatures":[]}"#.utf8)), for: url)

        let ticker: Attested<WellKnown.Ticker>? = try await client().fetchProperty(
            WellKnown.Ticker.self, for: subject)
        #expect(ticker?.value.value == "ADA")
    }

    @Test func batchQueryPostsExpectedBody() async throws {
        MockURLProtocol.reset()
        let url = Endpoint.mainnet
            .appendingPathComponent("metadata")
            .appendingPathComponent("query")
        let responseBody = #"""
        { "subjects": [
            \#(Fixtures.aliceEntryJSON)
        ] }
        """#
        MockURLProtocol.setResponse(.ok(Data(responseBody.utf8)), for: url)

        let entries = try await client().batchQuery(
            subjects: [Fixtures.aliceSubject],
            properties: ["name"]
        )
        #expect(entries.count == 1)
        #expect(entries[0].name?.value.value == "ギル")

        // Verify it was a POST with JSON content-type.
        let captured = MockURLProtocol.captured().first
        #expect(captured?.httpMethod == "POST")
        #expect(captured?.value(forHTTPHeaderField: "Content-Type") == "application/json")
    }

    @Test func batchQueryReturnsEmptyOnEmptyResponse() async throws {
        MockURLProtocol.reset()
        let url = Endpoint.mainnet
            .appendingPathComponent("metadata")
            .appendingPathComponent("query")
        MockURLProtocol.setResponse(.ok(Data()), for: url)

        let entries = try await client().batchQuery(subjects: [Fixtures.aliceSubject])
        #expect(entries.isEmpty)
    }

    @Test func baseURLIsConfigurable() async throws {
        MockURLProtocol.reset()
        let custom = URL(string: "https://custom.example.com")!
        let subject = Fixtures.aliceSubject
        let expectedURL = custom
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
        MockURLProtocol.setResponse(.ok(Data(Fixtures.aliceEntryJSON.utf8)), for: expectedURL)

        let entry = try await client(baseURL: custom).fetchEntry(subject: subject)
        #expect(entry?.subject == subject)

        let captured = MockURLProtocol.captured().first
        #expect(captured?.url?.host == "custom.example.com")
    }

    // MARK: - Untrusted answers

    private let entryURL = Endpoint.mainnet
        .appendingPathComponent("metadata").appendingPathComponent(Fixtures.aliceSubject.value)
    private let batchURL = Endpoint.mainnet
        .appendingPathComponent("metadata").appendingPathComponent("query")
    private let otherSubject = try! Subject(String(repeating: "a", count: 56))

    private func respond(_ response: MockURLProtocol.Response, for url: URL) {
        MockURLProtocol.reset()
        MockURLProtocol.setResponse(response, for: url)
    }

    private func batch(_ entries: String...) -> MockURLProtocol.Response {
        .ok(Data("{\"subjects\":[\(entries.joined(separator: ","))]}".utf8))
    }

    @Test func fetchEntryRejectsAnotherSubject() async throws {
        let url = Endpoint.mainnet.appendingPathComponent("metadata").appendingPathComponent(otherSubject.value)
        for body in [Fixtures.aliceEntryJSON, #"{"name":{"value":"x","sequenceNumber":0,"signatures":[]}}"#] {
            respond(.ok(Data(body.utf8)), for: url)
            let error = await #expect(throws: ClientError.self) {
                _ = try await self.client().fetchEntry(subject: self.otherSubject)
            }
            guard case .decoding = error else { Issue.record("\(String(describing: error))"); return }
        }
    }

    @Test func batchQueryKeepsGoodEntriesBesideBadOnes() async throws {
        let bad = #"{"subject":"\#(otherSubject.value)","url":{"value":"http://x.example","sequenceNumber":0,"signatures":[]}}"#
        respond(batch(bad, Fixtures.aliceEntryJSON, #"{"subject":"nonsense"}"#, "3"), for: batchURL)

        let subjects = [Fixtures.aliceSubject, otherSubject]
        let results = try await client().batchQueryResults(subjects: subjects)
        #expect(results.entries.map(\.subject) == [Fixtures.aliceSubject])
        #expect(results.failures.map(\.subject) == [otherSubject, nil, nil])

        await #expect(throws: ClientError.self) { _ = try await self.client().batchQuery(subjects: subjects) }
    }

    @Test func batchQueryRejectsUnrequestedAndRepeatedSubjects() async throws {
        respond(batch(Fixtures.aliceEntryJSON, Fixtures.aliceEntryJSON), for: batchURL)
        let repeated = try await client().batchQueryResults(subjects: [Fixtures.aliceSubject])
        #expect(repeated.entries.count == 1)
        #expect(repeated.failures.map(\.subject) == [Fixtures.aliceSubject])

        respond(batch(Fixtures.aliceEntryJSON), for: batchURL)
        let unrequested = try await client().batchQueryResults(subjects: [otherSubject])
        #expect(unrequested.entries.isEmpty)
        #expect(unrequested.failures.map(\.subject) == [Fixtures.aliceSubject])
        await #expect(throws: ClientError.self) {
            _ = try await self.client().batchQuery(subjects: [self.otherSubject])
        }
    }

    @Test func batchQueryAcceptsASubjectAskedForTwice() async throws {
        respond(batch(Fixtures.aliceEntryJSON), for: batchURL)
        let entries = try await client().batchQuery(subjects: [Fixtures.aliceSubject, Fixtures.aliceSubject])
        #expect(entries.count == 1)
    }

    @Test func batchQueryThrowsOn404() async throws {
        respond(.status(404, Data("<html>".utf8)), for: batchURL)
        await #expect(throws: ClientError.httpStatus(code: 404, body: nil)) {
            _ = try await self.client().batchQuery(subjects: [Fixtures.aliceSubject])
        }
    }

    @Test func invalidUTF8IsMalformedNotMissing() async throws {
        let body = Data(#"{"subject":""#.utf8) + Data([0xFF, 0xFE]) + Data("\"}".utf8)
        MockURLProtocol.reset()
        for url in [entryURL, batchURL] { MockURLProtocol.setResponse(.ok(body), for: url) }
        await #expect(throws: ClientError.self) {
            _ = try await self.client().fetchEntry(subject: Fixtures.aliceSubject)
        }
        await #expect(throws: ClientError.self) {
            _ = try await self.client().batchQuery(subjects: [Fixtures.aliceSubject])
        }
    }

    @Test func whitespaceBodyMeansNoData() async throws {
        respond(.ok(Data(" \r\n\t".utf8)), for: entryURL)
        #expect(try await client().fetchEntry(subject: Fixtures.aliceSubject) == nil)
    }

    // On Linux, Foundation cannot pass a redirect from a custom URLProtocol to its session.
    #if !canImport(FoundationNetworking)
    @Test(arguments: [
        "http://tokens.cardano.org/x", "https://evil.example/x", "https://tokens.cardano.org:8443/x",
    ])
    func refusesRedirectToAnotherServer(_ target: String) async throws {
        let target = try #require(URL(string: target))
        respond(.redirect(to: target), for: entryURL)
        MockURLProtocol.setResponse(.ok(Data(Fixtures.aliceEntryJSON.utf8)), for: target)
        await #expect(throws: ClientError.httpStatus(code: 302, body: nil)) {
            _ = try await self.client().fetchEntry(subject: Fixtures.aliceSubject)
        }
        #expect(MockURLProtocol.captured().map(\.url) == [entryURL])
    }

    @Test func followsRedirectOnTheSameServer() async throws {
        let target = try #require(URL(string: "https://TOKENS.cardano.org:443/v1/x"))
        respond(.redirect(to: target), for: entryURL)
        MockURLProtocol.setResponse(.ok(Data(Fixtures.aliceEntryJSON.utf8)), for: target)
        #expect(try await client().fetchEntry(subject: Fixtures.aliceSubject)?.subject == Fixtures.aliceSubject)
    }
    #endif

    @Test func rejectsOversizedAnswer() async throws {
        let padding = Data(repeating: 0x20, count: RegistryClient.maxEntryBytes - Fixtures.aliceEntryJSON.utf8.count)
        let largest = Data(Fixtures.aliceEntryJSON.utf8) + padding
        respond(.ok(largest), for: entryURL)
        #expect(try await client().fetchEntry(subject: Fixtures.aliceSubject) != nil)

        for response in [MockURLProtocol.Response.ok(largest + [0x20]), .status(500, largest + [0x20])] {
            respond(response, for: entryURL)
            let error = await #expect(throws: ClientError.self) {
                _ = try await self.client().fetchEntry(subject: Fixtures.aliceSubject)
            }
            #expect(error == .decoding(underlying: "the response is larger than \(RegistryClient.maxEntryBytes) bytes"))
        }
    }

    @Test func batchLimitGrowsWithSubjectsUpToTheMaximum() async throws {
        let body = Data(#"{"subjects":[]}"#.utf8) + Data(repeating: 0x20, count: RegistryClient.maxEntryBytes)
        respond(.ok(body), for: batchURL)
        await #expect(throws: ClientError.self) {
            _ = try await self.client().batchQuery(subjects: [Fixtures.aliceSubject])
        }
        let both = [Fixtures.aliceSubject, otherSubject]
        #expect(try await client().batchQuery(subjects: both).isEmpty)

        let small = RegistryClient(session: MockURLProtocol.session(), maxResponseBytes: 1_000)
        await #expect(throws: ClientError.self) { _ = try await small.batchQuery(subjects: both) }
    }

    @Test func errorKeepsOnlyTheStartOfTheBody() async throws {
        respond(.status(500, Data(repeating: 0x41, count: 100_000)), for: entryURL)
        let error = await #expect(throws: ClientError.self) {
            _ = try await self.client().fetchEntry(subject: Fixtures.aliceSubject)
        }
        guard case .httpStatus(500, let body) = error else { Issue.record("\(String(describing: error))"); return }
        #expect(body == Data(repeating: 0x41, count: RegistryClient.maxErrorBodyBytes))
    }

    @Test func passesOnTransportErrors() async throws {
        respond(.error(URLError(.notConnectedToInternet)), for: entryURL)
        let error = await #expect(throws: URLError.self) {
            _ = try await self.client().fetchEntry(subject: Fixtures.aliceSubject)
        }
        #expect(error?.code == .notConnectedToInternet)
    }
}
