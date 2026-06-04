import Foundation
import SwiftCardanoCore

extension WellKnown {
    public struct Name: WellKnownProperty {
        public static let propertyName = Property("name")
        public let value: String

        public init(_ value: String) throws {
            let len = value.utf16.count
            guard len >= 1 else {
                throw TokenRegistryError.validation("name must be at least 1 character, got \(len)")
            }
            guard len <= 50 else {
                throw TokenRegistryError.validation("name must be at most 50 characters, got \(len)")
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
