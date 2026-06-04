import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("WellKnown.Ticker")
struct TickerTests {

    @Test func propertyName() {
        #expect(WellKnown.Ticker.propertyName == Property("ticker"))
    }

    @Test func acceptsMinLength() throws {
        #expect(try WellKnown.Ticker("AB").value == "AB")
    }

    @Test func acceptsMaxLength() throws {
        let s = String(repeating: "A", count: 9)
        #expect(try WellKnown.Ticker(s).value == s)
    }

    @Test func rejectsBelowMin() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Ticker("A")
        }
    }

    @Test func rejectsAboveMax() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Ticker("ABCDEFGHIJ")
        }
    }

    @Test func roundTrip() throws {
        let t = try WellKnown.Ticker("ADA")
        let data = try JSONEncoder().encode(t)
        let decoded = try JSONDecoder().decode(WellKnown.Ticker.self, from: data)
        #expect(decoded == t)
    }
}
