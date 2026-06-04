# ``SwiftCardanoTokenRegistryClient``

A read-only client for the Cardano Foundation's metadata-server HTTP API.

## Overview

`SwiftCardanoTokenRegistryClient` wraps the four read endpoints exposed by the upstream `metadata-server` (the service backing `tokens.cardano.org` and its testnet counterparts) and returns the same ``SwiftCardanoTokenRegistry/GoguenRegistryEntry`` and ``SwiftCardanoTokenRegistry/Attested`` types your code already uses to build entries — so a fetched entry can flow straight into ``SwiftCardanoTokenRegistry/GoguenRegistryEntry/validate(options:)``, attestation verification, or persistence with ``SwiftCardanoTokenRegistry/RegistryFile``.

The client is intentionally read-only: the Cardano Token Registry doesn't accept HTTP submissions. New entries are published via pull request to [cardano-foundation/cardano-token-registry](https://github.com/cardano-foundation/cardano-token-registry).

### Quick start

```swift
import SwiftCardanoTokenRegistry
import SwiftCardanoTokenRegistryClient

let client = RegistryClient()  // defaults to Endpoint.mainnet
let subject = Subject("19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0")

if let entry = try await client.fetchEntry(subject: subject) {
    print("Name:", entry.name?.value.value ?? "—")

    // Same validate(options:) the creator side uses:
    let issues = entry.validate(options: .lenient)
    if !issues.isEmpty {
        for issue in issues { print("⚠️ \(issue.description)") }
    }
}
```

### Endpoints

``Endpoint`` exposes the three official deployments. Constructors take any `URL`, so pointing at a private or self-hosted instance is one line:

```swift
let client = RegistryClient(baseURL: Endpoint.preprod)
let custom = RegistryClient(baseURL: URL(string: "https://my-registry.example.com")!)
```

### Single-property fetches

Typed single-property fetches return the same `Attested<P>` shape the library uses internally. The property name is taken from the type:

```swift
let name: Attested<WellKnown.Name>? = try await client.fetchProperty(
    WellKnown.Name.self, for: subject)
let ticker: Attested<WellKnown.Ticker>? = try await client.fetchProperty(
    WellKnown.Ticker.self, for: subject)
```

### Batch queries

`POST /metadata/query` accepts a list of subjects plus an optional property allow-list:

```swift
let entries = try await client.batchQuery(
    subjects: [subject1, subject2, subject3],
    properties: ["name", "ticker", "logo"]
)
```

### Testability

``RegistryClient`` accepts an injectable `URLSession`, so tests stub responses via `URLProtocol` without touching the network. See the `MockURLProtocol` pattern in the package's `Tests/SwiftCardanoTokenRegistryClientTests/Support/` for a working example.

### Errors

All errors come back as ``ClientError``. The three response paths are explicit:

- A `200` with a body decodes into the expected type.
- A `200` with an empty body returns `nil` (the upstream "no data" convention).
- A `404` throws ``ClientError/notFound(subject:)`` so callers can fall through to "this subject isn't in the registry."

## Topics

### Client

- ``RegistryClient``
- ``Endpoint``

### Batch queries

- ``BatchQueryRequest``
- ``BatchQueryResponse``

### Errors

- ``ClientError``
