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
