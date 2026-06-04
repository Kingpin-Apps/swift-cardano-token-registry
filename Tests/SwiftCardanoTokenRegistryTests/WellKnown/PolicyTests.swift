import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("WellKnown.Policy")
struct PolicyTests {

    @Test func propertyName() {
        #expect(WellKnown.Policy.propertyName == Property("policy"))
    }

    @Test func parsesAlicePolicy() throws {
        let p = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        #expect(p.rawHex == Fixtures.alicePolicyHex)
        guard case .scriptAll(let all) = p.nativeScript else {
            Issue.record("Expected scriptAll, got \(p.nativeScript)")
            return
        }
        #expect(all.scripts.count == 1)
        guard case .scriptPubkey = all.scripts.first! else {
            Issue.record("Expected scriptPubkey inside scriptAll")
            return
        }
    }

    @Test func roundTripPreservesHex() throws {
        let p1 = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        let p2 = try WellKnown.Policy(nativeScript: p1.nativeScript)
        #expect(p2.rawHex == Fixtures.alicePolicyHex)
    }

    @Test func cborValueIsHexString() throws {
        let p = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        if case .string(let s) = p.cborValue {
            #expect(s == Fixtures.alicePolicyHex)
        } else {
            Issue.record("Expected .string primitive")
        }
    }

    @Test func encodesAsHexJSONString() throws {
        let p = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        let data = try JSONEncoder().encode(p)
        #expect(String(data: data, encoding: .utf8) == "\"\(Fixtures.alicePolicyHex)\"")
    }

    @Test func jsonRoundTrip() throws {
        let p = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        let data = try JSONEncoder().encode(p)
        let decoded = try JSONDecoder().decode(WellKnown.Policy.self, from: data)
        #expect(decoded == p)
    }

    @Test func rejectsInvalidHex() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Policy(hex: "not-hex")
        }
    }

    @Test func rejectsUnknownScriptTag() {
        // CBOR array [9, []] — tag 9 is not a known SimpleScript version.
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Policy(hex: "820980")
        }
    }

    @Test func rejectsTimeLockUnderTag0() throws {
        // Build a V2 script (uses invalidBefore) and re-encode as tag 0 manually — must fail.
        let timeLockHex = "8201828200581c00000000000000000000000000000000000000000000000000000000820400"
        // ^ scriptAll([scriptPubkey(28-byte-zero), invalidBefore(0)]) — V2-only
        let badHex = "8200" + String(timeLockHex.dropFirst(0))
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Policy(hex: badHex)
        }
    }

    @Test func equality() throws {
        let a = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        let b = try WellKnown.Policy(hex: Fixtures.alicePolicyHex)
        #expect(a == b)
    }
}
