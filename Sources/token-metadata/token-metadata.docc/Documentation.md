# ``token_metadata``

Command-line tool for building, validating, and looking up Cardano Token Registry entries.

## Overview

`token-metadata` is a Swift port of input-output-hk's [`token-metadata-creator`](https://github.com/input-output-hk/offchain-metadata-tools/tree/master/token-metadata-creator), with an added `query` subcommand for live registry lookups. It exists primarily because the upstream Haskell binary doesn't run on macOS — this one builds with Swift Package Manager and runs anywhere SPM does.

### Build & install

```sh
swift build -c release
cp .build/release/token-metadata ~/.local/bin/
```

Or from a Justfile in a multi-target setup, see the package's `Justfile`.

### Three subcommands

```
token-metadata create <subject>      # build & sign a draft → finalise to <subject>.json
token-metadata validate <file>       # check a single entry, or an old/new update pair
token-metadata query <subject>       # fetch from the metadata-server (mainnet by default)
```

Use `--help` on the root or any subcommand for the full flag list.

### End-to-end walkthrough

```sh
SUBJECT="19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0"
POLICY="82008201818200581c2b0c33e73d2a70733edc971d19e2cafbada1692db2d35e7dc9453df2"

# 1. Initialise a draft for this subject.
token-metadata create "$SUBJECT" --init

# 2. Set the required fields.
token-metadata create "$SUBJECT" \
    --name "ギル" \
    --description "The currency in all of the Final Fantasy games." \
    --policy "$POLICY"

# 3. Attest with the policy's signing key.
token-metadata create "$SUBJECT" --attest policy.skey

# 4. Validate + rename .draft → final .json.
token-metadata create "$SUBJECT" --finalize

# 5. Sanity-check the finalised file.
token-metadata validate "$SUBJECT.json"

# 6. After submission to the registry, fetch it back.
token-metadata query "$SUBJECT"
```

## Topics

### Commands

- <doc:Create>
- <doc:Validate>
- <doc:Query>
