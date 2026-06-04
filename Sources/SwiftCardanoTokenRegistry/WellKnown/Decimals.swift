import Foundation
import SwiftCardanoCore

extension WellKnown {
    public struct Decimals: WellKnownProperty {
        public static let propertyName = Property("decimals")
        public let value: Int

        public init(_ value: Int) throws {
            guard (0...255).contains(value) else {
                throw TokenRegistryError.validation("decimals must be in 0...255, got \(value)")
            }
            self.value = value
        }

        public var cborValue: Primitive { .int(Int64(value)) }

        public init(from decoder: Decoder) throws {
            try self.init(try decoder.singleValueContainer().decode(Int.self))
        }

        public func encode(to encoder: Encoder) throws {
            var c = encoder.singleValueContainer()
            try c.encode(value)
        }
    }
}
