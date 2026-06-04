import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("WellKnown.Description")
struct DescriptionTests {

    @Test func propertyName() {
        #expect(WellKnown.Description.propertyName == Property("description"))
    }

    @Test func acceptsEmpty() throws {
        #expect(try WellKnown.Description("").value == "")
    }

    @Test func acceptsMaxLength() throws {
        let s = String(repeating: "a", count: 500)
        #expect(try WellKnown.Description(s).value == s)
    }

    @Test func rejectsOverMax() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Description(String(repeating: "a", count: 501))
        }
    }

    @Test func cborValueIsString() throws {
        let d = try WellKnown.Description("hello")
        if case .string(let s) = d.cborValue {
            #expect(s == "hello")
        } else {
            Issue.record("Expected .string primitive")
        }
    }

    @Test func roundTrip() throws {
        let d = try WellKnown.Description("anything")
        let data = try JSONEncoder().encode(d)
        let decoded = try JSONDecoder().decode(WellKnown.Description.self, from: data)
        #expect(decoded == d)
    }
}
