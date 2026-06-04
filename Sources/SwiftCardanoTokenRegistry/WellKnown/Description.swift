import Foundation
import SwiftCardanoCore

extension WellKnown {
    public struct Description: WellKnownProperty {
        public static let propertyName = Property("description")
        public let value: String

        public init(_ value: String) throws {
            let len = value.utf16.count
            guard len <= 500 else {
                throw TokenRegistryError.validation("description must be at most 500 characters, got \(len)")
            }
            self.value = value
        }

        public var cborValue: Primitive { .string(value) }

        public init(from decoder: Decoder) throws {
            try self.init(try decoder.singleValueContainer().decode(String.self))
        }

        public func encode(to encoder: Encoder) throws {
            var c = encoder.singleValueContainer()
            try c.encode(value)
        }
    }
}
