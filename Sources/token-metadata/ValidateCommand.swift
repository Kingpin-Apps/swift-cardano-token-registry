import ArgumentParser
import Foundation
import SwiftCardanoTokenRegistry

struct ValidateCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "validate",
        abstract: "Validate a metadata entry or an old/new update pair."
    )

    @Argument(help: "Path to the entry to validate (treated as the `new` entry if a second path is given).")
    var file: String

    @Argument(help: "Optional path to the prior entry; when present, the file is validated as an update.")
    var prior: String?

    @Flag(name: .long, help: "Accept an entry with no policy (for a token minted by a Plutus script).")
    var allowMissingPolicy: Bool = false

    mutating func run() async throws {
        let newEntry = try RegistryFile.load(from: URL(fileURLWithPath: file))

        let options = EntryValidationOptions(requireMinimumFields: true, allowMissingPolicy: allowMissingPolicy)
        let issues: [ValidationIssue]
        if let priorPath = prior {
            let oldEntry = try RegistryFile.load(from: URL(fileURLWithPath: priorPath))
            issues = validateUpdate(old: oldEntry, new: newEntry, options: options)
        } else {
            issues = newEntry.validate(options: options)
        }

        if issues.isEmpty {
            let note = newEntry.policy == nil ? " It has no policy, so nothing shows who wrote it." : ""
            print("✓ \(URL(fileURLWithPath: file).lastPathComponent) is valid.\(note)")
            return
        }

        for issue in issues {
            FileHandle.standardError.write(Data("✗ \(issue.description)\n".utf8))
        }
        throw ExitCode.failure
    }
}
