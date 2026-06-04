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

    mutating func run() async throws {
        let newEntry = try RegistryFile.load(from: URL(fileURLWithPath: file))

        let issues: [ValidationIssue]
        if let priorPath = prior {
            let oldEntry = try RegistryFile.load(from: URL(fileURLWithPath: priorPath))
            issues = validateUpdate(old: oldEntry, new: newEntry, options: .finalize)
        } else {
            issues = newEntry.validate(options: .finalize)
        }

        if issues.isEmpty {
            print("✓ \(URL(fileURLWithPath: file).lastPathComponent) is valid.")
            return
        }

        for issue in issues {
            FileHandle.standardError.write(Data("✗ \(issue.description)\n".utf8))
        }
        throw ExitCode.failure
    }
}
