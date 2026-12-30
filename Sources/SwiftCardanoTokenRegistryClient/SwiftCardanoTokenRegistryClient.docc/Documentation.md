# ``SwiftCardanoTokenRegistryClient``

A read-only client for the Cardano Foundation's metadata-server HTTP API.

## Overview

`SwiftCardanoTokenRegistryClient` wraps the four read endpoints exposed by the upstream `metadata-server` (the service backing `tokens.cardano.org` and its testnet counterparts) and returns the same `GoguenRegistryEntry` and `Attested` types from `SwiftCardanoTokenRegistry` your code already uses to build entries — so a fetched entry can flow straight into `validate(options:)`, attestation verification, or persistence with `RegistryFile`.

The client is intentionally read-only: the Cardano Token Registry doesn't accept HTTP submissions. New entries are published via pull request to [cardano-foundation/cardano-token-registry](https://github.com/cardano-foundation/cardano-token-registry).

### Quick start

```swift
import SwiftCardanoTokenRegistry
import SwiftCardanoTokenRegistryClient

let client = RegistryClient()  // defaults to Endpoint.mainnet
let subject = try Subject("19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0")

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

``RegistryClient/batchQuery(subjects:properties:)`` throws if any one entry in the answer is unusable. To keep the good ones, and learn which failed and why, use ``RegistryClient/batchQueryResults(subjects:properties:)``:

```swift
let results = try await client.batchQueryResults(subjects: subjects)
for failure in results.failures {
    print(failure.subject?.value ?? "unknown subject", failure.error)
}
```

An entry fetched without its `policy` property cannot be authenticated, and `validate(options:)` says so.

### Testability

``RegistryClient`` accepts an injectable `URLSession`, so tests stub responses via `URLProtocol` without touching the network. See the `MockURLProtocol` pattern in the package's `Tests/SwiftCardanoTokenRegistryClientTests/Support/` for a working example.

### Errors

Problems with an answer come back as ``ClientError``; transport errors, such as being offline, are `URLSession`'s own.

- A `200` with a body decodes into the expected type, or throws ``ClientError/decoding(underlying:)``. So does an entry for another subject than the one asked for.
- A `200` with an empty body returns `nil`, or an empty list for a batch (the upstream "no data" convention).
- A `404` returns `nil` for an entry or a property. For a batch it throws ``ClientError/httpStatus(code:body:)``, as the endpoint answers unknown subjects with an empty list, so a `404` means the base URL is wrong.
- A redirect to another scheme, host or port is not followed, and throws ``ClientError/httpStatus(code:body:)`` with the redirect's status.
- An answer larger than the entries asked for could need throws. ``RegistryClient/maxResponseBytes`` caps any answer, at 64 MiB unless you set it; split very large batches, or raise it.

## Topics

### Client

- ``RegistryClient``
- ``Endpoint``

### Batch queries

- ``BatchQueryRequest``
- ``BatchQueryResponse``
- ``BatchQueryResults``
- ``BatchQueryFailure``

### Errors

- ``ClientError``
