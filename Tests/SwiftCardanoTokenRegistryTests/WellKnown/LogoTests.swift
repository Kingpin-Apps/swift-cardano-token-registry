import Testing
import Foundation
import SwiftCardanoCore
@testable import SwiftCardanoTokenRegistry

@Suite("WellKnown.Logo")
struct LogoTests {

    @Test func propertyName() {
        #expect(WellKnown.Logo.propertyName == Property("logo"))
    }

    @Test func pngMagicBytes() {
        #expect(WellKnown.Logo.pngMagic == Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]))
    }

    @Test func maxBytesIs65536() {
        #expect(WellKnown.Logo.maxBytes == 65_536)
    }

    @Test func acceptsValidPNG() throws {
        let logo = try WellKnown.Logo(base64: Fixtures.smallestPNGBase64)
        #expect(logo.data.starts(with: WellKnown.Logo.pngMagic))
    }

    @Test func acceptsAtMaxSize() throws {
        var payload = WellKnown.Logo.pngMagic
        payload.append(Data(repeating: 0, count: WellKnown.Logo.maxBytes - WellKnown.Logo.pngMagic.count))
        #expect(throws: Never.self) {
            _ = try WellKnown.Logo(data: payload)
        }
    }

    @Test func rejectsOverMaxSize() {
        var payload = WellKnown.Logo.pngMagic
        payload.append(Data(repeating: 0, count: WellKnown.Logo.maxBytes))
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Logo(data: payload)
        }
    }

    @Test func rejectsNonPNG() {
        let notAPng = Data(repeating: 0xFF, count: 100).base64EncodedString()
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Logo(base64: notAPng)
        }
    }

    @Test func rejectsInvalidBase64() {
        #expect(throws: TokenRegistryError.self) {
            _ = try WellKnown.Logo(base64: "###not-base64###")
        }
    }

    @Test func cborValueIsBytes() throws {
        let logo = try WellKnown.Logo(base64: Fixtures.smallestPNGBase64)
        if case .bytes(let d) = logo.cborValue {
            #expect(d == logo.data)
        } else {
            Issue.record("Expected .bytes primitive")
        }
    }

    @Test func encodesAsBase64String() throws {
        let logo = try WellKnown.Logo(base64: Fixtures.smallestPNGBase64)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .withoutEscapingSlashes
        let data = try encoder.encode(logo)
        let s = String(data: data, encoding: .utf8) ?? ""
        #expect(s.hasPrefix("\""))
        #expect(s.hasSuffix("\""))
        let inner = String(s.dropFirst().dropLast())
        #expect(Data(base64Encoded: inner) == logo.data)
    }

    @Test func roundTrip() throws {
        let logo = try WellKnown.Logo(base64: Fixtures.smallestPNGBase64)
        let data = try JSONEncoder().encode(logo)
        let decoded = try JSONDecoder().decode(WellKnown.Logo.self, from: data)
        #expect(decoded == logo)
    }
}
