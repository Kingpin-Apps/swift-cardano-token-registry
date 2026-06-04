import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

@Suite("TokenRegistryError")
struct ErrorsTests {

    @Test func equality() {
        #expect(TokenRegistryError.validation("a") == .validation("a"))
        #expect(TokenRegistryError.validation("a") != .validation("b"))
        #expect(TokenRegistryError.validation("a") != .decoding("a"))
    }

    @Test func eachCaseIsConstructible() {
        let cases: [TokenRegistryError] = [
            .validation("x"),
            .decoding("x"),
            .signing("x"),
            .verification("x"),
            .policy("x"),
        ]
        #expect(cases.count == 5)
    }

    @Test func canBeThrownAndCaught() {
        func throwing() throws { throw TokenRegistryError.validation("nope") }
        #expect(throws: TokenRegistryError.self) {
            try throwing()
        }
    }
}
