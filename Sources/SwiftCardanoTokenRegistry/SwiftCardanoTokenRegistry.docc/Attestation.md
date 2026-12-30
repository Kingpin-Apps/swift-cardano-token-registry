# Attestation

Sign a property value with the policy's Ed25519 keys so consumers can verify provenance.

## Overview

Each attested field on a registry entry carries a list of Ed25519 signatures over a four-part digest:

```
blake2b256(
    blake2b256(CBOR.encode(subject)) ||
    blake2b256(CBOR.encode(propertyName)) ||
    blake2b256(CBOR.encode(value)) ||
    blake2b256(CBOR.encode(sequenceNumber))
)
```

That's what makes a signature attest to a *specific subject's specific property at a specific version*, rather than just a payload — replaying the same `name` signature against a different subject won't validate.

### Signing flow

Both `PaymentSigningKey` (regular Shelley Ed25519, 32-byte seed) and `PaymentExtendedSigningKey` (BIP32-Ed25519, 128-byte payload) — both from `SwiftCardanoCore` — are supported. ``Attested`` exposes a `sign(subject:with:)` extension for each:

```swift
var attested = Attested(value: try WellKnown.Name("ADA"))

// Regular key:
let key1: PaymentSigningKey = try .load(from: "policy.skey")
try attested.sign(subject: subject, with: key1)

// BIP32-extended key (CIP-1852 derived):
let key2: PaymentExtendedSigningKey = try .load(from: "policy.ext.skey")
try attested.sign(subject: subject, with: key2)
```

Each call appends a new ``AttestationSignature`` to `attested.signatures`. The attestation stores only the 32-byte Ed25519 public key (extracted from the BIP32 payload at bytes 64..<96 for extended keys), so verification doesn't need the chain code.

### Verification

``Attested/verify(subject:)`` returns the subset of signatures that didn't validate. An empty array means that no signature is bad:

```swift
let invalid = try attested.verify(subject: subject)
guard invalid.isEmpty else { throw .badSignatures(invalid) }
```

That alone does not make the value authentic: the array is also empty when there are no signatures at all, or when they are by keys that have nothing to do with the token. Check them against the policy as well, as below.

### Signatures only validate (subject, property, value, sequenceNumber) tuples

The digest binds all four pieces:

- Replacing the value invalidates every signature for that field.
- Changing the sequence number invalidates every signature.
- Reusing a signature with a different subject won't verify against the new digest.

This is what enables the registry's update model: any field that changes between revisions must have an *increased* sequence number AND be re-attested by keys that satisfy the policy.

### Verifying that signatures satisfy the policy

A pile of valid Ed25519 signatures isn't enough — they must also satisfy the asset's monetary policy. ``WellKnown/Policy/evaluate(against:)`` evaluates the Mary-era native script (`scriptPubkey`, `scriptAll`, `scriptAny`, `scriptNofK`, plus time-lock cases) against the set of `blake2b-224(publicKey)` derived from the attestation signatures. It looks at their public keys only, so pass it only signatures that you have verified:

```swift
let policy = try WellKnown.Policy(hex: policyHex)
let hashes = try attested.hashes(subject: subject)
let verified = attested.signatures.filter { $0.verify(against: hashes) }
let satisfied = try policy.evaluate(against: verified)
```

Time-lock cases (`invalidBefore` / `invalidHereAfter`) always pass — the creator has no transaction-level validity interval, and a previously-valid entry may become invalid later in time once the chain reaches the locked slot.

``GoguenRegistryEntry/validate(options:)`` runs all three checks (signature verification, policy evaluation, policy/subject hash match) for every attested field on the entry. See <doc:Validation>.

## Topics

### Types

- ``Attested``
- ``AttestationSignature``
- ``HashesForAttestation``
- ``SequenceNumber``
