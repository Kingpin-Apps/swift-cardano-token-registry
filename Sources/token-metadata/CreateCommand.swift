import ArgumentParser
import Foundation
import SwiftCardanoTokenRegistry

struct CreateCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "create",
        abstract: "Create or edit a draft metadata entry."
    )

    @Argument(help: "The asset subject (policyId || assetNameHex), 56–120 hex chars.")
    var subject: String

    @Flag(name: .long, help: "Create a fresh draft for this subject.")
    var `init`: Bool = false

    @Option(name: [.short, .long], help: "Set the `name` field (1–50 UTF-16 chars).")
    var name: String?

    @Option(name: [.short, .long], help: "Set the `description` field (≤500 chars).")
    var description: String?

    @Option(name: [.short, .long], help: "Set the `ticker` field (2–9 chars).")
    var ticker: String?

    @Option(name: [.short, .long], help: "Set the `url` field (https only).")
    var url: String?

    @Option(name: [.short, .long], help: "Path to a PNG to set as the `logo` field.")
    var logo: String?

    @Option(help: "Set the `decimals` field (0–255).")
    var decimals: Int?

    @Option(name: [.short, .long], help: "Policy: base16 CBOR hex string.")
    var policy: String?

    @Option(name: [.customShort("a"), .long], help: "Sign with this key; attests all present fields unless --attest-* flags narrow.")
    var attest: String?

    @Flag(name: [.customShort("N"), .long], help: "Limit attestation to `name`.")
    var attestName: Bool = false
    @Flag(name: [.customShort("D"), .long], help: "Limit attestation to `description`.")
    var attestDescription: Bool = false
    @Flag(name: [.customShort("T"), .long], help: "Limit attestation to `ticker`.")
    var attestTicker: Bool = false
    @Flag(name: [.customShort("U"), .long], help: "Limit attestation to `url`.")
    var attestUrl: Bool = false
    @Flag(name: [.customShort("L"), .long], help: "Limit attestation to `logo`.")
    var attestLogo: Bool = false
    @Flag(name: .long, help: "Limit attestation to `decimals`.")
    var attestDecimals: Bool = false

    @Flag(name: [.short, .long], help: "Validate and rename `<subject>.json.draft` to `<subject>.json`.")
    var finalize: Bool = false

    @Flag(name: .long, help: "With --finalize, accept an entry with no policy (for a token minted by a Plutus script).")
    var allowMissingPolicy: Bool = false

    @Option(name: .long, help: "Working directory (defaults to CWD).")
    var directory: String?

    mutating func run() async throws {
        let subjectValue = try Subject(subject)
        let dir = URL(fileURLWithPath: directory ?? FileManager.default.currentDirectoryPath)
        let draftURL = RegistryFile.draftURL(for: subjectValue, in: dir)

        var entry: GoguenRegistryEntry
        if `init` {
            entry = GoguenRegistryEntry(subject: subjectValue)
            try RegistryFile.save(entry, to: draftURL)
            print("Initialised draft: \(draftURL.lastPathComponent)")
        } else {
            entry = try RegistryFile.load(from: draftURL)
        }

        if let name = name {
            entry.name = try applyValue(WellKnown.Name(name), into: entry.name)
        }
        if let description = description {
            entry.description = try applyValue(WellKnown.Description(description), into: entry.description)
        }
        if let ticker = ticker {
            entry.ticker = try applyValue(WellKnown.Ticker(ticker), into: entry.ticker)
        }
        if let url = url {
            entry.url = try applyValue(WellKnown.Url(url), into: entry.url)
        }
        if let logoPath = logo {
            let bytes = try Data(contentsOf: URL(fileURLWithPath: logoPath))
            entry.logo = try applyValue(WellKnown.Logo(data: bytes), into: entry.logo)
        }
        if let decimals = decimals {
            entry.decimals = try applyValue(WellKnown.Decimals(decimals), into: entry.decimals)
        }
        if let policy = policy {
            entry.policy = try PolicyLoader.load(from: policy)
        }

        if let attestPath = attest {
            let signer = try KeyLoader.loadSigner(at: attestPath)
            try attestFields(signer: signer, entry: &entry, subject: subjectValue)
        }

        try RegistryFile.save(entry, to: draftURL)

        if finalize {
            let issues = entry.validate(options: EntryValidationOptions(
                requireMinimumFields: true, allowMissingPolicy: allowMissingPolicy))
            guard issues.isEmpty else {
                for issue in issues {
                    FileHandle.standardError.write(Data("✗ \(issue.description)\n".utf8))
                }
                throw ExitCode.failure
            }
            let final = try RegistryFile.finalize(draftAt: draftURL)
            print("Finalised: \(final.lastPathComponent)")
        }
    }

    private func applyValue<P: WellKnownProperty>(
        _ value: P,
        into existing: Attested<P>?
    ) throws -> Attested<P> {
        guard var current = existing else {
            return Attested(value: value)
        }
        if try value.isSigned(as: current.value) {
            return current   // idempotent edit; don't churn sequence/signatures
        }
        current.value = value
        current.sequenceNumber = try current.sequenceNumber.next()
        current.signatures = []  // value changed → invalidate any prior attestations
        return current
    }

    private func attestFields(
        signer: KeyLoader.Signer,
        entry: inout GoguenRegistryEntry,
        subject: Subject
    ) throws {
        let perFieldFlags = [attestName, attestDescription, attestTicker, attestUrl, attestLogo, attestDecimals]
        let narrowed = perFieldFlags.contains(true)

        if (!narrowed || attestName), entry.name != nil {
            try signer.signName(&entry.name!, subject)
        }
        if (!narrowed || attestDescription), entry.description != nil {
            try signer.signDescription(&entry.description!, subject)
        }
        if (!narrowed || attestTicker), entry.ticker != nil {
            try signer.signTicker(&entry.ticker!, subject)
        }
        if (!narrowed || attestUrl), entry.url != nil {
            try signer.signUrl(&entry.url!, subject)
        }
        if (!narrowed || attestLogo), entry.logo != nil {
            try signer.signLogo(&entry.logo!, subject)
        }
        if (!narrowed || attestDecimals), entry.decimals != nil {
            try signer.signDecimals(&entry.decimals!, subject)
        }
    }
}
