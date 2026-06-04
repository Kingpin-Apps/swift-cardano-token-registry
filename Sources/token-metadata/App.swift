import ArgumentParser

@main
struct App: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "token-metadata",
        abstract: "Build, sign, and look up entries for the Cardano Token Registry.",
        discussion: """
        `create`   — create or edit a draft metadata file for a subject.
        `validate` — check a single entry or an old/new update pair.
        `query`    — fetch metadata for a subject from a metadata-server.
        `version`  — print the current version.
        """,
        version: Version.number,
        subcommands: [CreateCommand.self, ValidateCommand.self, QueryCommand.self, VersionCommand.self],
        defaultSubcommand: nil
    )
}
