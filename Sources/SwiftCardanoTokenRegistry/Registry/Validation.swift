import Foundation
import SwiftCardanoCore

public enum ValidationIssue: Equatable, Sendable {
    case missingField(String)
    /// The entry has no policy, so nothing shows that its author controls the token.
    case missingPolicy
    /// An update leaves out the policy that the entry had.
    case policyRemoved
    case policyDoesNotMatchSubject(expectedPrefix: String, subject: String)
    case attestationFailed(field: String, signatureIndex: Int)
    case policyEvaluationFailed(field: String)
    case subjectMismatch(old: String, new: String)
    /// An update changes a value without a larger sequence number, or takes the
    /// sequence number of an unchanged value down.
    case sequenceNumberDidNotIncrease(field: String, old: Int, new: Int)
    case fileTooLarge(maxBytes: Int, actualBytes: Int)
    case fileNameDoesNotMatchSubject(baseName: String, subject: String)
}

extension ValidationIssue: CustomStringConvertible {
    public var description: String {
        switch self {
        case .missingField(let name):
            return "Missing field: \(name)"
        case .missingPolicy:
            return "Missing policy: nothing shows that the entry's author controls the token."
        case .policyRemoved:
            return "Update removes the policy."
        case .policyDoesNotMatchSubject(let prefix, let subject):
            return "Policy hash '\(prefix)' is not a prefix of subject '\(subject)'."
        case .attestationFailed(let field, let idx):
            return "Attestation \(idx) on field '\(field)' failed verification."
        case .policyEvaluationFailed(let field):
            return "Field '\(field)' attestations do not satisfy the monetary policy."
        case .subjectMismatch(let old, let new):
            return "Update changes subject: '\(old)' → '\(new)'."
        case .sequenceNumberDidNotIncrease(let field, let old, let new):
            if new < old {
                return "Field '\(field)' sequence number went down: \(old) → \(new)."
            }
            return "Field '\(field)' value changed, but sequence number did not increase: \(old) → \(new)."
        case .fileTooLarge(let max, let actual):
            return "File size \(actual) bytes exceeds maximum \(max) bytes."
        case .fileNameDoesNotMatchSubject(let baseName, let subject):
            return "File name '\(baseName)' does not match subject '\(subject)'."
        }
    }
}

public struct EntryValidationOptions: Sendable {
    /// Require subject, name, and description (matches `--finalize` semantics).
    public var requireMinimumFields: Bool

    /// Accept an entry with no policy, as for a token minted by a Plutus script,
    /// which has no native script to give.
    ///
    /// Such an entry's signatures are checked, but not whose keys made them or
    /// whether there are any: with no other issue it is well-formed, not authentic.
    public var allowMissingPolicy: Bool

    public init(requireMinimumFields: Bool = false, allowMissingPolicy: Bool = false) {
        self.requireMinimumFields = requireMinimumFields
        self.allowMissingPolicy = allowMissingPolicy
    }

    public static let lenient = EntryValidationOptions(requireMinimumFields: false)
    public static let finalize = EntryValidationOptions(requireMinimumFields: true)
}

extension GoguenRegistryEntry {
    /// Validate a single entry: required fields, a policy whose hash is the subject's
    /// prefix, signatures that verify, and signatures on every field that satisfy the policy.
    ///
    /// An entry with no policy gives ``ValidationIssue/missingPolicy`` unless
    /// ``EntryValidationOptions/allowMissingPolicy`` is set.
    public func validate(options: EntryValidationOptions = .lenient) -> [ValidationIssue] {
        var issues: [ValidationIssue] = []

        if policy == nil, !options.allowMissingPolicy {
            issues.append(.missingPolicy)
        }

        guard let subject = subject else {
            issues.append(.missingField("subject"))
            if options.requireMinimumFields {
                if name == nil { issues.append(.missingField("name")) }
                if description == nil { issues.append(.missingField("description")) }
            }
            return issues
        }

        if options.requireMinimumFields {
            if name == nil { issues.append(.missingField("name")) }
            if description == nil { issues.append(.missingField("description")) }
        }

        if let policy = policy {
            do {
                let policyId = try policy.nativeScript.scriptHash().payload.toHex
                if !subject.value.lowercased().hasPrefix(policyId.lowercased()) {
                    issues.append(.policyDoesNotMatchSubject(
                        expectedPrefix: policyId,
                        subject: subject.value
                    ))
                }
            } catch {
                issues.append(.policyDoesNotMatchSubject(
                    expectedPrefix: "<hash failed>",
                    subject: subject.value
                ))
            }
        }

        verifyAttestations(subject: subject, &issues)
        return issues
    }

