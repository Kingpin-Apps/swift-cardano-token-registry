import Foundation
import SwiftCardanoCore

public struct Subject: Hashable, Sendable, Codable {
    /// A subject is `policyId(28 bytes = 56 hex chars) || assetNameHex(0..32 bytes = 0..64 hex chars)`,
    /// per CIP-26 and the upstream `token-metadata-creator` validation.
    public static let minHexLength = 56
    public static let maxHexLength = 120

    public let value: String

    /// - Throws: `TokenRegistryError.validation` if the string is not lowercase
    ///   hex of length 56..120. This is the only public construction path and
    ///   is what blocks path-traversal/URL-injection payloads from being
    ///   smuggled in as subject strings.
    public init(_ value: String) throws {
        let len = value.count
        guard len >= Self.minHexLength, len <= Self.maxHexLength else {
            throw TokenRegistryError.validation(
                "subject must be \(Self.minHexLength)..\(Self.maxHexLength) hex characters, got \(len)")
        }
        for scalar in value.unicodeScalars {
            switch scalar {
            case "0"..."9", "a"..."f":
                continue
            default:
                throw TokenRegistryError.validation(
                    "subject must be lowercase hex, got '\(value)'")
            }
        }
        self.value = value
    }

    /// Escape hatch for tests that need to construct a Subject with deliberately
    /// non-hex content (e.g. encoding-shape tests). Production code should use
    /// the throwing initializer.
    package init(unchecked value: String) {
        self.value = value
    }

    public func cborHash() throws -> Data {
        let cbor = try Primitive.string(value).toCBORData()
        return try blake2b256(cbor)
    }

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        try self.init(raw)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}
