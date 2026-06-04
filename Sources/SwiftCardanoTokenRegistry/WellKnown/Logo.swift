import Foundation
import SwiftCardanoCore

extension WellKnown {
    public struct Logo: WellKnownProperty {
        public static let propertyName = Property("logo")
        public static let maxBytes = 65_536
        public static let pngMagic = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])

        public let data: Data

        public init(data: Data) throws {
            guard data.count <= Self.maxBytes else {
                throw TokenRegistryError.validation("logo must be at most \(Self.maxBytes) bytes, got \(data.count)")
            }
            guard data.starts(with: Self.pngMagic) else {
                throw TokenRegistryError.validation("logo must be a PNG (8-byte signature missing)")
            }
            self.data = data
        }

        public init(base64: String) throws {
            guard let decoded = Data(base64Encoded: base64) else {
                throw TokenRegistryError.validation("logo is not valid base64")
            }
            try self.init(data: decoded)
        }

        public var cborValue: Primitive { .bytes(data) }

        public init(from decoder: Decoder) throws {
            try self.init(base64: try decoder.singleValueContainer().decode(String.self))
        }

        public func encode(to encoder: Encoder) throws {
            var c = encoder.singleValueContainer()
            try c.encode(data.base64EncodedString())
        }
    }
}
