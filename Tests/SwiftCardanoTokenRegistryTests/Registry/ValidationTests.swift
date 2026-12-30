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

    @Test(arguments: [EntryValidationOptions.lenient, .finalize])
    func flagsMissingPolicy(_ options: EntryValidationOptions) throws {
        var entry = try Fixtures.aliceEntry(signed: false)
        entry.policy = nil
        #expect(entry.validate(options: options) == [.missingPolicy])
        entry.subject = nil
        #expect(entry.validate(options: options) == [.missingPolicy, .missingField("subject")])
    }

    @Test func missingPolicyCanBeAllowed() throws {
        var entry = try Fixtures.aliceEntry(signed: true)
        entry.policy = nil
        let options = EntryValidationOptions(requireMinimumFields: true, allowMissingPolicy: true)
        #expect(entry.validate(options: options) == [])
        // Signatures that are there must still verify.
        entry.name?.sequenceNumber = 1
        #expect(entry.validate(options: options) == [.attestationFailed(field: "name", signatureIndex: 0)])
    }

    @Test func flagsUnsignedFieldUnderPolicy() throws {
        var entry = try Fixtures.aliceEntry(signed: true)
        entry.name?.signatures = []
        #expect(entry.validate() == [.policyEvaluationFailed(field: "name")])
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

    @Test func flagsRemovedPolicyWhateverTheOptions() throws {
        let old = try Fixtures.aliceEntry(signed: true)
        let new = GoguenRegistryEntry(
            subject: Fixtures.aliceSubject,
            name: Attested(value: try WellKnown.Name("Hijacked"), sequenceNumber: 1),
            description: Attested(value: try WellKnown.Description("x"), sequenceNumber: 1)
        )
        #expect(validateUpdate(old: old, new: new) == [.policyRemoved, .missingPolicy])
        let options = EntryValidationOptions(allowMissingPolicy: true)
        #expect(validateUpdate(old: old, new: new, options: options) == [.policyRemoved])
        #expect(validateUpdate(old: new, new: new, options: options) == [])
    }

    @Test func requiresNewSequenceForDifferentUnicodeForm() throws {
        func entry(_ name: String, _ sequence: SequenceNumber) throws -> GoguenRegistryEntry {
            var entry = try Fixtures.aliceEntry(signed: true)
            entry.name = Attested(value: try WellKnown.Name(name), sequenceNumber: sequence)
            try entry.name?.sign(subject: Fixtures.aliceSubject, with: Fixtures.aliceSigningKey())
            return entry
        }
        let composed = try entry("Caf\u{e9}", 0)
        #expect(validateUpdate(old: composed, new: try entry("Cafe\u{301}", 0))
            == [.sequenceNumberDidNotIncrease(field: "name", old: 0, new: 0)])
        #expect(validateUpdate(old: composed, new: try entry("Cafe\u{301}", 1)) == [])
        #expect(validateUpdate(old: composed, new: composed) == [])
    }

    @Test func rejectsLowerSequenceForUnchangedValue() throws {
        var old = try Fixtures.aliceEntry(signed: false)
        old.name?.sequenceNumber = 9
        try old.name?.sign(subject: Fixtures.aliceSubject, with: Fixtures.aliceSigningKey())
        var new = old
        new.name?.sequenceNumber = 1
        let issue = ValidationIssue.sequenceNumberDidNotIncrease(field: "name", old: 9, new: 1)
        #expect(validateUpdate(old: old, new: new).contains(issue))
        #expect(!validateUpdate(old: old, new: old).contains(where: { if case .sequenceNumberDidNotIncrease = $0 { true } else { false } }))
        #expect(issue.description.contains("went down"))
    }
}
