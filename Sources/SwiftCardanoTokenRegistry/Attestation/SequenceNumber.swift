import Foundation
import SwiftCardanoCore

public struct SequenceNumber: Hashable, Sendable, Codable, ExpressibleByIntegerLiteral {
    public let value: Int

    public init(_ value: Int) {
        self.value = value
    }

    public init(integerLiteral value: Int) {
        self.value = value
    }

    public func cborHash() throws -> Data {
        let cbor = try Primitive.uint(UInt64(value)).toCBORData()
        return try blake2b256(cbor)
    }

    public init(from decoder: Decoder) throws {
        self.value = try decoder.singleValueContainer().decode(Int.self)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(value)
    }
}
