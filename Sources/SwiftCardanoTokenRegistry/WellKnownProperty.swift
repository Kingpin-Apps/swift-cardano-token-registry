import Foundation
import SwiftCardanoCore

public protocol WellKnownProperty: Codable, Sendable, Equatable {
    static var propertyName: Property { get }
    var cborValue: Primitive { get throws }
}

extension WellKnownProperty {
    public func valueHash() throws -> Data {
        let cbor = try cborValue.toCBORData()
        return try blake2b256(cbor)
    }

    /// Whether `other` is the same value to a signature. `==` on text is not
    /// enough: it takes the composed and decomposed forms of a character, such
    /// as `é`, as equal, though their bytes and hashes differ.
    package func isSigned(as other: Self) throws -> Bool {
        try valueHash() == other.valueHash()
    }
}
