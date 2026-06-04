import Foundation
import SwiftCardanoCore

extension WellKnown {
    public struct Ticker: WellKnownProperty {
        public static let propertyName = Property("ticker")
        public let value: String

        public init(_ value: String) throws {
            let len = value.utf16.count
            guard len >= 2 else {
                throw TokenRegistryError.validation("ticker must be at least 2 characters, got \(len)")
            }
            guard len <= 9 else {
                throw TokenRegistryError.validation("ticker must be at most 9 characters, got \(len)")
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
