import Testing
import Foundation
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

    @Test func fetchEntryThrowsNotFoundOn404() async throws {
        MockURLProtocol.reset()
        let subject = Fixtures.aliceSubject
        let url = Endpoint.mainnet
            .appendingPathComponent("metadata")
            .appendingPathComponent(subject.value)
        MockURLProtocol.setResponse(.status(404, Data()), for: url)

        await #expect(throws: ClientError.notFound(subject: subject.value)) {
            _ = try await self.client().fetchEntry(subject: subject)
        }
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
}
