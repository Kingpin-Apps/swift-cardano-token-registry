# SwiftCardanoTokenRegistry — Swift port of token-metadata-creator

Build, sign, and validate entries for the [Cardano Token Registry](https://github.com/cardano-foundation/cardano-token-registry) from Swift. Direct port of [input-output-hk/offchain-metadata-tools/token-metadata-creator](https://github.com/input-output-hk/offchain-metadata-tools/tree/master/token-metadata-creator), motivated by the upstream Haskell binary not running on macOS.

A second product, `SwiftCardanoTokenRegistryClient`, will provide a read-only client for the registry's `metadata-server` HTTP API.

## Usage

```swift
.package(url: "https://github.com/Kingpin-Apps/swift-cardano-token-registry.git", from: "0.1.0")
```

```swift
import SwiftCardanoTokenRegistry
```

Implementation plan: [.agents/plan.md](.agents/plan.md).
