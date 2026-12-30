# Creating entries

Construct a registry entry, attach signed attestations, and serialise to the upstream JSON wire format.

## Overview

A ``GoguenRegistryEntry`` is the Codable shape that the Cardano Token Registry expects. The package preserves the upstream wire format byte-for-semantically — absent fields are omitted (not encoded as `null`), the policy is hex-encoded CBOR using the legacy SimpleScript tag-0/tag-1 wrapper, and the logo is base64-encoded.

### Initialise an empty entry

The minimum a finalised entry needs is a subject, a name, a description, and (to anchor attestations) a policy. Optional fields — ticker, URL, logo, decimals — are added on demand.

```swift
let subject = try Subject("19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0")
var entry = GoguenRegistryEntry(subject: subject)
```

### Set the policy

The policy carries the on-chain native script that minted the asset, stored as base16-encoded CBOR with the upstream's legacy 2-element wrapper (`[tag, scriptBytes]` where `tag = 0` for SimpleScriptV1 and `tag = 1` when the script uses time-locks).

```swift
let policyHex = "82008201818200581c2b0c33e73d2a70733edc971d19e2cafbada1692db2d35e7dc9453df2"
entry.policy = try WellKnown.Policy(hex: policyHex)
```

Building from a `NativeScript`:

```swift
let nativeScript: NativeScript = .scriptAll(.init(scripts: [
    .scriptPubkey(.init(keyHash: try VerificationKeyHash(payload: keyHashBytes)))
]))
entry.policy = try WellKnown.Policy(nativeScript: nativeScript)
```

### Set typed values

Each well-known property's initialiser enforces the registry's bounds at construction time, so a malformed value throws a ``TokenRegistryError/validation(_:)`` immediately rather than later during validation.

```swift
entry.name = Attested(value: try WellKnown.Name("ギル"))             // 1–50 UTF-16 chars
entry.description = Attested(value: try WellKnown.Description("…")) // ≤500 chars
entry.ticker = Attested(value: try WellKnown.Ticker("ADA"))         // 2–9 chars
entry.url = Attested(value: try WellKnown.Url("https://…"))         // https only, percent-encoded, ≤250 chars
entry.decimals = Attested(value: try WellKnown.Decimals(6))         // 0–255
entry.logo = Attested(value: try WellKnown.Logo(data: pngBytes))    // PNG, ≤65,536 bytes
```

### Replacing values invalidates prior attestations

Each ``Attested`` carries its own list of signatures bound to the exact `(subject, property, value, sequenceNumber)` digest. When a value changes, those signatures no longer verify — re-attest before publishing.

### Encode to JSON

The standard library `JSONEncoder` produces the wire format directly. Absent fields don't appear in the output.

```swift
let encoder = JSONEncoder()
encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
let json = try encoder.encode(entry)
```

For canonical-name file paths (`<subject>.json`, `<subject>.json.draft`) and the finalise flow, see <doc:FileIO>.
