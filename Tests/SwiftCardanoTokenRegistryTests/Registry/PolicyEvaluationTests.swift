import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("Policy evaluation")
struct PolicyEvaluationTests {

    @Test func acceptsAttestationFromPolicyKey() throws {
        let entry = try Fixtures.aliceEntry(signed: true)
        let issues = entry.validate(options: .finalize)
        let evalIssues = issues.filter {
            if case .policyEvaluationFailed = $0 { return true } else { return false }
        }
        #expect(evalIssues.isEmpty)
    }

    @Test func rejectsAttestationFromUnrelatedKey() throws {
        let unrelatedKey = Fixtures.caroleSigningKey()
        var name = Attested(value: try WellKnown.Name("ギル"))
        try name.sign(subject: Fixtures.aliceSubject, with: unrelatedKey)
        var desc = Attested(value: try WellKnown.Description("Currency."))
        try desc.sign(subject: Fixtures.aliceSubject, with: unrelatedKey)

        let entry = GoguenRegistryEntry(
            subject: Fixtures.aliceSubject,
            policy: try WellKnown.Policy(hex: Fixtures.alicePolicyHex),
            name: name,
            description: desc
        )

        let issues = entry.validate(options: .finalize)
        let evalIssues = issues.filter {
            if case .policyEvaluationFailed = $0 { return true } else { return false }
        }
        #expect(!evalIssues.isEmpty)
    }

    @Test func directEvaluateAcceptsMatchingSignatures() throws {
        let policy = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        let entry = try Fixtures.aliceEntry(signed: true)
        #expect(try policy.evaluate(against: entry.name!.signatures))
    }

    @Test func directEvaluateRejectsEmptySignatures() throws {
        let policy = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        #expect(!(try policy.evaluate(against: [])))
    }

    @Test func directEvaluateRejectsUnrelatedKey() throws {
        let policy = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        var attested = Attested(value: try WellKnown.Name("foo"))
        try attested.sign(subject: Fixtures.aliceSubject, with: Fixtures.caroleSigningKey())
        #expect(!(try policy.evaluate(against: attested.signatures)))
    }
}
