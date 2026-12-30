import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("RegistryFile")
struct RegistryFileTests {

    private func tempDir() throws -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("token-registry-test-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    @Test func maxBytesConstant() {
        #expect(RegistryFile.maxBytes == 380_000)
    }

    @Test func canonicalURLAppendsJsonExtension() {
        let url = RegistryFile.canonicalURL(for: Fixtures.aliceSubject, in: URL(fileURLWithPath: "/tmp"))
        #expect(url.lastPathComponent == "\(Fixtures.aliceSubject.value).json")
    }

    @Test func draftURLAppendsJsonDraftExtension() {
        let url = RegistryFile.draftURL(for: Fixtures.aliceSubject, in: URL(fileURLWithPath: "/tmp"))
        #expect(url.lastPathComponent == "\(Fixtures.aliceSubject.value).json.draft")
    }

    @Test func saveLoadRoundTrip() throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let entry = try Fixtures.aliceEntry(signed: true)
        let url = RegistryFile.canonicalURL(for: Fixtures.aliceSubject, in: dir)
        try RegistryFile.save(entry, to: url)
        let loaded = try RegistryFile.load(from: url)

        #expect(loaded.subject == entry.subject)
        #expect(loaded.policy == entry.policy)
        #expect(loaded.name?.value == entry.name?.value)
    }

    @Test func loadRejectsOversizeFile() throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let url = dir.appendingPathComponent("big.json")
        let big = Data(repeating: 0x20, count: RegistryFile.maxBytes + 1)
        try big.write(to: url)

        #expect(throws: TokenRegistryError.self) {
            _ = try RegistryFile.load(from: url)
        }
    }

    @Test func checkFileNameAcceptsCanonical() {
        let url = URL(fileURLWithPath: "/tmp/\(Fixtures.aliceSubject.value).json")
        #expect(RegistryFile.checkFileName(url, matches: Fixtures.aliceSubject) == nil)
    }

    @Test func checkFileNameAcceptsDraft() {
        let url = URL(fileURLWithPath: "/tmp/\(Fixtures.aliceSubject.value).json.draft")
        #expect(RegistryFile.checkFileName(url, matches: Fixtures.aliceSubject) == nil)
    }

    @Test func checkFileNameRejectsMismatch() {
        let url = URL(fileURLWithPath: "/tmp/wrong-subject.json")
        let issue = RegistryFile.checkFileName(url, matches: Fixtures.aliceSubject)
        #expect(issue != nil)
    }

    @Test func finalizeRenamesDraftFile() throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let entry = try Fixtures.aliceEntry(signed: true)
        let draftURL = RegistryFile.draftURL(for: Fixtures.aliceSubject, in: dir)
        try RegistryFile.save(entry, to: draftURL)

        let finalURL = try RegistryFile.finalize(draftAt: draftURL)
        #expect(FileManager.default.fileExists(atPath: finalURL.path))
        #expect(!FileManager.default.fileExists(atPath: draftURL.path))
        #expect(finalURL.lastPathComponent == "\(Fixtures.aliceSubject.value).json")
    }

    @Test func finalizeOverwritesExistingCanonical() throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let canonical = RegistryFile.canonicalURL(for: Fixtures.aliceSubject, in: dir)
        try "{}".data(using: .utf8)!.write(to: canonical)

        let entry = try Fixtures.aliceEntry(signed: true)
        let draft = RegistryFile.draftURL(for: Fixtures.aliceSubject, in: dir)
        try RegistryFile.save(entry, to: draft)

        let final = try RegistryFile.finalize(draftAt: draft)
        let reloaded = try RegistryFile.load(from: final)
        #expect(reloaded.name?.value == entry.name?.value)
    }

    @Test func finalizeWithoutDraftKeepsCanonical() throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let canonical = RegistryFile.canonicalURL(for: Fixtures.aliceSubject, in: dir)
        try RegistryFile.save(try Fixtures.aliceEntry(), to: canonical)

        #expect(throws: CocoaError.self) {
            _ = try RegistryFile.finalize(draftAt: RegistryFile.draftURL(for: Fixtures.aliceSubject, in: dir))
        }
        #expect(try RegistryFile.load(from: canonical).name?.value.value == "ギル")
    }

    @Test func finalizeRejectsFileThatIsNotADraft() throws {
        let dir = try tempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let other = dir.appendingPathComponent("notes")
        let json = dir.appendingPathComponent("notes.json")
        try Data("keep".utf8).write(to: other)
        try Data("{}".utf8).write(to: json)

        #expect(throws: TokenRegistryError.self) { _ = try RegistryFile.finalize(draftAt: json) }
        #expect(try Data(contentsOf: other) == Data("keep".utf8))
        #expect(FileManager.default.fileExists(atPath: json.path))
    }

    @Test func loadStopsReadingPastTheLimit() {
        #expect(throws: TokenRegistryError.self) {
            _ = try RegistryFile.load(from: URL(fileURLWithPath: "/dev/zero"))
        }
    }
}
