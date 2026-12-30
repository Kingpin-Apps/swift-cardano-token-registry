import Testing
import Foundation
import ArgumentParser
@testable import token_metadata
import SwiftCardanoTokenRegistry

@Suite("CreateCommand")
struct CreateCommandTests {

    private let aliceSubject = "19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0"
    private let alicePolicyHex =
        "82008201818200581c2b0c33e73d2a70733edc971d19e2cafbada1692db2d35e7dc9453df2"
    private let aliceSkeyJSON = #"""
    {
      "type": "PaymentExtendedSigningKeyShelley_ed25519_bip32",
      "description": "Payment Signing Key",
      "cborHex": "5880807e4f00c6d7853c2c4e2da41d6047d1dded1ff4589ddcc8a6aadf71b13e6547ce73ced74b75236b3d9e143bb65104833ad3038b7739c82c4301d9ceb31ff7cdccce8b6a024f4c1d86bd44ed329885de5a6c8b73f45a407b66e030c13909f49a0c0250ec21e3c9c85c1d21fbf209a1b6610d3fa059b9ef48a68781e2d168b1ce"
    }
    """#

    private func tempDir() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("tmc-entry-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    @Test func parsesBasicArgs() throws {
        let cmd = try CreateCommand.parse(["abc", "--name", "Foo", "--init"])
        #expect(cmd.subject == "abc")
        #expect(cmd.name == "Foo")
        #expect(cmd.`init` == true)
        #expect(cmd.finalize == false)
    }

    @Test func parsesShortAttestationFlags() throws {
        let cmd = try CreateCommand.parse(["abc", "-N", "-T"])
        #expect(cmd.attestName == true)
        #expect(cmd.attestTicker == true)
        #expect(cmd.attestUrl == false)
    }

    @Test func initCreatesDraftFile() async throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        var cmd = try CreateCommand.parse([aliceSubject, "--init", "--directory", dir.path])
        try await cmd.run()

        let draftURL = dir.appendingPathComponent("\(aliceSubject).json.draft")
        #expect(FileManager.default.fileExists(atPath: draftURL.path))
        let loaded = try RegistryFile.load(from: draftURL)
        #expect(loaded.subject == (try Subject(aliceSubject)))
        #expect(loaded.name == nil)
    }

    @Test func fullCreateSignFinalize() async throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let skeyURL = dir.appendingPathComponent("alice.skey")
        try Data(aliceSkeyJSON.utf8).write(to: skeyURL)

        var initCmd = try CreateCommand.parse(
            [aliceSubject, "--init", "--directory", dir.path]
        )
        try await initCmd.run()

        var fieldsCmd = try CreateCommand.parse([
            aliceSubject,
            "--name", "ギル",
            "--description", "Final Fantasy currency.",
            "--policy", alicePolicyHex,
            "--directory", dir.path
        ])
        try await fieldsCmd.run()

        var attestCmd = try CreateCommand.parse([
            aliceSubject,
            "--attest", skeyURL.path,
            "--directory", dir.path
        ])
        try await attestCmd.run()

        var finalCmd = try CreateCommand.parse([
            aliceSubject,
            "--finalize",
            "--directory", dir.path
        ])
        try await finalCmd.run()

        let finalURL = dir.appendingPathComponent("\(aliceSubject).json")
        let entry = try RegistryFile.load(from: finalURL)
        #expect(entry.name?.value.value == "ギル")
        #expect(entry.description?.value.value == "Final Fantasy currency.")
        #expect(entry.name?.signatures.count == 1)
        #expect(entry.description?.signatures.count == 1)
        #expect(entry.validate(options: .finalize) == [])
    }

    @Test func valueChangeInvalidatesExistingSignatures() async throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let skeyURL = dir.appendingPathComponent("alice.skey")
        try Data(aliceSkeyJSON.utf8).write(to: skeyURL)

        var initCmd = try CreateCommand.parse(
            [aliceSubject, "--init", "--directory", dir.path]
        )
        try await initCmd.run()

        var setName = try CreateCommand.parse(
            [aliceSubject, "--name", "Original", "--directory", dir.path]
        )
        try await setName.run()

        var attest = try CreateCommand.parse(
            [aliceSubject, "--attest", skeyURL.path, "--directory", dir.path]
        )
        try await attest.run()

        let draftURL = dir.appendingPathComponent("\(aliceSubject).json.draft")
        let signed = try RegistryFile.load(from: draftURL)
        #expect(signed.name?.signatures.count == 1)

        var changeName = try CreateCommand.parse(
            [aliceSubject, "--name", "ChangedName", "--directory", dir.path]
        )
        try await changeName.run()

        let after = try RegistryFile.load(from: draftURL)
        #expect(after.name?.value.value == "ChangedName")
        #expect(after.name?.signatures.count == 0)
    }

    @Test func valueChangeAutoBumpsSequenceNumber() async throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        var initCmd = try CreateCommand.parse(
            [aliceSubject, "--init", "--directory", dir.path]
        )
        try await initCmd.run()

        var setName = try CreateCommand.parse(
            [aliceSubject, "--name", "First", "--directory", dir.path]
        )
        try await setName.run()

        let draftURL = dir.appendingPathComponent("\(aliceSubject).json.draft")
        let first = try RegistryFile.load(from: draftURL)
        #expect(first.name?.sequenceNumber == SequenceNumber(0))

        var changeName = try CreateCommand.parse(
            [aliceSubject, "--name", "Second", "--directory", dir.path]
        )
        try await changeName.run()

        let second = try RegistryFile.load(from: draftURL)
        #expect(second.name?.sequenceNumber == SequenceNumber(1))

        // Idempotent edit (same value) must NOT bump again.
        var sameName = try CreateCommand.parse(
            [aliceSubject, "--name", "Second", "--directory", dir.path]
        )
        try await sameName.run()
        let third = try RegistryFile.load(from: draftURL)
        #expect(third.name?.sequenceNumber == SequenceNumber(1))
    }

    @Test func changeAtMaximumSequenceNumberThrows() async throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let draftURL = dir.appendingPathComponent("\(aliceSubject).json.draft")
        let entry = GoguenRegistryEntry(
            subject: try Subject(aliceSubject),
            name: Attested(value: try WellKnown.Name("A"), sequenceNumber: SequenceNumber(Int.max)))
        try RegistryFile.save(entry, to: draftURL)

        var change = try CreateCommand.parse([aliceSubject, "--name", "B", "--directory", dir.path])
        await #expect(throws: TokenRegistryError.self) { try await change.run() }
        #expect(try RegistryFile.load(from: draftURL).name?.value.value == "A")
    }

    @Test func changeOfUnicodeFormIsAnEdit() async throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        var create = try CreateCommand.parse([aliceSubject, "--init", "--name", "Caf\u{e9}", "--directory", dir.path])
        try await create.run()
        var change = try CreateCommand.parse([aliceSubject, "--name", "Cafe\u{301}", "--directory", dir.path])
        try await change.run()

        let entry = try RegistryFile.load(from: dir.appendingPathComponent("\(aliceSubject).json.draft"))
        #expect(entry.name?.value.value.unicodeScalars.count == 5)
        #expect(entry.name?.sequenceNumber == SequenceNumber(1))
    }

    @Test func finalizeNeedsAPolicyUnlessAllowed() async throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }
        let finalURL = dir.appendingPathComponent("\(aliceSubject).json")

        let arguments = [aliceSubject, "--finalize", "--directory", dir.path]
        var create = try CreateCommand.parse(arguments + ["--init", "--name", "A", "--description", "B"])
        await #expect(throws: ExitCode.failure) { try await create.run() }
        #expect(!FileManager.default.fileExists(atPath: finalURL.path))

        var allowed = try CreateCommand.parse(arguments + ["--allow-missing-policy"])
        try await allowed.run()
        #expect(FileManager.default.fileExists(atPath: finalURL.path))
    }
}
