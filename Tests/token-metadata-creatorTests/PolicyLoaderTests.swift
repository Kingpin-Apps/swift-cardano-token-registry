import Testing
import Foundation
@testable import token_metadata_creator
import SwiftCardanoTokenRegistry

@Suite("PolicyLoader")
struct PolicyLoaderTests {

    private let aliceHex =
        "82008201818200581c2b0c33e73d2a70733edc971d19e2cafbada1692db2d35e7dc9453df2"

    @Test func loadsFromInlineHex() throws {
        let policy = try PolicyLoader.load(from: aliceHex)
        #expect(policy.rawHex == aliceHex)
    }

    @Test func rejectsInvalidHex() {
        #expect(throws: (any Error).self) {
            _ = try PolicyLoader.load(from: "not-hex")
        }
    }

    @Test func rejectsFilePathArgumentForNow() throws {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("policy-loader-\(UUID().uuidString).json")
        try Data("{}".utf8).write(to: tmp)
        defer { try? FileManager.default.removeItem(at: tmp) }

        #expect(throws: TokenRegistryError.self) {
            _ = try PolicyLoader.load(from: tmp.path)
        }
    }
}
