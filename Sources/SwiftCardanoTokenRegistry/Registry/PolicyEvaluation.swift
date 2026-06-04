import Foundation
import SwiftCardanoCore
import SwiftNaCl

extension WellKnown.Policy {
    /// Evaluate whether the supplied attestation signatures satisfy the policy's
    /// Mary-era native script. Time-lock cases (`invalidBefore` / `invalidHereAfter`)
    /// always pass — the registry creator has no transaction-level validity interval,
    /// so it can't verify those bounds, and a previously-valid entry may become
    /// invalid later in time once the chain reaches the locked slot.
    ///
    /// - Warning: This function only checks that the public-key hashes in
    ///   `signatures` satisfy the script — it does **not** verify the
    ///   signatures themselves. Callers must verify each signature with
    ///   ``AttestationSignature/verify(against:)`` first and pass in only the
    ///   verified subset, otherwise an attacker can satisfy the policy with
    ///   forged signatures whose pubkeys match authorised hashes.
    public func evaluate(against signatures: [AttestationSignature]) throws -> Bool {
        var witnessed: Set<Data> = []
        for sig in signatures {
            let hash = try Hash().blake2b(
                data: sig.publicKey,
                digestSize: 28,
                encoder: RawEncoder.self
            )
            witnessed.insert(hash)
        }
        return Self.evaluate(script: nativeScript, witnessed: witnessed)
    }

    private static func evaluate(script: NativeScript, witnessed: Set<Data>) -> Bool {
        switch script {
        case .scriptPubkey(let s):
            return witnessed.contains(s.keyHash.payload)
        case .scriptAll(let s):
            return s.scripts.allSatisfy { evaluate(script: $0, witnessed: witnessed) }
        case .scriptAny(let s):
            return s.scripts.contains { evaluate(script: $0, witnessed: witnessed) }
        case .scriptNofK(let s):
            let satisfied = s.scripts.reduce(0) { $0 + (evaluate(script: $1, witnessed: witnessed) ? 1 : 0) }
            return satisfied >= s.required
        case .invalidBefore, .invalidHereAfter:
            return true
        }
    }
}
