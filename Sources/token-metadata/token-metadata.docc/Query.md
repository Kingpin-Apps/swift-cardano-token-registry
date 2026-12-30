# Query

Fetch an entry from the live metadata-server and render it.

## Overview

`token-metadata query` calls the metadata-server's `GET /metadata/{subject}` endpoint, decodes the response into the same Codable types the local creator side uses, prints the entry as pretty-printed JSON to stdout, and (unless `--skip-validation` is passed) writes a validation summary to stderr.

### Synopsis

```
token-metadata query <subject> [--endpoint <name-or-url>] [--skip-validation]
```

### Endpoints

`--endpoint` accepts a network name or any URL. The names map to the official deployments:

| Name | URL |
|---|---|
| `mainnet` (default) | `https://tokens.cardano.org` |
| `preprod` | `https://metadata.world.dev.cardano.org` |
| `preview` | `https://metadata.world.dev.cardano.org` |

The preprod and preview testnets share one metadata server.

Pass a full URL to hit a self-hosted or alternate-network metadata server:

```sh
token-metadata query $SUBJECT --endpoint https://my-registry.example.com
```

### Output

stdout receives the canonical JSON shape of the entry (sorted keys, no escaped slashes). stderr receives a validation summary:

- `Validation: ✓ all attestations + policy match`, or
- `Validation: N issue(s)`, such as a missing policy, followed by a bullet for each issue description (see `ValidationIssue` in `SwiftCardanoTokenRegistry`).

Pipe stdout to a file or `jq` to consume just the entry; the validation noise stays on stderr.

```sh
token-metadata query $SUBJECT > entry.json 2> validation.log
```

### Skip validation

Use `--skip-validation` to leave out the validation summary:

```sh
token-metadata query $SUBJECT --skip-validation
```

The entry must still decode: one with a field that breaks the registry's rules, such as a URL that is not https, is an error either way.

### Exit codes

| Exit | Meaning |
|---|---|
| 0 | Entry was found and rendered. Validation issues are non-fatal; the entry is still printed. |
| non-zero | Network error, decode error, or no entry on the registry for the subject. |

## See also

- <doc:Create>
- <doc:Validate>
