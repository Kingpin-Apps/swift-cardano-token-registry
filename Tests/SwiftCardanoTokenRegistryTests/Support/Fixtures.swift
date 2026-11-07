import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

/// Shared test fixtures, drawn from upstream
/// input-output-hk/offchain-metadata-tools/token-metadata-creator/test/index.spec.js.

enum Fixtures {
    // 1-pixel PNG, base64-encoded.
    static let smallestPNGBase64 =
        "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABAQMAAAAl21bKAAAAA1BMVEX/AAAZ4gk3AAAAAXRSTLMAQObYZgAAAApJREFUCJljYAAAAAIAAeIhvDMAAAAASUVORK5CYII="

    // Alice: 28-byte subject = policyId (empty asset name); extended (BIP32) signing key.
    static let aliceSubject = try! Subject("19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0")
    static let alicePolicyHex =
        "82008201818200581c2b0c33e73d2a70733edc971d19e2cafbada1692db2d35e7dc9453df2"
    static let aliceExtPayloadHex =
        "807e4f00c6d7853c2c4e2da41d6047d1dded1ff4589ddcc8a6aadf71b13e6547" +
        "ce73ced74b75236b3d9e143bb65104833ad3038b7739c82c4301d9ceb31ff7cd" +
        "ccce8b6a024f4c1d86bd44ed329885de5a6c8b73f45a407b66e030c13909f49a" +
        "0c0250ec21e3c9c85c1d21fbf209a1b6610d3fa059b9ef48a68781e2d168b1ce"

    // Carole: regular Shelley Ed25519 signing key (32-byte raw seed).
    static let caroleSubject = try! Subject("b78a3dd6ce08fc78cdff0aa8637a3e2a4527b91721180fd6728ae9d3")
    static let caroleSeedHex =
        "a27a677bba62a1ab1934084fc6d820d59229a29a1d92401fd96a26ee6c072dd7"

    static func aliceSigningKey() throws -> PaymentExtendedSigningKey {
        try PaymentExtendedSigningKey(
            payload: Data(hexString: aliceExtPayloadHex)!,
            type: PaymentExtendedSigningKey.TYPE,
            description: PaymentExtendedSigningKey.DESCRIPTION
        )
    }

    static func caroleSigningKey() -> PaymentSigningKey {
        PaymentSigningKey(
            payload: Data(hexString: caroleSeedHex)!,
            type: PaymentSigningKey.TYPE,
            description: PaymentSigningKey.DESCRIPTION
        )
    }

    /// A fully-signed alice entry with name + description (the minimum for `--finalize`).
    static func aliceEntry(signed: Bool = true) throws -> GoguenRegistryEntry {
        var name = Attested(value: try WellKnown.Name("ギル"))
        var desc = Attested(value: try WellKnown.Description("Currency."))
        if signed {
            let key = try aliceSigningKey()
            try name.sign(subject: aliceSubject, with: key)
            try desc.sign(subject: aliceSubject, with: key)
        }
        return GoguenRegistryEntry(
            subject: aliceSubject,
            policy: try WellKnown.Policy(hex: alicePolicyHex),
            name: name,
            description: desc
        )
    }
}
