# Validation

Check that a registry entry is well-formed before publishing it, or confirm an update is a valid successor.

## Overview

Validation collects every issue it finds and returns them as an array of ``ValidationIssue``. An empty array means the entry passed every check; otherwise each issue carries enough context to fix in place.

There are two entry points:

- ``GoguenRegistryEntry/validate(options:)`` — validate a single entry.
- ``validateUpdate(old:new:options:)`` — validate an update against the prior version.

### Single-entry validation

```swift
let entry: GoguenRegistryEntry = try ...
let issues = entry.validate(options: .finalize)
if issues.isEmpty {
    print("✓ ready to submit")
} else {
    for issue in issues { print("✗ \(issue.description)") }
}
```

### Validation options

``EntryValidationOptions/lenient`` (the default) checks every present field's signatures, that the policy hashes to a prefix of the subject, and that signatures satisfy the policy.

``EntryValidationOptions/finalize`` additionally requires that `subject`, `name`, and `description` are present. This matches the upstream `--finalize` flag and the registry's submission rules.

### What each issue means

- ``ValidationIssue/missingField(_:)`` — a required field is `nil`. Add it.
- ``ValidationIssue/policyDoesNotMatchSubject(expectedPrefix:subject:)`` — the policy's `blake2b-224` hash isn't the first 28 bytes of the subject. The subject must be `policyId || assetNameHex`.
- ``ValidationIssue/attestationFailed(field:signatureIndex:)`` — a signature on the given field doesn't validate against its recomputed digest. The value was likely modified after signing.
- ``ValidationIssue/policyEvaluationFailed(field:)`` — the field's signatures don't collectively satisfy the policy (e.g. all-of-N policy, M-of-N policy not reaching threshold).
- ``ValidationIssue/sequenceNumberDidNotIncrease(field:old:new:)`` — `validateUpdate` flag: the value changed between revisions but the sequence number didn't go up.
- ``ValidationIssue/subjectMismatch(old:new:)`` — `validateUpdate` flag: trying to change the subject in an update.
- ``ValidationIssue/fileTooLarge(maxBytes:actualBytes:)`` — the encoded entry exceeds ``RegistryFile/maxBytes``.
- ``ValidationIssue/fileNameDoesNotMatchSubject(baseName:subject:)`` — the filename's basename isn't the subject hex.

### Updating an entry

To submit a revision of an existing entry: change the value of one or more attested fields, bump their ``SequenceNumber``, re-attest, then validate the pair.

```swift
let oldEntry: GoguenRegistryEntry = try RegistryFile.load(from: oldURL)
var newEntry = oldEntry
newEntry.name = Attested(
    value: try WellKnown.Name("New Name"),
    sequenceNumber: SequenceNumber(oldEntry.name!.sequenceNumber.value + 1)
)
try newEntry.name?.sign(subject: subject, with: key)

let issues = validateUpdate(old: oldEntry, new: newEntry, options: .finalize)
```

Fields that are added or removed between revisions don't need sequence-number bumps — only fields whose *value* changed.

## Topics

### Entry points

- ``GoguenRegistryEntry/validate(options:)``
- ``validateUpdate(old:new:options:)``

### Options & issues

- ``EntryValidationOptions``
- ``ValidationIssue``
