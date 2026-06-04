import ArgumentParser

@main
struct App: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "token-metadata-creator",
        abstract: "Build, sign, and look up entries for the Cardano Token Registry.",
        discussion: """
        `entry`    — create or edit a draft metadata file for a subject.
        `validate` — check a single entry or an old/new update pair.
        `query`    — fetch metadata for a subject from a metadata-server.
        """,
        version: "0.1.0",
        subcommands: [EntryCommand.self, ValidateCommand.self, QueryCommand.self],
        defaultSubcommand: nil
    )
}
