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

    @Test(arguments: ["q", "0"])
    func rejectsTrailingHalfByte(_ digit: String) {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Policy(hex: Fixtures.alicePolicyHex + digit)
        }
    }

    @Test func rejectsSignInHex() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Policy(hex: "82+0" + Fixtures.alicePolicyHex.dropFirst(4))
        }
    }

    private static let signature = "8200581c2b0c33e73d2a70733edc971d19e2cafbada1692db2d35e7dc9453df2"

    /// A policy of `all` scripts, `depth` deep, the innermost a signature.
    private static func nested(_ depth: Int) -> String {
        "8200" + String(repeating: "820181", count: depth - 1) + signature
    }

    @Test func readsDeepestAllowedPolicy() throws {
        let policy = try WellKnown.Policy(hex: Self.nested(WellKnown.Policy.maxDepth))
        #expect(try policy.evaluate(against: []) == false)
        #expect(try policy.nativeScript.scriptHash().payload.count == 28)
        #expect(try WellKnown.Policy(nativeScript: policy.nativeScript) == policy)
    }

    @Test(arguments: [WellKnown.Policy.maxDepth + 1, 20_000])
    func rejectsDeeperPolicy(_ depth: Int) throws {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Policy(hex: Self.nested(depth))
        }
        let script = try NativeScript.fromCBOR(data: Data(hexString: String(Self.nested(depth).dropFirst(4)))!)
        #expect(throws: TokenRegistryError.self) { _ = try WellKnown.Policy(nativeScript: script) }
    }

    /// The ledger hashes a script over the bytes it was written in.
    @Test(arguments: ["82019f\(signature)ff", "9f0181\(signature)ff", "820198018200581c2b0c33e73d2a70733edc971d19e2cafbada1692db2d35e7dc9453df2"])
    func policyIdIsOfTheScriptAsWritten(_ script: String) throws {
        let id = try NativeScript.fromCBOR(data: Data(hexString: script)!).scriptHash()
        #expect(try WellKnown.Policy(hex: "8200" + script).nativeScript.scriptHash() == id)
        #expect(id.payload.toHex != Fixtures.aliceSubject.value)
    }

    @Test(arguments: ["9f00820181\(signature)ff", "98020082018" + "1\(signature)", "821800820181\(signature)"])
    func readsWrapperHoweverItsLengthsAreWritten(_ hex: String) throws {
        #expect(try WellKnown.Policy(hex: hex).nativeScript.scriptHash().payload.toHex == Fixtures.aliceSubject.value)
    }

    @Test(arguments: [
        "", "82", "8200", "9f00", "9f00ff", "8100", "8300820181\(signature)", "9f00820181\(signature)",
        "8200820181\(signature)00", "9f00820181\(signature)ffff", "8220820181\(signature)", "821f820181\(signature)",
        "9b", "a200820181\(signature)",
    ])
    func rejectsMalformedPolicy(_ hex: String) {
        #expect(throws: (any Error).self) { _ = try WellKnown.Policy(hex: hex) }
    }
}
