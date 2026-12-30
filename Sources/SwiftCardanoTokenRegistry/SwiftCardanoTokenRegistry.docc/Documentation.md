# ``SwiftCardanoTokenRegistry``

Build, sign, and validate off-chain metadata entries for the Cardano Token Registry.

## Overview

`SwiftCardanoTokenRegistry` is a Swift port of [input-output-hk/offchain-metadata-tools/token-metadata-creator](https://github.com/input-output-hk/offchain-metadata-tools/tree/master/token-metadata-creator). It lets you produce, sign, and validate the JSON entries that go into the [cardano-foundation/cardano-token-registry](https://github.com/cardano-foundation/cardano-token-registry) without leaving the Swift toolchain.

The library models registry entries as typed Swift values (``GoguenRegistryEntry``, ``Attested``, ``WellKnown``), produces upstream-compatible CBOR + JSON, and verifies attestations against the asset's monetary policy.

### Key concepts

- **Subject** — the canonical identifier of an asset: hex `policyId || assetNameHex`. See ``Subject``.
- **Well-known property** — a typed, length-bounded value at the heart of an entry: ``WellKnown/Name``, ``WellKnown/Description``, ``WellKnown/Ticker``, ``WellKnown/Url``, ``WellKnown/Logo``, ``WellKnown/Decimals``, ``WellKnown/Policy``. All seven adopt the ``WellKnownProperty`` protocol.
- **Attested value** — a property's value plus a sequence number and a list of Ed25519 signatures that bind the (subject, property, value, sequenceNumber) tuple. See ``Attested``.
- **Registry entry** — the JSON wire format: subject + optional policy + up to six attested properties. See ``GoguenRegistryEntry``.

### Quick start

```swift
import SwiftCardanoTokenRegistry
import SwiftCardanoCore

// 1. Build an entry.
let subject = try Subject("19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0")
let policyHex = "82008201818200581c2b0c33e73d2a70733edc971d19e2cafbada1692db2d35e7dc9453df2"

var entry = GoguenRegistryEntry(
    subject: subject,
    policy: try WellKnown.Policy(hex: policyHex),
    name: Attested(value: try WellKnown.Name("ギル")),
    description: Attested(value: try WellKnown.Description("Final Fantasy currency."))
)

// 2. Attest with the policy's signing key.
let key: PaymentExtendedSigningKey = try .load(from: "policy.skey")
try entry.name?.sign(subject: subject, with: key)
try entry.description?.sign(subject: subject, with: key)

// 3. Validate before submitting.
let issues = entry.validate(options: .finalize)
guard issues.isEmpty else { throw CustomError.invalid(issues) }

// 4. Save as `<subject>.json`.
let url = RegistryFile.canonicalURL(for: subject, in: URL(fileURLWithPath: "."))
try RegistryFile.save(entry, to: url)
```

### Validation modes

Two presets, both expressed as ``EntryValidationOptions``:

- ``EntryValidationOptions/lenient`` — checks signatures + policy. Missing fields are fine, but a missing policy is not.
- ``EntryValidationOptions/finalize`` — also requires `subject`, `name`, `description` (matches the upstream `--finalize` semantics).

The full list of issues returned: see ``ValidationIssue``.

### Platform support

iOS 16+ · macOS 14+ · watchOS 8+ · tvOS 15+ · visionOS 1+ · macCatalyst 15+ · Linux.

## Topics

### Identifying assets

- ``Subject``
- ``Property``
- ``WellKnownProperty``

### Well-known properties

- ``WellKnown``
- ``WellKnown/Name``
- ``WellKnown/Description``
- ``WellKnown/Ticker``
- ``WellKnown/Url``
- ``WellKnown/Logo``
- ``WellKnown/Decimals``
- ``WellKnown/Policy``

### Signing & verification

- <doc:Attestation>
- ``Attested``
- ``AttestationSignature``
- ``HashesForAttestation``
- ``SequenceNumber``

### Registry entries

- <doc:CreatingEntries>
- ``GoguenRegistryEntry``

### Validation & updates

- <doc:Validation>
- ``EntryValidationOptions``
- ``ValidationIssue``
- ``validateUpdate(old:new:options:)``

### File I/O

- <doc:FileIO>
- ``RegistryFile``

### Errors

- ``TokenRegistryError``
