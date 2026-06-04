import Testing
import ArgumentParser
@testable import token_metadata

@Suite("VersionCommand")
struct VersionCommandTests {

    @Test func parses() throws {
        _ = try VersionCommand.parse([])
    }

    @Test func versionStringIsNonEmptyAndSemVerShaped() {
        #expect(!Version.number.isEmpty)
        // Loose SemVer-ish check — three dot-separated numeric parts.
        let parts = Version.number.split(separator: ".")
        #expect(parts.count >= 2)
        #expect(parts.allSatisfy { Int($0) != nil })
    }
}
