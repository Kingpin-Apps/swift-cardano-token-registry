import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

/// A minimal conformer used to verify the `WellKnownProperty` protocol extension
/// — `valueHash()` is `blake2b256(toCBORData(cborValue))` — without going through
/// any of the concrete well-known types.
private struct ProbeProperty: WellKnownProperty {
    static let propertyName = Property("probe")
    let payload: String

    var cborValue: Primitive { .string(payload) }

    init(_ payload: String) { self.payload = payload }

    init(from decoder: Decoder) throws {
        try self.init(decoder.singleValueContainer().decode(String.self))
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        try c.encode(payload)
    }
}

@Suite("WellKnownProperty extension")
struct WellKnownPropertyTests {

    @Test func valueHashIs32Bytes() throws {
        #expect(try ProbeProperty("hello").valueHash().count == 32)
    }

    @Test func valueHashIsDeterministic() throws {
        let a = try ProbeProperty("hello").valueHash()
        let b = try ProbeProperty("hello").valueHash()
        #expect(a == b)
    }

    @Test func valueHashDistinguishesInputs() throws {
        let a = try ProbeProperty("a").valueHash()
        let b = try ProbeProperty("b").valueHash()
        #expect(a != b)
    }

    @Test func valueHashMatchesBlake2b256OfCBOR() throws {
        let p = ProbeProperty("foo")
        let cbor = try p.cborValue.toCBORData()
        let expected = try blake2b256(cbor)
        #expect(try p.valueHash() == expected)
    }
}
