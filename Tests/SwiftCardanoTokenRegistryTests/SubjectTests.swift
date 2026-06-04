import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

@Suite("Subject")
struct SubjectTests {

    @Test func storesValueVerbatim() {
        let s = Subject("19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0")
        #expect(s.value == "19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0")
    }

    @Test func equality() {
        #expect(Subject("abc") == Subject("abc"))
        #expect(Subject("abc") != Subject("abd"))
    }

    @Test func cborHashIs32Bytes() throws {
        #expect(try Subject("abc").cborHash().count == 32)
    }

    @Test func cborHashIsDeterministic() throws {
        let h1 = try Subject("abc").cborHash()
        let h2 = try Subject("abc").cborHash()
        #expect(h1 == h2)
    }

    @Test func cborHashDistinguishesValues() throws {
        let h1 = try Subject("a").cborHash()
        let h2 = try Subject("b").cborHash()
        #expect(h1 != h2)
    }

    @Test func encodesAsBareJSONString() throws {
        let data = try JSONEncoder().encode(Subject("hello"))
        let s = String(data: data, encoding: .utf8)
        #expect(s == "\"hello\"")
    }

    @Test func decodesFromBareJSONString() throws {
        let data = "\"hello\"".data(using: .utf8)!
        let decoded = try JSONDecoder().decode(Subject.self, from: data)
        #expect(decoded == Subject("hello"))
    }
}
