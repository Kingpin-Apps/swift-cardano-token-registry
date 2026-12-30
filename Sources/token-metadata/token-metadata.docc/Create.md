# Create

Build, edit, sign, and finalise a draft registry entry.

## Overview

`token-metadata create` is a single subcommand with composable flags. Each invocation can do one thing (init the draft) or many (set fields, attest, finalise) in a single call. It edits a file named `<subject>.json.draft` in the current directory (or `--directory`), then renames it to `<subject>.json` when `--finalize` runs successfully.

### Synopsis

```
token-metadata create <subject>
    [--init]
    [--name <text>] [--description <text>] [--ticker <text>]
    [--url <https-url>] [--logo <png-path>] [--decimals <0-255>]
    [--policy <hex-or-path>]
    [--attest <skey-file>]
    [--attest-name] [--attest-description] [--attest-ticker]
    [--attest-url] [--attest-logo] [--attest-decimals]
    [--finalize] [--allow-missing-policy]
    [--directory <path>]
```

### Flags

| Flag | Description |
|---|---|
| `--init` | Create a fresh draft for the subject (overwrites any existing draft). |
| `-n`, `--name` | Set the `name` field. 1–50 characters. |
| `-d`, `--description` | Set the `description` field. ≤500 characters. |
| `-t`, `--ticker` | Set the `ticker` field. 2–9 characters. |
| `-u`, `--url` | Set the `url` field. https only, percent-encoded, ≤250 characters. |
| `-l`, `--logo` | Path to a PNG file. ≤65,536 bytes after PNG signature check. |
| `--decimals` | Integer 0–255. |
| `-p`, `--policy` | Policy as base16 CBOR hex (the upstream wire format). |
| `-a`, `--attest` | Sign all present fields with the given Shelley key file. |
| `-N`, `--attest-name` | When `-a` is also given, limit attestation to `name`. |
| `-D`, `--attest-description` | Same for `description`. |
| `-T`, `--attest-ticker` | Same for `ticker`. |
| `-U`, `--attest-url` | Same for `url`. |
| `-L`, `--attest-logo` | Same for `logo`. |
| `--attest-decimals` | Same for `decimals`. |
| `-f`, `--finalize` | Validate (in `finalize` mode), then rename `.json.draft` → `.json`. |
| `--allow-missing-policy` | With `--finalize`, accept an entry with no policy, for a token minted by a Plutus script. |
| `--directory` | Working directory. Defaults to the current directory. |

### Key file formats

`--attest` accepts the standard `cardano-cli`-emitted text envelope JSON for either a regular Shelley key (`PaymentSigningKeyShelley_ed25519`) or a BIP32-extended key (`PaymentExtendedSigningKeyShelley_ed25519_bip32`). The tool dispatches on the envelope's `type` field — no flag needed to tell it which kind.

### Per-field attestation

When `-a` is given without any `--attest-*` flags, every currently-present field is signed. Pass one or more `--attest-*` flags to narrow it:

```sh
# Sign only the name and ticker fields with this key:
token-metadata create $SUBJECT --attest policy.skey --attest-name --attest-ticker
```

Useful when an asset has multiple policy signers and each only wants to attest specific fields.

### Value changes invalidate signatures

Setting a `--name` again after attestation clears the existing signatures on that field — they were bound to the old value and would no longer verify. Re-attest after every change.

### Finalisation

`--finalize` runs the equivalent of `validate --finalize` against the draft, then renames `<subject>.json.draft` → `<subject>.json`. If validation fails, finalisation aborts with a non-zero exit code and the issues are printed to stderr.

## See also

- <doc:Validate>
- <doc:Query>
