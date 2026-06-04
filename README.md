# SwiftCardanoTokenRegistry — Swift port of token-metadata-creator

Build, sign, validate, and look up entries for the [Cardano Token Registry](https://github.com/cardano-foundation/cardano-token-registry) from Swift. Direct port of [input-output-hk/offchain-metadata-tools/token-metadata-creator](https://github.com/input-output-hk/offchain-metadata-tools/tree/master/token-metadata-creator), motivated by the upstream Haskell binary not running on macOS.

The package ships three products:

- `SwiftCardanoTokenRegistry` — types, validators, attestation, policy evaluation, file I/O.
- `SwiftCardanoTokenRegistryClient` — read-only HTTP client over the `metadata-server` API.
- `token-metadata-creator` — standalone CLI binary (creates, validates, queries).

## Library usage

```swift
.package(url: "https://github.com/Kingpin-Apps/swift-cardano-token-registry.git", from: "0.1.0")
```

```swift
import SwiftCardanoTokenRegistry
import SwiftCardanoTokenRegistryClient
```

## CLI

Build and run with Swift Package Manager:

```sh
swift build
.build/debug/token-metadata-creator --help
```

Mirrors the upstream Haskell tool's surface, plus a new `query` subcommand:

```sh
# Create and sign a draft
token-metadata-creator entry <subject> --init
token-metadata-creator entry <subject> --name "ADA" --description "..." --policy <hex>
token-metadata-creator entry <subject> --attest path/to/policy.skey
token-metadata-creator entry <subject> --finalize

# Validate (single entry or as an update vs prior)
token-metadata-creator validate <subject>.json
token-metadata-creator validate <new>.json <old>.json

# Query the metadata-server (mainnet by default)
token-metadata-creator query <subject>
token-metadata-creator query <subject> --endpoint preprod
```

Implementation plan: [.agents/plan.md](.agents/plan.md).
