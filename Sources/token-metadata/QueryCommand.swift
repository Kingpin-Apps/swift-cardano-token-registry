import ArgumentParser
import Foundation
import SwiftCardanoTokenRegistry
import SwiftCardanoTokenRegistryClient

struct QueryCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "query",
        abstract: "Fetch an entry from a metadata-server."
    )

    @Argument(help: "The asset subject (policyId || assetNameHex).")
    var subject: String

    @Option(name: .long, help: "Endpoint: mainnet | preprod | preview | https URL (http allowed only for localhost). Default: mainnet.")
    var endpoint: String = "mainnet"

    @Flag(name: .long, help: "Skip post-fetch validation.")
    var skipValidation: Bool = false

    mutating func run() async throws {
        let baseURL = try resolveEndpoint(endpoint)
        let client = RegistryClient(baseURL: baseURL)

        let subjectValue = try Subject(subject)
        guard let entry = try await client.fetchEntry(subject: subjectValue) else {
            FileHandle.standardError.write(Data("No entry on \(baseURL.host ?? "registry") for \(subject)\n".utf8))
            throw ExitCode.failure
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        let data = try encoder.encode(entry)
        if let s = String(data: data, encoding: .utf8) {
            print(s)
        }

        if !skipValidation {
            let issues = entry.validate(options: .lenient)
            if issues.isEmpty {
                FileHandle.standardError.write(Data("\nValidation: ✓ all attestations + policy match\n".utf8))
            } else {
                FileHandle.standardError.write(Data("\nValidation: \(issues.count) issue(s)\n".utf8))
                for issue in issues {
                    FileHandle.standardError.write(Data("  • \(issue.description)\n".utf8))
                }
            }
        }
    }

    private func resolveEndpoint(_ raw: String) throws -> URL {
        switch raw.lowercased() {
        case "mainnet": return Endpoint.mainnet
        case "preprod": return Endpoint.preprod
        case "preview": return Endpoint.preview
        default:
            guard let url = URL(string: raw), let scheme = url.scheme?.lowercased() else {
                throw ValidationError("--endpoint must be one of mainnet/preprod/preview or a valid URL, got '\(raw)'")
            }
            let isLocalhost = ["localhost", "127.0.0.1", "::1"].contains(url.host?.lowercased() ?? "")
            switch (scheme, isLocalhost) {
            case ("https", _), ("http", true):
                return url
            default:
                throw ValidationError(
                    "--endpoint must use https (http allowed only for localhost), got '\(scheme)://\(url.host ?? "")'"
                )
            }
        }
    }
}
