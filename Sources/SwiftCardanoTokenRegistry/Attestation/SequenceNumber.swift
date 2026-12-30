import Foundation
import SwiftCardanoCore

public struct SequenceNumber: Hashable, Sendable, Codable, ExpressibleByIntegerLiteral {
    public let value: Int

    /// - Precondition: `value >= 0`. The wire format is a CBOR unsigned int, so
    ///   any negative value would trap when hashing. Use the `Decodable` path
    ///   to safely consume untrusted input.
    public init(_ value: Int) {
        precondition(value >= 0, "SequenceNumber must be >= 0, got \(value)")
        self.value = value
    }

    public init(integerLiteral value: Int) {
        self.init(value)
    }

    /// The next sequence number, for a changed value.
    ///
    /// - Throws: ``TokenRegistryError/validation(_:)`` when this is the largest there is.
    public func next() throws -> SequenceNumber {
        guard value < Int.max else {
            throw TokenRegistryError.validation("sequenceNumber \(value) cannot be increased")
        }
        return SequenceNumber(value + 1)
    }

    public func cborHash() throws -> Data {
        let cbor = try Primitive.uint(UInt64(value)).toCBORData()
        return try blake2b256(cbor)
    }

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(Int.self)
        guard raw >= 0 else {
            throw TokenRegistryError.decoding(
                "sequenceNumber must be >= 0, got \(raw)")
        }
        self.value = raw
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(value)
    }
}
