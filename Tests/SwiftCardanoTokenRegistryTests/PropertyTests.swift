import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

@Suite("Property")
struct PropertyTests {

    @Test func storesNameVerbatim() {
        #expect(Property("name").name == "name")
    }

    @Test func equality() {
        #expect(Property("name") == Property("name"))
        #expect(Property("name") != Property("Name"))
    }

    @Test func cborHashIs32Bytes() throws {
        #expect(try Property("name").cborHash().count == 32)
    }

    @Test func cborHashIsDeterministic() throws {
        #expect(try Property("name").cborHash() == Property("name").cborHash())
    }

    @Test func cborHashDistinguishesNames() throws {
        #expect(try Property("name").cborHash() != Property("description").cborHash())
    }
}
