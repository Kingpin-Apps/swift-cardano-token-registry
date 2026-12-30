import Foundation
import SwiftCardanoCore

extension WellKnown {
    public struct Url: WellKnownProperty {
        public static let propertyName = Property("url")
        public let value: URL

        /// - Throws: ``TokenRegistryError/validation(_:)`` unless `raw` is an https
        ///   URL with a host and no user name or password, already written as a
        ///   URL is: characters such as `é` or a space must be percent-encoded.
        ///   Signatures are taken over the text, so it is never rewritten.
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
            guard let host = url.host, !host.isEmpty else {
                throw TokenRegistryError.validation("url must have a host, got '\(raw)'")
            }
            guard url.user == nil, url.password == nil else {
                throw TokenRegistryError.validation("url must not contain a user name or password, got '\(raw)'")
            }
            // Bytes, not characters: `String` takes some different ones as equal.
            guard url.absoluteString.utf8.elementsEqual(raw.utf8) else {
                throw TokenRegistryError.validation(
                    "url must be percent-encoded: write '\(url.absoluteString)', not '\(raw)'")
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
