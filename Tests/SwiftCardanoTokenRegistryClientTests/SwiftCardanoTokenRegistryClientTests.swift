import Testing
import Foundation
@testable import SwiftCardanoTokenRegistryClient

@Suite("Module surface")
struct ModuleSurfaceTests {

    @Test func clientIsImportable() {
        let _: RegistryClient.Type = RegistryClient.self
        let _: Endpoint.Type = Endpoint.self
        let _: ClientError.Type = ClientError.self
        let _: BatchQueryRequest.Type = BatchQueryRequest.self
        let _: BatchQueryResponse.Type = BatchQueryResponse.self
    }

    @Test func reExportsCoreTypes() {
        // The client target re-exports SwiftCardanoTokenRegistry's public surface,
        // so consumers can use one import for both fetch and validate.
        let _: Subject.Type = Subject.self
        let _: GoguenRegistryEntry.Type = GoguenRegistryEntry.self
    }
}
