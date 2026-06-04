import Foundation
@testable import SwiftCardanoTokenRegistry
@testable import SwiftCardanoTokenRegistryClient

enum Fixtures {
    static let aliceSubject = try! Subject("19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0")

    /// Minimal well-formed registry entry JSON for `aliceSubject`. Sufficient for
    /// round-tripping through `JSONDecoder().decode(GoguenRegistryEntry.self, from:)`.
    static let aliceEntryJSON = #"""
    {
      "subject": "19309eb9c066253cede617dc635223ace320ae0bbdd5bd1968439cd0",
      "name": { "value": "ギル", "sequenceNumber": 0, "signatures": [] },
      "description": { "value": "Currency.", "sequenceNumber": 0, "signatures": [] }
    }
    """#
}
