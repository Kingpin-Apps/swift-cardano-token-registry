import Foundation
import SwiftCardanoCore

extension WellKnown {
    public struct Policy: WellKnownProperty {
        public static let propertyName = Property("policy")

        public let rawHex: String
        public let nativeScript: NativeScript

        /// The deepest nesting of scripts a policy may have. The ledger sets no
        /// limit, but no real policy comes near this, and it keeps code that
        /// recurses over ``nativeScript`` within its stack.
        public static let maxDepth = 64

        /// Reads a policy from the hex of its CBOR.
        ///
        /// The script keeps the bytes it was written in, over which the ledger
        /// takes the policy id.
        ///
        /// - Throws: When the text is not a `[tag, script]` policy in hex, or
        ///   its script nests deeper than ``maxDepth``.
        public init(hex: String) throws {
            guard let bytes = Data(strictHex: hex) else {
                throw TokenRegistryError.decoding("policy: invalid hex")
            }
            let (tag, scriptBytes) = try Self.unwrap(bytes)
            guard tag == 0 || tag == 1 else {
                throw TokenRegistryError.decoding("policy: unknown script tag \(tag)")
            }
            let script = try NativeScript.fromCBOR(data: scriptBytes)
            if try Self.hasTimeLock(script), tag == 0 {
                throw TokenRegistryError.decoding("policy: tag 0 (V1) script cannot contain time-locks")
            }
            self.rawHex = hex
            self.nativeScript = script
        }

        /// Wraps a script as a policy.
        ///
        /// - Throws: When the script cannot be encoded, or nests deeper than
        ///   ``maxDepth``.
        public init(nativeScript: NativeScript) throws {
            let tag: UInt64 = try Self.hasTimeLock(nativeScript) ? 1 : 0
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

        /// The tag of a `[tag, script]` wrapper, and the script's own bytes.
        private static func unwrap(_ bytes: Data) throws -> (tag: UInt64, script: Data) {
            var rest = bytes
            let array = try readHeader(&rest)
            guard array.major == 4, array.argument == nil || array.argument == 2 else {
                throw TokenRegistryError.decoding("policy: expected CBOR array of 2 items")
            }
            let tag = try readHeader(&rest)
            guard tag.major == 0, let value = tag.argument else {
                throw TokenRegistryError.decoding("policy: expected unsigned integer tag")
            }
            // A wrapper of indefinite length ends with a break, after the script.
            if array.argument == nil, rest.popLast() != 0xFF {
                throw TokenRegistryError.decoding("policy: expected CBOR array of 2 items")
            }
            return (value, Data(rest))
        }

        /// Takes a CBOR item's header off the front of `bytes`: its major type,
        /// and its argument, or nil when its length is indefinite.
        private static func readHeader(_ bytes: inout Data) throws -> (major: UInt8, argument: UInt64?) {
            guard let first = bytes.popFirst() else {
                throw TokenRegistryError.decoding("policy: truncated CBOR")
            }
            let (major, info) = (first >> 5, first & 0x1F)
            switch info {
            case 0...23:
                return (major, UInt64(info))
            case 24...27:
                let width = 1 << Int(info - 24)
                guard bytes.count >= width else {
                    throw TokenRegistryError.decoding("policy: truncated CBOR")
                }
                let argument = bytes.prefix(width).reduce(UInt64(0)) { $0 << 8 | UInt64($1) }
                bytes.removeFirst(width)
                return (major, argument)
            case 31 where major == 4:
                return (major, nil)
            default:
                throw TokenRegistryError.decoding("policy: invalid CBOR")
            }
        }

        /// Whether any part of `script` is a time-lock.
        ///
        /// - Throws: When the script nests deeper than ``maxDepth``. It is walked
        ///   in a loop, so that no depth can exhaust the stack.
        static func hasTimeLock(_ script: NativeScript) throws -> Bool {
            var found = false
            var pending = [(script: script, depth: 1)]
            while let (script, depth) = pending.popLast() {
                guard depth <= maxDepth else {
                    throw TokenRegistryError.decoding("policy: script nests deeper than \(maxDepth) levels")
                }
                let children: [NativeScript]
                switch script {
                case .invalidBefore, .invalidHereAfter:
                    found = true
                    continue
                case .scriptPubkey:
                    continue
                case .scriptAll(let s):
                    children = s.scripts
                case .scriptAny(let s):
                    children = s.scripts
                case .scriptNofK(let s):
                    children = s.scripts
                }
                pending.append(contentsOf: children.map { ($0, depth + 1) })
            }
            return found
        }
    }
}

extension WellKnown.Policy: Equatable {
    public static func == (lhs: WellKnown.Policy, rhs: WellKnown.Policy) -> Bool {
        lhs.rawHex == rhs.rawHex
    }
}
