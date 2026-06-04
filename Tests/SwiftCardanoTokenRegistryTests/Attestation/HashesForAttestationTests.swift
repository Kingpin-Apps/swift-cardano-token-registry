import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

@Suite("HashesForAttestation")
struct HashesForAttestationTests {

    @Test func digestComposesFourHashes() throws {
        // Each component is a 32-byte hash; the digest is blake2b256(concat).
        let s = Data(repeating: 0xAA, count: 32)
        let p = Data(repeating: 0xBB, count: 32)
        let v = Data(repeating: 0xCC, count: 32)
        let n = Data(repeating: 0xDD, count: 32)
        let h = HashesForAttestation(subject: s, property: p, value: v, sequenceNumber: n)

        let expected = try blake2b256(s + p + v + n)
        #expect(try h.digest() == expected)
    }

    @Test func digestIs32Bytes() throws {
        let s = Data(repeating: 0x00, count: 32)
        let h = HashesForAttestation(subject: s, property: s, value: s, sequenceNumber: s)
        #expect(try h.digest().count == 32)
    }

    @Test func makeProducesExpectedComponents() throws {
        let subject = Subject(unchecked: "foo")
        let name = try WellKnown.Name("bar")
        let seq = SequenceNumber(7)

        let h = try HashesForAttestation.make(subject: subject, property: name, sequenceNumber: seq)

        let subjectHash = try subject.cborHash()
        let propertyHash = try WellKnown.Name.propertyName.cborHash()
        let valueHash = try name.valueHash()
        let seqHash = try seq.cborHash()

        #expect(h.subject == subjectHash)
        #expect(h.property == propertyHash)
        #expect(h.value == valueHash)
        #expect(h.sequenceNumber == seqHash)
    }

    @Test func swappingAnyComponentChangesDigest() throws {
        let zero = Data(repeating: 0x00, count: 32)
        let one = Data(repeating: 0x01, count: 32)
        let base = HashesForAttestation(subject: zero, property: zero, value: zero, sequenceNumber: zero)
        let s = HashesForAttestation(subject: one, property: zero, value: zero, sequenceNumber: zero)
        let p = HashesForAttestation(subject: zero, property: one, value: zero, sequenceNumber: zero)
        let v = HashesForAttestation(subject: zero, property: zero, value: one, sequenceNumber: zero)
        let n = HashesForAttestation(subject: zero, property: zero, value: zero, sequenceNumber: one)

        let d = try base.digest()
        #expect(try s.digest() != d)
        #expect(try p.digest() != d)
        #expect(try v.digest() != d)
        #expect(try n.digest() != d)
    }
}
