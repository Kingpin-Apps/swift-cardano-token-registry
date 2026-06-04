import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

@Suite("blake2b256")
struct HashingTests {

    @Test func produces32Bytes() throws {
        #expect(try blake2b256(Data()).count == 32)
        #expect(try blake2b256(Data([0x00, 0x01, 0x02])).count == 32)
    }

    @Test func isDeterministic() throws {
        let input = Data("hello".utf8)
        #expect(try blake2b256(input) == blake2b256(input))
    }

    @Test func differentInputsProduceDifferentHashes() throws {
        let a = try blake2b256(Data("a".utf8))
        let b = try blake2b256(Data("b".utf8))
        #expect(a != b)
    }

    @Test func emptyInputIsKnownVector() throws {
        // BLAKE2b-256 (digestSize=32) of an empty byte string.
        let expected = "0e5751c026e543b2e8ab2eb06099daa1d1e5df47778f7787faab45cdf12fe3a8"
        #expect(try blake2b256(Data()).toHex == expected)
    }
}
