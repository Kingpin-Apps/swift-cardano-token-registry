# File I/O

Load and save registry entries using the upstream filename conventions.

## Overview

Registry entries are stored as JSON files named after their subject. The upstream conventions:

- `<subject>.json` — the canonical, finalised entry.
- `<subject>.json.draft` — a work-in-progress version (the upstream `entry --init` flow creates this, edits accumulate on it, and `--finalize` renames it to the canonical name).

``RegistryFile`` is a namespace that captures these conventions and adds the 380 KB size cap the metadata server enforces on uploads.

### Compose subject-derived URLs

```swift
let directory = URL(fileURLWithPath: ".")
let subject = try Subject("19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0")

let canonicalURL = RegistryFile.canonicalURL(for: subject, in: directory)
// .../19309eb9....json

let draftURL = RegistryFile.draftURL(for: subject, in: directory)
// .../19309eb9....json.draft
```

### Save

``RegistryFile/save(_:to:)`` encodes the entry with sorted keys + pretty-printing + `.withoutEscapingSlashes` (matching the upstream output) and throws if the resulting bytes exceed ``RegistryFile/maxBytes``:

```swift
try RegistryFile.save(entry, to: draftURL)
```

### Load

``RegistryFile/load(from:)`` reads the file, enforces the size cap, and decodes into a ``GoguenRegistryEntry``. Decode errors propagate as ``TokenRegistryError`` cases so call sites get the same error type whether the issue is on disk or in memory.

```swift
let loaded = try RegistryFile.load(from: canonicalURL)
```

An entry holds only the well-known properties. Any others in the file are not loaded, so saving the entry back leaves them out.

### Finalise

``RegistryFile/finalize(draftAt:)`` performs the equivalent of the upstream `--finalize` step: it atomically renames `<subject>.json.draft` → `<subject>.json` (overwriting an existing canonical file). A file whose name does not end in `.json.draft` is refused, and if the draft cannot be moved, an existing canonical file stays as it was. Call ``GoguenRegistryEntry/validate(options:)`` with ``EntryValidationOptions/finalize`` *before* finalising — the namespace doesn't enforce validation itself; that's the caller's responsibility so library users can use it for non-finalisation flows too.

```swift
let issues = entry.validate(options: .finalize)
guard issues.isEmpty else { throw .invalid(issues) }
let finalURL = try RegistryFile.finalize(draftAt: draftURL)
```

### Check filename matches subject

The registry rejects file submissions whose name doesn't match the contained subject (an anti-spoofing rule). ``RegistryFile/checkFileName(_:matches:)`` returns nil for a valid pairing or a ``ValidationIssue`` for a mismatch:

```swift
if let issue = RegistryFile.checkFileName(canonicalURL, matches: subject) {
    print("✗ \(issue.description)")
}
```

## Topics

### Namespace

- ``RegistryFile``
