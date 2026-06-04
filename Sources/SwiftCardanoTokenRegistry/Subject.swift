import Foundation
import SwiftCardanoCore

public struct Subject: Hashable, Sendable, Codable {
    public let value: String

    public init(_ value: String) {
        self.value = value
    }

    public func cborHash() throws -> Data {
        let cbor = try Primitive.string(value).toCBORData()
        return try blake2b256(cbor)
    }

    public init(from decoder: Decoder) throws {
        self.value = try decoder.singleValueContainer().decode(String.self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}
