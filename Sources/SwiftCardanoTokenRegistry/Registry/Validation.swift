import Foundation
import SwiftCardanoCore

public enum ValidationIssue: Equatable, Sendable {
    case missingField(String)
    case policyDoesNotMatchSubject(expectedPrefix: String, subject: String)
    case attestationFailed(field: String, signatureIndex: Int)
    case policyEvaluationFailed(field: String)
    case subjectMismatch(old: String, new: String)
    case sequenceNumberDidNotIncrease(field: String, old: Int, new: Int)
    case fileTooLarge(maxBytes: Int, actualBytes: Int)
    case fileNameDoesNotMatchSubject(baseName: String, subject: String)
}

extension ValidationIssue: CustomStringConvertible {
    public var description: String {
        switch self {
        case .missingField(let name):
            return "Missing field: \(name)"
        case .policyDoesNotMatchSubject(let prefix, let subject):
            return "Policy hash '\(prefix)' is not a prefix of subject '\(subject)'."
        case .attestationFailed(let field, let idx):
            return "Attestation \(idx) on field '\(field)' failed verification."
        case .policyEvaluationFailed(let field):
            return "Field '\(field)' attestations do not satisfy the monetary policy."
        case .subjectMismatch(let old, let new):
            return "Update changes subject: '\(old)' → '\(new)'."
        case .sequenceNumberDidNotIncrease(let field, let old, let new):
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

    public init(requireMinimumFields: Bool = false) {
        self.requireMinimumFields = requireMinimumFields
    }

    public static let lenient = EntryValidationOptions(requireMinimumFields: false)
    public static let finalize = EntryValidationOptions(requireMinimumFields: true)
}

extension GoguenRegistryEntry {
    /// Validate a single entry: required fields + signature verification + policy/subject prefix.
    /// Policy script evaluation (whether signatures satisfy the monetary script) is performed
    /// separately in `evaluatePolicy(...)` once that lands in Phase 3.
    public func validate(options: EntryValidationOptions = .lenient) -> [ValidationIssue] {
        var issues: [ValidationIssue] = []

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
    guard old.value != new.value else { return }
    if new.sequenceNumber.value <= old.sequenceNumber.value {
        issues.append(.sequenceNumberDidNotIncrease(
            field: field,
            old: old.sequenceNumber.value,
            new: new.sequenceNumber.value
        ))
    }
}
