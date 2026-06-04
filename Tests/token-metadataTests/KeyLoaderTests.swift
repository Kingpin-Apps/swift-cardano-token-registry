import Testing
import Foundation
@testable import token_metadata
import SwiftCardanoTokenRegistry
import SwiftCardanoCore

@Suite("KeyLoader")
struct KeyLoaderTests {

    private func writeTempFile(_ contents: String) throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("key-\(UUID().uuidString).skey")
        try contents.data(using: .utf8)!.write(to: url)
        return url
    }

    @Test func loadsRegularSigningKey() throws {
        // Carole's regular signing key from upstream test fixtures.
        let envelope = #"""
        {
          "type": "PaymentSigningKeyShelley_ed25519",
          "description": "Payment Signing Key",
          "cborHex": "5820a27a677bba62a1ab1934084fc6d820d59229a29a1d92401fd96a26ee6c072dd7"
        }
        """#
        let file = try writeTempFile(envelope)
        defer { try? FileManager.default.removeItem(at: file) }

        let signer = try KeyLoader.loadSigner(at: file.path)
        var attested = Attested(value: try WellKnown.Name("Foo"))
        try signer.signName(&attested, Subject(unchecked: "abc"))
        #expect(attested.signatures.count == 1)
        #expect(attested.signatures[0].publicKey.count == 32)
        #expect(attested.signatures[0].signature.count == 64)
    }

    @Test func loadsExtendedSigningKey() throws {
        // Alice's extended (BIP32) signing key from upstream test fixtures.
        let envelope = #"""
        {
          "type": "PaymentExtendedSigningKeyShelley_ed25519_bip32",
          "description": "Payment Signing Key",
          "cborHex": "5880807e4f00c6d7853c2c4e2da41d6047d1dded1ff4589ddcc8a6aadf71b13e6547ce73ced74b75236b3d9e143bb65104833ad3038b7739c82c4301d9ceb31ff7cdccce8b6a024f4c1d86bd44ed329885de5a6c8b73f45a407b66e030c13909f49a0c0250ec21e3c9c85c1d21fbf209a1b6610d3fa059b9ef48a68781e2d168b1ce"
        }
        """#
        let file = try writeTempFile(envelope)
        defer { try? FileManager.default.removeItem(at: file) }

        let signer = try KeyLoader.loadSigner(at: file.path)
        var attested = Attested(value: try WellKnown.Description("Hello"))
        try signer.signDescription(&attested, Subject(unchecked: "abc"))
        #expect(attested.signatures.count == 1)
    }

    @Test func rejectsMissingFile() {
        #expect(throws: (any Error).self) {
            _ = try KeyLoader.loadSigner(at: "/nonexistent/path.skey")
        }
    }

    @Test func rejectsMalformedEnvelope() throws {
        let file = try writeTempFile("not json at all")
        defer { try? FileManager.default.removeItem(at: file) }

        #expect(throws: (any Error).self) {
            _ = try KeyLoader.loadSigner(at: file.path)
        }
    }
}
