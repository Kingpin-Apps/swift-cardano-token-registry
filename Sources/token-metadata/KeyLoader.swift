import Foundation
import SwiftCardanoCore
import SwiftCardanoTokenRegistry

/// Load a signing key from a cardano-cli text-envelope JSON file, dispatching
/// to the right concrete type by the envelope's `type` field. Returns a closure
/// that signs an Attested in place, so the caller doesn't need to branch on key kind.
enum KeyLoader {

    struct Signer {
        let key: any Sendable
        let signName: (inout Attested<WellKnown.Name>, Subject) throws -> Void
        let signDescription: (inout Attested<WellKnown.Description>, Subject) throws -> Void
        let signTicker: (inout Attested<WellKnown.Ticker>, Subject) throws -> Void
        let signUrl: (inout Attested<WellKnown.Url>, Subject) throws -> Void
        let signLogo: (inout Attested<WellKnown.Logo>, Subject) throws -> Void
        let signDecimals: (inout Attested<WellKnown.Decimals>, Subject) throws -> Void
    }

    static func loadSigner(at path: String) throws -> Signer {
        // Peek at the envelope's `type` field to decide which key to load.
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let type = json["type"] as? String
        else {
            throw TokenRegistryError.decoding("\(path) is not a valid cardano-cli text envelope")
        }

        if type.contains("Extended") {
            let key = try PaymentExtendedSigningKey.load(from: path)
            return Signer(
                key: key,
                signName:        { try $0.sign(subject: $1, with: key) },
                signDescription: { try $0.sign(subject: $1, with: key) },
                signTicker:      { try $0.sign(subject: $1, with: key) },
                signUrl:         { try $0.sign(subject: $1, with: key) },
                signLogo:        { try $0.sign(subject: $1, with: key) },
                signDecimals:    { try $0.sign(subject: $1, with: key) }
            )
        }

        let key = try PaymentSigningKey.load(from: path)
        return Signer(
            key: key,
            signName:        { try $0.sign(subject: $1, with: key) },
            signDescription: { try $0.sign(subject: $1, with: key) },
            signTicker:      { try $0.sign(subject: $1, with: key) },
            signUrl:         { try $0.sign(subject: $1, with: key) },
            signLogo:        { try $0.sign(subject: $1, with: key) },
            signDecimals:    { try $0.sign(subject: $1, with: key) }
        )
    }
}
