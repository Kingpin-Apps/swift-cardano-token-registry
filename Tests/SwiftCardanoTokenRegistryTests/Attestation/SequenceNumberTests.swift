import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

@Suite("SequenceNumber")
struct SequenceNumberTests {

    @Test func integerLiteralInit() {
        let s: SequenceNumber = 5
        #expect(s.value == 5)
    }

    @Test func explicitInit() {
        #expect(SequenceNumber(7).value == 7)
    }

    @Test func equality() {
        #expect(SequenceNumber(3) == SequenceNumber(3))
        #expect(SequenceNumber(3) != SequenceNumber(4))
    }

    @Test func cborHashIs32Bytes() throws {
        #expect(try SequenceNumber(0).cborHash().count == 32)
    }

    @Test func cborHashDistinguishesValues() throws {
        let h0 = try SequenceNumber(0).cborHash()
        let h1 = try SequenceNumber(1).cborHash()
        #expect(h0 != h1)
    }

    @Test func encodesAsBareJSONInt() throws {
        let data = try JSONEncoder().encode(SequenceNumber(42))
        #expect(String(data: data, encoding: .utf8) == "42")
    }

    @Test func decodesFromBareJSONInt() throws {
        let data = "42".data(using: .utf8)!
        let decoded = try JSONDecoder().decode(SequenceNumber.self, from: data)
        #expect(decoded == SequenceNumber(42))
    }

    @Test func decodingNegativeIntThrows() {
        let data = "-1".data(using: .utf8)!
        #expect(throws: TokenRegistryError.self) {
            _ = try JSONDecoder().decode(SequenceNumber.self, from: data)
        }
    }

    @Test func nextAddsOne() throws {
        #expect(try SequenceNumber(4).next() == SequenceNumber(5))
    }

    @Test func nextThrowsAtTheMaximum() {
        #expect(throws: TokenRegistryError.self) { try SequenceNumber(Int.max).next() }
    }
}
