import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("WellKnown.Url")
struct UrlTests {

    @Test func propertyName() {
        #expect(WellKnown.Url.propertyName == Property("url"))
    }

    @Test func acceptsHttps() throws {
        let u = try WellKnown.Url("https://example.com/foo")
        #expect(u.value.absoluteString == "https://example.com/foo")
    }

    @Test func acceptsMaxLength() throws {
        // 250 chars total including "https://"
        let raw = "https://" + String(repeating: "a", count: 250 - "https://".count)
        #expect(throws: Never.self) {
            _ = try WellKnown.Url(raw)
        }
    }

    @Test func rejectsHttp() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Url("http://example.com")
        }
    }

    @Test func rejectsRelative() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Url("/path")
        }
    }

    @Test func rejectsOverMaxLength() {
        let raw = "https://example.com/" + String(repeating: "a", count: 240)
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Url(raw)
        }
    }

    @Test func encodesAbsoluteString() throws {
        let u = try WellKnown.Url("https://example.com/")
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        let data = try encoder.encode(u)
        #expect(String(data: data, encoding: .utf8) == "\"https://example.com/\"")
    }

    @Test func roundTrip() throws {
        let u = try WellKnown.Url("https://example.com/path?q=1")
        let data = try JSONEncoder().encode(u)
        let decoded = try JSONDecoder().decode(WellKnown.Url.self, from: data)
        #expect(decoded == u)
    }

    /// Each would be stored as different text from what was given and signed.
    @Test(arguments: ["https://example.com/\u{e9}", "https://example.com/a b", "https://example.com/\u{212A}"])
    func rejectsTextThatIsNotPercentEncoded(_ raw: String) {
        #expect(throws: TokenRegistryError.self) { _ = try WellKnown.Url(raw) }
    }

    @Test func acceptsPercentEncodedText() throws {
        #expect(try WellKnown.Url("https://example.com/%C3%A9").value.absoluteString == "https://example.com/%C3%A9")
    }

    @Test(arguments: ["https:foo", "https://", "https:///path"])
    func rejectsMissingHost(_ raw: String) {
        #expect(throws: TokenRegistryError.self) { _ = try WellKnown.Url(raw) }
    }

    @Test(arguments: ["https://cardano.org@example.com", "https://user:pass@example.com/"])
    func rejectsUserInfo(_ raw: String) {
        #expect(throws: TokenRegistryError.self) { _ = try WellKnown.Url(raw) }
    }
}
