import Testing
import Foundation
import ArgumentParser
@testable import token_metadata_creator

@Suite("QueryCommand")
struct QueryCommandTests {

    @Test func defaultsToMainnetEndpoint() throws {
        let cmd = try QueryCommand.parse(["abc"])
        #expect(cmd.endpoint == "mainnet")
        #expect(cmd.skipValidation == false)
    }

    @Test func acceptsCustomEndpointURL() throws {
        let cmd = try QueryCommand.parse(["abc", "--endpoint", "https://custom.example.com"])
        #expect(cmd.endpoint == "https://custom.example.com")
    }

    @Test func acceptsSkipValidationFlag() throws {
        let cmd = try QueryCommand.parse(["abc", "--skip-validation"])
        #expect(cmd.skipValidation == true)
    }
}
