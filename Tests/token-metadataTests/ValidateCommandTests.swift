import Testing
import Foundation
import ArgumentParser
@testable import token_metadata
import SwiftCardanoTokenRegistry

@Suite("ValidateCommand")
struct ValidateCommandTests {

    @Test func parsesSingleFile() throws {
        let cmd = try ValidateCommand.parse(["entry.json"])
        #expect(cmd.file == "entry.json")
        #expect(cmd.prior == nil)
    }

    @Test func parsesUpdatePair() throws {
        let cmd = try ValidateCommand.parse(["new.json", "old.json"])
        #expect(cmd.file == "new.json")
        #expect(cmd.prior == "old.json")
    }

    @Test func runRejectsMissingFile() async {
        var cmd: ValidateCommand
        do {
            cmd = try ValidateCommand.parse(["/nonexistent/path.json"])
        } catch {
            Issue.record("Parse failed: \(error)")
            return
        }
        await #expect(throws: (any Error).self) {
            try await cmd.run()
        }
    }

    @Test func rejectsEntryWithoutPolicyUnlessAllowed() async throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("validate-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }
        let entry = GoguenRegistryEntry(
            subject: try Subject(String(repeating: "a", count: 56)),
            name: Attested(value: try WellKnown.Name("USDC")),
            description: Attested(value: try WellKnown.Description("x")))
        try RegistryFile.save(entry, to: file)

        var strict = try ValidateCommand.parse([file.path])
        await #expect(throws: ExitCode.failure) { try await strict.run() }
        var allowed = try ValidateCommand.parse([file.path, "--allow-missing-policy"])
        try await allowed.run()
    }
}
