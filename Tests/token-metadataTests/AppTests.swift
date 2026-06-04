import Testing
@testable import token_metadata

@Suite("App")
struct AppTests {

    @Test func commandNameIsStable() {
        #expect(App.configuration.commandName == "token-metadata")
    }

    @Test func registersAllSubcommands() {
        let names = App.configuration.subcommands.compactMap { $0.configuration.commandName }.sorted()
        #expect(names == ["create", "query", "validate", "version"])
    }
}
