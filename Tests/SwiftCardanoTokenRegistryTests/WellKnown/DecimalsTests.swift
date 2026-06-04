import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("WellKnown.Decimals")
struct DecimalsTests {

    @Test func propertyName() {
        #expect(WellKnown.Decimals.propertyName == Property("decimals"))
    }

    @Test func acceptsZero() throws {
        #expect(try WellKnown.Decimals(0).value == 0)
    }

    @Test func acceptsMax() throws {
        #expect(try WellKnown.Decimals(255).value == 255)
    }

    @Test func rejectsNegative() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Decimals(-1)
        }
    }

    @Test func rejectsOverMax() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Decimals(256)
        }
    }

    @Test func cborValueIsInt() throws {
        let d = try WellKnown.Decimals(6)
        if case .int(let i) = d.cborValue {
            #expect(i == 6)
        } else {
            Issue.record("Expected .int primitive")
        }
    }

    @Test func encodesAsBareJSONInt() throws {
        let data = try JSONEncoder().encode(try WellKnown.Decimals(6))
        #expect(String(data: data, encoding: .utf8) == "6")
    }

    @Test func roundTrip() throws {
        let d = try WellKnown.Decimals(18)
        let data = try JSONEncoder().encode(d)
        let decoded = try JSONDecoder().decode(WellKnown.Decimals.self, from: data)
        #expect(decoded == d)
    }
}
