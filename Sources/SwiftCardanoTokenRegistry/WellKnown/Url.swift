import Foundation
import SwiftCardanoCore

extension WellKnown {
    public struct Url: WellKnownProperty {
        public static let propertyName = Property("url")
        public let value: URL

        public init(_ raw: String) throws {
            guard raw.utf16.count <= 250 else {
                throw TokenRegistryError.validation("url must be at most 250 characters, got \(raw.utf16.count)")
            }
            guard let url = URL(string: raw), url.scheme != nil else {
                throw TokenRegistryError.validation("url must be an absolute URI, got '\(raw)'")
            }
            guard url.scheme == "https" else {
                throw TokenRegistryError.validation("url scheme must be https, got '\(url.scheme ?? "")'")
            }
            self.value = url
        }

        public var cborValue: Primitive { .string(value.absoluteString) }

        public init(from decoder: Decoder) throws {
            try self.init(try decoder.singleValueContainer().decode(String.self))
        }

        public func encode(to encoder: Encoder) throws {
            var c = encoder.singleValueContainer()
            try c.encode(value.absoluteString)
        }
    }
}
