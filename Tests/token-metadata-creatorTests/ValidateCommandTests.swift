import Testing
import Foundation
import ArgumentParser
@testable import token_metadata_creator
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
}
