import Foundation
import SwiftCardanoCore

public struct AttestationSignature: Hashable, Sendable, Codable {
    public let publicKey: Data
    public let signature: Data

    public init(publicKey: Data, signature: Data) {
        self.publicKey = publicKey
        self.signature = signature
    }

    enum CodingKeys: String, CodingKey {
        case publicKey
        case signature
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let pubHex = try c.decode(String.self, forKey: .publicKey)
        let sigHex = try c.decode(String.self, forKey: .signature)
        guard let pub = Data(strictHex: pubHex) else {
            throw TokenRegistryError.decoding("attestation signature: invalid publicKey hex")
        }
        guard let sig = Data(strictHex: sigHex) else {
            throw TokenRegistryError.decoding("attestation signature: invalid signature hex")
        }
        self.publicKey = pub
        self.signature = sig
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(publicKey.toHex, forKey: .publicKey)
        try c.encode(signature.toHex, forKey: .signature)
    }
}