    private func verifyAttestations(subject: Subject, _ issues: inout [ValidationIssue]) {
        verifyField(name, subject: subject, fieldName: "name", &issues)
        verifyField(description, subject: subject, fieldName: "description", &issues)
        verifyField(ticker, subject: subject, fieldName: "ticker", &issues)
        verifyField(url, subject: subject, fieldName: "url", &issues)
        verifyField(logo, subject: subject, fieldName: "logo", &issues)
        verifyField(decimals, subject: subject, fieldName: "decimals", &issues)
    }

    private func verifyField<P: WellKnownProperty>(
        _ attested: Attested<P>?,
        subject: Subject,
        fieldName: String,
        _ issues: inout [ValidationIssue]
    ) {
        guard let attested = attested else { return }
        let hashes: HashesForAttestation
        do {
            hashes = try attested.hashes(subject: subject)
        } catch {
            issues.append(.attestationFailed(field: fieldName, signatureIndex: -1))
            return
        }
        var verified: [AttestationSignature] = []
        for (idx, sig) in attested.signatures.enumerated() {
            if sig.verify(against: hashes) {
                verified.append(sig)
            } else {
                issues.append(.attestationFailed(field: fieldName, signatureIndex: idx))
            }
        }
        if let policy = policy {
            let satisfied = (try? policy.evaluate(against: verified)) ?? false
            if !satisfied {
                issues.append(.policyEvaluationFailed(field: fieldName))
            }
        }
    }
}

/// Validate `new` as an update to `old`: the same subject, the policy kept, larger
/// sequence numbers on changed values and none that go down, and `new` valid in itself.
///
/// An update that drops the policy `old` had gives ``ValidationIssue/policyRemoved``
/// whatever the options.
public func validateUpdate(
    old: GoguenRegistryEntry,
    new: GoguenRegistryEntry,
    options: EntryValidationOptions = .lenient
) -> [ValidationIssue] {
    var issues: [ValidationIssue] = []

    if let oldSubject = old.subject, let newSubject = new.subject,
       oldSubject != newSubject {
        issues.append(.subjectMismatch(old: oldSubject.value, new: newSubject.value))
    }

    if old.policy != nil, new.policy == nil {
        issues.append(.policyRemoved)
    }

    checkSequence(old.name, new.name, field: "name", &issues)
    checkSequence(old.description, new.description, field: "description", &issues)
    checkSequence(old.ticker, new.ticker, field: "ticker", &issues)
    checkSequence(old.url, new.url, field: "url", &issues)
    checkSequence(old.logo, new.logo, field: "logo", &issues)
    checkSequence(old.decimals, new.decimals, field: "decimals", &issues)

    issues.append(contentsOf: new.validate(options: options))
    return issues
}

private func checkSequence<P: WellKnownProperty>(
    _ old: Attested<P>?,
    _ new: Attested<P>?,
    field: String,
    _ issues: inout [ValidationIssue]
) {
    guard let old = old, let new = new else { return }
    let (before, after) = (old.sequenceNumber.value, new.sequenceNumber.value)
    let unchanged = (try? new.value.isSigned(as: old.value)) ?? false
    if unchanged ? after < before : after <= before {
        issues.append(.sequenceNumberDidNotIncrease(
            field: field,
            old: before,
            new: after
        ))
    }
}
