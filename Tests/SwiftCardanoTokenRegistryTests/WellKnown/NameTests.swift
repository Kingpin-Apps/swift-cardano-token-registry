import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("WellKnown.Name")
struct NameTests {

    @Test func propertyName() {
        #expect(WellKnown.Name.propertyName == Property("name"))
    }

    @Test func acceptsMinLength() throws {
        #expect(try WellKnown.Name("a").value == "a")
    }

    @Test func acceptsMaxLength() throws {
        let s = String(repeating: "a", count: 50)
        #expect(try WellKnown.Name(s).value == s)
    }

    @Test func acceptsUnicode() throws {
        let n = try WellKnown.Name("ギル")
        #expect(n.value == "ギル")
    }

    @Test func rejectsEmpty() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Name("")
        }
    }

    @Test func rejectsOverMax() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Name(String(repeating: "a", count: 51))
        }
    }

    @Test func cborValueIsString() throws {
        let n = try WellKnown.Name("foo")
        if case .string(let s) = n.cborValue {
            #expect(s == "foo")
        } else {
            Issue.record("Expected .string primitive")
        }
    }

    @Test func encodesAsBareJSONString() throws {
        let data = try JSONEncoder().encode(try WellKnown.Name("foo"))
        #expect(String(data: data, encoding: .utf8) == "\"foo\"")
    }

    @Test func roundTrip() throws {
        let n = try WellKnown.Name("ギル")
        let data = try JSONEncoder().encode(n)
        let decoded = try JSONDecoder().decode(WellKnown.Name.self, from: data)
        #expect(decoded == n)
    }

    @Test func decodeReappliesValidation() {
        let json = "\"\"".data(using: .utf8)!
        #expect(throws: (any Error).self) {
            _ = try JSONDecoder().decode(WellKnown.Name.self, from: json)
        }
    }
}
