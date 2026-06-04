import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("validateEntry")
struct ValidateEntryTests {

    @Test func acceptsSignedEntryOnFinalize() throws {
        let entry = try Fixtures.aliceEntry(signed: true)
        #expect(entry.validate(options: .finalize) == [])
    }

    @Test func acceptsLenientEvenWithMissingFields() throws {
        let entry = GoguenRegistryEntry(
            subject: Fixtures.aliceSubject,
            policy: try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        )
        #expect(entry.validate(options: .lenient) == [])
    }

    @Test func rejectsMissingSubject() {
        let entry = GoguenRegistryEntry()
        let issues = entry.validate()
        #expect(issues.contains(.missingField("subject")))
    }

    @Test func rejectsMissingNameOnFinalize() throws {
        let entry = GoguenRegistryEntry(
            subject: Fixtures.aliceSubject,
            policy: try WellKnown.Policy(hex: Fixtures.alicePolicyHex),
            name: nil,
            description: Attested(value: try WellKnown.Description("Some text."))
        )
        let issues = entry.validate(options: .finalize)
        #expect(issues.contains(.missingField("name")))
    }

    @Test func rejectsMissingDescriptionOnFinalize() throws {
        let entry = GoguenRegistryEntry(
            subject: Fixtures.aliceSubject,
            policy: try WellKnown.Policy(hex: Fixtures.alicePolicyHex),
            name: Attested(value: try WellKnown.Name("Foo"))
        )
        let issues = entry.validate(options: .finalize)
        #expect(issues.contains(.missingField("description")))
    }

    @Test func flagsSubjectNotMatchingPolicyHash() throws {
        let entry = GoguenRegistryEntry(
            subject: try Subject("0000000000000000000000000000000000000000000000000000000000000000"),
            policy: try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        )
        let issues = entry.validate()
        #expect(issues.contains(where: {
            if case .policyDoesNotMatchSubject = $0 { return true } else { return false }
        }))
    }

    @Test func policyHashEqualsAliceSubject() throws {
        let policy = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        let policyId = try policy.nativeScript.scriptHash().payload.toHex
        #expect(policyId.lowercased() == Fixtures.aliceSubject.value.lowercased())
    }

    @Test func flagsBrokenSignature() throws {
        var entry = try Fixtures.aliceEntry(signed: true)
        var sig = entry.name!.signatures[0].signature
        sig[0] ^= 0x01
        entry.name!.signatures[0] = AttestationSignature(
            publicKey: entry.name!.signatures[0].publicKey,
            signature: sig
        )
        let issues = entry.validate()
        #expect(issues.contains(.attestationFailed(field: "name", signatureIndex: 0)))
    }
}


@Suite("validateUpdate")
struct ValidateUpdateTests {

    @Test func rejectsSubjectChange() throws {
        let old = try Fixtures.aliceEntry(signed: true)
        var new = old
        new.subject = try Subject("0000000000000000000000000000000000000000000000000000000000000000")
        let issues = validateUpdate(old: old, new: new)
        #expect(issues.contains(where: {
            if case .subjectMismatch = $0 { return true } else { return false }
        }))
    }

    @Test func rejectsChangedValueWithSameSequence() throws {
        let old = try Fixtures.aliceEntry(signed: false)
        var new = old
        new.name = Attested(
            value: try WellKnown.Name("DifferentName"),
            sequenceNumber: old.name!.sequenceNumber
        )
        let issues = validateUpdate(old: old, new: new)
        #expect(issues.contains(where: {
            if case .sequenceNumberDidNotIncrease(let field, _, _) = $0, field == "name" {
                return true
            }
            return false
        }))
    }

    @Test func acceptsChangedValueWithIncrementedSequence() throws {
        let old = try Fixtures.aliceEntry(signed: true)
        var new = old
        var resigned = Attested(
            value: try WellKnown.Name("DifferentName"),
            sequenceNumber: SequenceNumber(old.name!.sequenceNumber.value + 1)
        )
        try resigned.sign(subject: Fixtures.aliceSubject, with: Fixtures.aliceSigningKey())
        new.name = resigned
        let issues = validateUpdate(old: old, new: new, options: .finalize)
        let sequenceIssues = issues.filter {
            if case .sequenceNumberDidNotIncrease = $0 { return true } else { return false }
        }
        #expect(sequenceIssues.isEmpty)
    }

    @Test func ignoresSequenceForAddedField() throws {
        let old = try Fixtures.aliceEntry(signed: true)
        var new = old
        var ticker = Attested(value: try WellKnown.Ticker("GIL"))
        try ticker.sign(subject: Fixtures.aliceSubject, with: Fixtures.aliceSigningKey())
        new.ticker = ticker
        let issues = validateUpdate(old: old, new: new, options: .finalize)
        #expect(issues == [])
    }

    @Test func ignoresSequenceForRemovedField() throws {
        var old = try Fixtures.aliceEntry(signed: true)
        var ticker = Attested(value: try WellKnown.Ticker("GIL"))
        try ticker.sign(subject: Fixtures.aliceSubject, with: Fixtures.aliceSigningKey())
        old.ticker = ticker
        var new = old
        new.ticker = nil
        let issues = validateUpdate(old: old, new: new, options: .finalize)
        #expect(issues == [])
    }
}
