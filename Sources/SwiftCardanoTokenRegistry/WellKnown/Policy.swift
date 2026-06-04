import Foundation
import SwiftCardanoCore

extension WellKnown {
    public struct Policy: WellKnownProperty {
        public static let propertyName = Property("policy")

        public let rawHex: String
        public let nativeScript: NativeScript

        public init(hex: String) throws {
            guard let bytes = Data(hexString: hex) else {
                throw TokenRegistryError.decoding("policy: invalid hex")
            }
            let primitive = try Primitive.fromCBOR(data: bytes)
            guard case .list(let items) = primitive, items.count == 2 else {
                throw TokenRegistryError.decoding("policy: expected CBOR array of 2 items")
            }
            let tag = try Self.uintFromPrimitive(items[0])
            guard tag == 0 || tag == 1 else {
                throw TokenRegistryError.decoding("policy: unknown script tag \(tag)")
            }
            let script = try NativeScript(from: items[1])
            if tag == 0, Self.hasTimeLock(script) {
                throw TokenRegistryError.decoding("policy: tag 0 (V1) script cannot contain time-locks")
            }
            self.rawHex = hex
            self.nativeScript = script
        }

        public init(nativeScript: NativeScript) throws {
            let tag: UInt64 = Self.hasTimeLock(nativeScript) ? 1 : 0
            let scriptPrimitive = try nativeScript.toPrimitive()
            let wrapped = Primitive.list([.uint(tag), scriptPrimitive])
            let cborBytes = try wrapped.toCBORData()
            self.rawHex = cborBytes.toHex
            self.nativeScript = nativeScript
        }

        public var cborValue: Primitive { .string(rawHex) }

        public init(from decoder: Decoder) throws {
            try self.init(hex: try decoder.singleValueContainer().decode(String.self))
        }

        public func encode(to encoder: Encoder) throws {
            var c = encoder.singleValueContainer()
            try c.encode(rawHex)
        }

        private static func uintFromPrimitive(_ p: Primitive) throws -> UInt64 {
            switch p {
            case .uint(let u): return u
            case .int(let i) where i >= 0: return UInt64(i)
            default:
                throw TokenRegistryError.decoding("policy: expected unsigned integer tag")
            }
        }

        static func hasTimeLock(_ script: NativeScript) -> Bool {
            switch script {
            case .invalidBefore, .invalidHereAfter:
                return true
            case .scriptAll(let s):
                return s.scripts.contains(where: hasTimeLock)
            case .scriptAny(let s):
                return s.scripts.contains(where: hasTimeLock)
            case .scriptNofK(let s):
                return s.scripts.contains(where: hasTimeLock)
            case .scriptPubkey:
                return false
            }
        }
    }
}

extension WellKnown.Policy: Equatable {
    public static func == (lhs: WellKnown.Policy, rhs: WellKnown.Policy) -> Bool {
        lhs.rawHex == rhs.rawHex
    }
}
