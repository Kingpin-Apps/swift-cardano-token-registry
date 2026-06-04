import Testing
import Foundation
@testable import SwiftCardanoTokenRegistryClient

@Suite("Endpoint")
struct EndpointTests {

    @Test func mainnetIsTokensCardanoOrg() {
        #expect(Endpoint.mainnet.absoluteString == "https://tokens.cardano.org")
    }

    @Test func preprodIsResolvable() {
        #expect(Endpoint.preprod.host != nil)
    }

    @Test func previewIsResolvable() {
        #expect(Endpoint.preview.host != nil)
    }
}
