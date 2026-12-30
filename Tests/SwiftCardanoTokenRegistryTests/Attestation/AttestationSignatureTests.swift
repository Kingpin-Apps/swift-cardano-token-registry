import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

@Suite("AttestationSignature")
struct AttestationSignatureTests {

    @Test func storesBytesVerbatim() {
        let pub = Data(repeating: 0xAA, count: 32)
        let sig = Data(repeating: 0xBB, count: 64)
        let a = AttestationSignature(publicKey: pub, signature: sig)
        #expect(a.publicKey == pub)
        #expect(a.signature == sig)
    }

    @Test func encodesAsHexKeyedObject() throws {
        let pub = Data(repeating: 0xAB, count: 4)
        let sig = Data(repeating: 0xCD, count: 4)
        let a = AttestationSignature(publicKey: pub, signature: sig)
        let data = try JSONEncoder().encode(a)
        let str = String(data: data, encoding: .utf8) ?? ""
        #expect(str.contains("\"publicKey\":\"abababab\""))
        #expect(str.contains("\"signature\":\"cdcdcdcd\""))
    }

    @Test func decodesFromHexKeyedObject() throws {
        let json = #"{"publicKey":"abababab","signature":"cdcdcdcd"}"#
        let data = json.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(AttestationSignature.self, from: data)
        #expect(decoded.publicKey == Data([0xAB, 0xAB, 0xAB, 0xAB]))
        #expect(decoded.signature == Data([0xCD, 0xCD, 0xCD, 0xCD]))
    }

    @Test func rejectsInvalidPublicKeyHex() {
        let json = #"{"publicKey":"zzzz","signature":"cdcd"}"#
        let data = json.data(using: .utf8)!
        #expect(throws: (any Error).self) {
            _ = try JSONDecoder().decode(AttestationSignature.self, from: data)
        }
    }

    @Test func rejectsInvalidSignatureHex() {
        let json = #"{"publicKey":"abcd","signature":"!!!"}"#
        let data = json.data(using: .utf8)!
        #expect(throws: (any Error).self) {
            _ = try JSONDecoder().decode(AttestationSignature.self, from: data)
        }
    }

    @Test func jsonRoundTrip() throws {
        let original = AttestationSignature(
            publicKey: Data(repeating: 0x11, count: 32),
            signature: Data(repeating: 0x22, count: 64)
        )
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(AttestationSignature.self, from: data)
        #expect(decoded == original)
    }

    @Test(arguments: ["abc", "abcdz", "+0", "0xab", " ab ", "\u{FF11}1"])
    func rejectsLooseHex(_ hex: String) {
        for (key, signature) in [(hex, "abcd"), ("abcd", hex)] {
            #expect(throws: TokenRegistryError.self) {
                _ = try JSONDecoder().decode(
                    AttestationSignature.self,
                    from: Data(#"{"publicKey":"\#(key)","signature":"\#(signature)"}"#.utf8))
            }
        }
    }

    @Test func acceptsUppercaseHex() throws {
        let decoded = try JSONDecoder().decode(
            AttestationSignature.self, from: Data(#"{"publicKey":"ABcd","signature":"09aF"}"#.utf8))
        #expect(decoded.publicKey == Data([0xAB, 0xCD]))
        #expect(decoded.signature == Data([0x09, 0xAF]))
    }
}
