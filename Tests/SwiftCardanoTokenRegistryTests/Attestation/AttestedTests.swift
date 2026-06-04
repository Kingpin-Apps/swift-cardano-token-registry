import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

@Suite("Attested")
struct AttestedTests {

    @Test func defaultsToEmptySignaturesAndZeroSequence() throws {
        let a = Attested(value: try WellKnown.Name("foo"))
        #expect(a.signatures.isEmpty)
        #expect(a.sequenceNumber == SequenceNumber(0))
    }

    @Test func explicitInit() throws {
        let a = Attested(
            value: try WellKnown.Name("foo"),
            sequenceNumber: 3,
            signatures: []
        )
        #expect(a.sequenceNumber == SequenceNumber(3))
    }

    @Test func encodesValueSequenceAndSignaturesKeys() throws {
        let a = Attested(value: try WellKnown.Name("foo"), sequenceNumber: 2)
        let data = try JSONEncoder().encode(a)
        let s = String(data: data, encoding: .utf8) ?? ""
        #expect(s.contains("\"value\":\"foo\""))
        #expect(s.contains("\"sequenceNumber\":2"))
        #expect(s.contains("\"signatures\":[]"))
    }

    @Test func roundTrip() throws {
        let original = Attested(value: try WellKnown.Name("foo"), sequenceNumber: 5)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Attested<WellKnown.Name>.self, from: data)
        #expect(decoded == original)
    }

    @Test func hashesForSubjectMatchesDirectComposition() throws {
        let subject = Subject(unchecked: "foo")
        let a = Attested(value: try WellKnown.Name("bar"), sequenceNumber: 9)
        let viaAttested = try a.hashes(subject: subject)
        let viaDirect = try HashesForAttestation.make(
            subject: subject,
            property: a.value,
            sequenceNumber: a.sequenceNumber
        )
        #expect(viaAttested == viaDirect)
    }
}
