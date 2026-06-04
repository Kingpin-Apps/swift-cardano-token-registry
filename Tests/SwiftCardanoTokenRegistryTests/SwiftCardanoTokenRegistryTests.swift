import Testing
import Foundation
@testable import SwiftCardanoTokenRegistry

/// Module-level smoke test. The substantive coverage lives in per-source test
/// files (one Tests/.../<File>Tests.swift per Sources/.../<File>.swift).
@Suite("Module surface")
struct ModuleSurfaceTests {

    @Test func publicSurfaceIsImportable() {
        // If the module exposes its expected public types, this file just compiling
        // proves they are reachable through the public surface.
        let _: Subject.Type = Subject.self
        let _: Property.Type = Property.self
        let _: WellKnown.Type = WellKnown.self
        let _: GoguenRegistryEntry.Type = GoguenRegistryEntry.self
        let _: RegistryFile.Type = RegistryFile.self
        let _: AttestationSignature.Type = AttestationSignature.self
        let _: TokenRegistryError.Type = TokenRegistryError.self
    }
}
