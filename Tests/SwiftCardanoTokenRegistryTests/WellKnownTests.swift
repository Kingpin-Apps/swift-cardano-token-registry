import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

@Suite("WellKnown namespace")
struct WellKnownNamespaceTests {

    @Test func allPropertyNamesAreDistinct() {
        let names: [Property] = [
            WellKnown.Name.propertyName,
            WellKnown.Description.propertyName,
            WellKnown.Ticker.propertyName,
            WellKnown.Url.propertyName,
            WellKnown.Logo.propertyName,
            WellKnown.Decimals.propertyName,
            WellKnown.Policy.propertyName,
        ]
        #expect(Set(names).count == names.count)
    }

    @Test func propertyNamesMatchRegistryWireKeys() {
        #expect(WellKnown.Name.propertyName == Property("name"))
        #expect(WellKnown.Description.propertyName == Property("description"))
        #expect(WellKnown.Ticker.propertyName == Property("ticker"))
        #expect(WellKnown.Url.propertyName == Property("url"))
        #expect(WellKnown.Logo.propertyName == Property("logo"))
        #expect(WellKnown.Decimals.propertyName == Property("decimals"))
        #expect(WellKnown.Policy.propertyName == Property("policy"))
    }
}
