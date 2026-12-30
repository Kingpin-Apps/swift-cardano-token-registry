# Validate

Check that a registry entry — or an update — is well-formed.

## Overview

`token-metadata validate` works in two modes depending on how many files you pass:

- **Single file**: validate the entry as a finalisation candidate (a policy must be present, signatures must verify, the policy must hash to the subject prefix, signatures must satisfy the policy, required fields must be present).
- **Two files**: validate the first as an *update* on top of the second (subjects must match, the policy must not be removed, sequence numbers must increase on changed fields, then the single-file checks apply to the new entry).

### Synopsis

```
token-metadata validate <file> [<prior>] [--allow-missing-policy]
```

### Entries without a policy

Without a policy, nothing shows that the author of an entry controls the token, so such an entry is not valid. A token minted by a Plutus script has no native script to give: pass `--allow-missing-policy` to accept one, and check who wrote it another way.

### Single-entry validation

```sh
token-metadata validate 19309eb9....json
```

Prints `✓ <filename> is valid.` on success. Otherwise lists each issue to stderr and exits non-zero. Useful when reviewing a third-party submission, e.g. as part of a PR review for `cardano-foundation/cardano-token-registry`.

### Update validation

```sh
# Confirm that the proposed update on top of the prior entry is valid:
token-metadata validate updates/19309eb9....json 19309eb9....json
```

The first argument is the *new* entry; the second is the *prior* one. This matches the upstream `token-metadata-creator validate <new> <old>` argument order.

What's checked, in addition to the single-entry rules:

- Subjects on the two entries must match.
- If the prior entry had a policy, the new one must have one too, even with `--allow-missing-policy`.
- For each attested field present in both: if the *value* changed, the new sequence number must be greater than the old. If it did not, the sequence number must not go down.
- Fields that are only added or only removed don't trigger sequence-number checks.

### Exit codes

| Exit | Meaning |
|---|---|
| 0 | Entry (or update pair) is valid. |
| non-zero | One or more validation issues; details on stderr. |

## See also

- <doc:Create>
- <doc:Query>
