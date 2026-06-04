import Foundation
import SwiftCardanoCore

public struct Property: Hashable, Sendable {
    public let name: String

    public init(_ name: String) {
        self.name = name
    }

    public func cborHash() throws -> Data {
        let cbor = try Primitive.string(name).toCBORData()
        return try blake2b256(cbor)
    }
}
