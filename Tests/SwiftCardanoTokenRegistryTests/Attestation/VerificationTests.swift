import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("Verification")
struct VerificationTests {

    @Test func verifyTrueOnValidSignature() throws {
        var a = Attested(value: try WellKnown.Name("CaroleCoin"))
        try a.sign(subject: Fixtures.caroleSubject, with: Fixtures.caroleSigningKey())
        let invalids = try a.verify(subject: Fixtures.caroleSubject)
        #expect(invalids.isEmpty)
    }

    @Test func verifyFalseOnSubjectMismatch() throws {
        var a = Attested(value: try WellKnown.Name("CaroleCoin"))
        try a.sign(subject: Fixtures.caroleSubject, with: Fixtures.caroleSigningKey())
        let invalids = try a.verify(subject: Fixtures.aliceSubject)
        #expect(invalids.count == 1)
    }

    @Test func verifyFalseOnTamperedSignature() throws {
        var a = Attested(value: try WellKnown.Name("CaroleCoin"))
        try a.sign(subject: Fixtures.caroleSubject, with: Fixtures.caroleSigningKey())

        var tampered = a.signatures[0].signature
        tampered[0] ^= 0x01
        a.signatures[0] = AttestationSignature(
            publicKey: a.signatures[0].publicKey,
            signature: tampered
        )

        let invalids = try a.verify(subject: Fixtures.caroleSubject)
        #expect(invalids.count == 1)
    }

    @Test func verifyFalseOnWrongPublicKey() throws {
        var a = Attested(value: try WellKnown.Name("CaroleCoin"))
        try a.sign(subject: Fixtures.caroleSubject, with: Fixtures.caroleSigningKey())

        a.signatures[0] = AttestationSignature(
            publicKey: Data(repeating: 0xFF, count: 32),
            signature: a.signatures[0].signature
        )

        let invalids = try a.verify(subject: Fixtures.caroleSubject)
        #expect(invalids.count == 1)
    }

    @Test func verifyReportsAllBadSignatures() throws {
        var a = Attested(value: try WellKnown.Name("CaroleCoin"))
        try a.sign(subject: Fixtures.caroleSubject, with: Fixtures.caroleSigningKey())
        try a.sign(subject: Fixtures.caroleSubject, with: Fixtures.caroleSigningKey())

        // Break both signatures.
        for i in 0..<a.signatures.count {
            var bad = a.signatures[i].signature
            bad[0] ^= 0xFF
            a.signatures[i] = AttestationSignature(
                publicKey: a.signatures[i].publicKey,
                signature: bad
            )
        }

        let invalids = try a.verify(subject: Fixtures.caroleSubject)
        #expect(invalids.count == 2)
    }
}
