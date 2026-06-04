import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

@Suite("Subject")
struct SubjectTests {

    @Test func storesValueVerbatim() throws {
        let hex = "19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0"
        let s = try Subject(hex)
        #expect(s.value == hex)
    }

    @Test func equality() {
        // Use the unchecked initializer so we can exercise the Equatable conformance
        // independently of the hex validation rules.
        #expect(Subject(unchecked: "abc") == Subject(unchecked: "abc"))
        #expect(Subject(unchecked: "abc") != Subject(unchecked: "abd"))
    }

    @Test func cborHashIs32Bytes() throws {
        #expect(try Subject(unchecked: "abc").cborHash().count == 32)
    }

    @Test func cborHashIsDeterministic() throws {
        let h1 = try Subject(unchecked: "abc").cborHash()
        let h2 = try Subject(unchecked: "abc").cborHash()
        #expect(h1 == h2)
    }

    @Test func cborHashDistinguishesValues() throws {
        let h1 = try Subject(unchecked: "a").cborHash()
        let h2 = try Subject(unchecked: "b").cborHash()
        #expect(h1 != h2)
    }

    @Test func encodesAsBareJSONString() throws {
        let data = try JSONEncoder().encode(Subject(unchecked: "hello"))
        let s = String(data: data, encoding: .utf8)
        #expect(s == "\"hello\"")
    }

    @Test func decodesFromBareJSONString() throws {
        let hex = "19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0"
        let data = "\"\(hex)\"".data(using: .utf8)!
        let decoded = try JSONDecoder().decode(Subject.self, from: data)
        #expect(decoded == (try Subject(hex)))
    }

    @Test func throwsOnTooShort() {
        #expect(throws: TokenRegistryError.self) {
            _ = try Subject("abc")  // too short
        }
    }

    @Test func throwsOnNonHex() {
        // Right length, but contains a non-hex char.
        let bad = "19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439czz"
        #expect(throws: TokenRegistryError.self) {
            _ = try Subject(bad)
        }
    }

    @Test func throwsOnUppercaseHex() {
        // Subjects are case-sensitive — uppercase is rejected for canonical form.
        let upper = "19309EB9C066253CEDE617DC635223ACE320AE0BBDD5BD1968439CD0"
        #expect(throws: TokenRegistryError.self) {
            _ = try Subject(upper)
        }
    }

    @Test func throwsOnPathTraversal() {
        #expect(throws: TokenRegistryError.self) {
            _ = try Subject("../../etc/passwd")
        }
    }

    @Test func decodingPathTraversalSubjectThrows() {
        let data = "\"../../etc/passwd\"".data(using: .utf8)!
        #expect(throws: TokenRegistryError.self) {
            _ = try JSONDecoder().decode(Subject.self, from: data)
        }
    }
}
