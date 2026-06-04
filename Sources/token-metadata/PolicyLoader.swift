import Foundation
import SwiftCardanoTokenRegistry

/// Load a policy from one of two upstream-compatible forms:
///   - a base16-encoded CBOR hex string (the wire format), passed inline; OR
///   - a path to a policy.json file containing a Cardano CLI native-script JSON.
///
/// The latter isn't yet supported (CLI JSON → NativeScript conversion lives in
/// swift-cardano-core's policy tooling); for now, hex strings only.
enum PolicyLoader {

    static func load(from argument: String) throws -> WellKnown.Policy {
        if FileManager.default.fileExists(atPath: argument) {
            throw TokenRegistryError.validation(
                "policy.json file loading not yet supported; pass the base16 CBOR hex inline instead"
            )
        }
        return try WellKnown.Policy(hex: argument)
    }
}
