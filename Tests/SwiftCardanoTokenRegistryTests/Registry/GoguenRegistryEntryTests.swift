import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("GoguenRegistryEntry")
struct GoguenRegistryEntryTests {

    @Test func defaultsAllFieldsToNil() {
        let e = GoguenRegistryEntry()
        #expect(e.subject == nil)
        #expect(e.policy == nil)
        #expect(e.name == nil)
        #expect(e.description == nil)
        #expect(e.ticker == nil)
        #expect(e.url == nil)
        #expect(e.logo == nil)
        #expect(e.decimals == nil)
    }

    @Test func encodeOmitsAbsentFields() throws {
        let entry = GoguenRegistryEntry(
            subject: Fixtures.aliceSubject,
            name: Attested(value: try WellKnown.Name("ギル"))
        )
        let data = try JSONEncoder().encode(entry)
        let json = String(data: data, encoding: .utf8) ?? ""
        #expect(!json.contains("\"ticker\""))
        #expect(!json.contains("\"url\""))
        #expect(!json.contains("\"logo\""))
        #expect(!json.contains("\"decimals\""))
        #expect(!json.contains("\"policy\""))
        #expect(!json.contains("\"description\""))
        #expect(json.contains("\"subject\""))
        #expect(json.contains("\"name\""))
    }

    @Test func decodeAcceptsAbsentFields() throws {
        let hex = "19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0"
        let data = "{\"subject\":\"\(hex)\"}".data(using: .utf8)!
        let decoded = try JSONDecoder().decode(GoguenRegistryEntry.self, from: data)
        #expect(decoded.subject == (try Subject(hex)))
        #expect(decoded.name == nil)
    }

    @Test func fullRoundTrip() throws {
        let entry = try Fixtures.aliceEntry(signed: true)
        let data = try JSONEncoder().encode(entry)
        let decoded = try JSONDecoder().decode(GoguenRegistryEntry.self, from: data)

        #expect(decoded.subject == entry.subject)
        #expect(decoded.policy == entry.policy)
        #expect(decoded.name?.value == entry.name?.value)
        #expect(decoded.name?.signatures.count == entry.name?.signatures.count)
        #expect(decoded.description?.value == entry.description?.value)
    }
}
