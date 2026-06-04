import ArgumentParser

struct VersionCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "version",
        abstract: "Print the current version."
    )

    func run() async throws {
        print(Version.number)
    }
}
