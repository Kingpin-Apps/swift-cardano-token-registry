import Testing
@testable import token_metadata_creator

@Suite("App")
struct AppTests {

    @Test func commandNameIsStable() {
        #expect(App.configuration.commandName == "token-metadata-creator")
    }

    @Test func registersThreeSubcommands() {
        let names = App.configuration.subcommands.compactMap { $0.configuration.commandName }.sorted()
        #expect(names == ["entry", "query", "validate"])
    }
}
