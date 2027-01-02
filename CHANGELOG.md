## 0.3.1 (2027-01-01)

### Fix

- **deps**: require swift-cardano-core 0.13.1

## 0.3.0 (2026-12-30)

### Fix

- report entries without a policy and check registry answers

## 0.2.4 (2026-11-07)

## 0.2.3 (2026-11-06)

## 0.2.2 (2026-11-01)

## 0.2.1 (2026-09-26)

### Fix

- point preprod at the live testnet metadata server

## 0.2.0 (2026-06-04)

### Feat

- **create**: auto-bump sequenceNumber when value changes
- add version command + version-file plugin wiring
- add token-metadata-creator standalone CLI
- add SwiftCardanoTokenRegistryClient
- port token-metadata-creator library

### Fix

- **subject**: validate hex and length, block path traversal
- **sequence-number**: reject negative values at decode boundary
- **validation**: evaluate policy only over verified signatures
- **signing**: bounds-check extended-key payload before slicing
- **client**: return nil on 404 and require https for custom endpoints
- remove nonisolated warning

### Refactor

- rename executable to `token-metadata` with `create`/`validate`/`query`
