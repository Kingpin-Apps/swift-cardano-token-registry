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
}
