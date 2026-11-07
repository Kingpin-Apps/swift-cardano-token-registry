import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("Signing extensions")
struct SigningTests {

    @Test func regularKeyProducesValidAttestation() throws {
        let hashes = try HashesForAttestation.make(
            subject: Fixtures.caroleSubject,
            property: try WellKnown.Name("CaroleCoin"),
            sequenceNumber: 0
        )
        let key = Fixtures.caroleSigningKey()
        let sig = try key.makeAttestationSignature(for: hashes)

        #expect(sig.publicKey.count == 32)
        #expect(sig.signature.count == 64)
        #expect(sig.verify(against: hashes))
    }

    @Test func extendedKeyProducesValidAttestation() throws {
        let hashes = try HashesForAttestation.make(
            subject: Fixtures.aliceSubject,
            property: try WellKnown.Name("AliceToken"),
            sequenceNumber: 0
        )
        let key = try Fixtures.aliceSigningKey()
        let sig = try key.makeAttestationSignature(for: hashes)

        #expect(sig.publicKey.count == 32)
        #expect(sig.signature.count == 64)
        #expect(sig.verify(against: hashes))
    }

    @Test func extendedKeyDerivesPublicKeyFromPayloadBytes64to96() throws {
        // The 32-byte Ed25519 pubkey embedded in the BIP32-Ed25519 payload at bytes 64..96
        // is what attestations expose.
        let key = try Fixtures.aliceSigningKey()
        let expected = key.payload[64..<96]
        let hashes = try HashesForAttestation.make(
            subject: Fixtures.aliceSubject,
            property: try WellKnown.Name("x"),
            sequenceNumber: 0
        )
        let sig = try key.makeAttestationSignature(for: hashes)
        #expect(sig.publicKey == Data(expected))
    }

    @Test func attestedSignAppendsSignature() throws {
        var a = Attested(value: try WellKnown.Name("foo"))
        try a.sign(subject: Fixtures.caroleSubject, with: Fixtures.caroleSigningKey())
        #expect(a.signatures.count == 1)
        try a.sign(subject: Fixtures.caroleSubject, with: Fixtures.caroleSigningKey())
        #expect(a.signatures.count == 2)
    }
}
