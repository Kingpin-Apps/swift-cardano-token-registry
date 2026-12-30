import Foundation
import SwiftNaCl

extension AttestationSignature {
    public func verify(against hashes: HashesForAttestation) -> Bool {
        do {
            let digest = try hashes.digest()
            let key = try VerifyKey(key: publicKey)
            _ = try key.verify(smessage: digest, signature: signature)
            return true
        } catch {
            return false
        }
    }
}

extension Attested {
    /// The signatures that do not verify for this value on `subject`.
    ///
    /// - Warning: An empty result does not mean the value is authentic. It is
    ///   also empty when there are no signatures, and it says nothing of whose
    ///   keys signed: check those against the policy with
    ///   ``WellKnown/Policy/evaluate(against:)``, or validate the whole entry with
    ///   ``GoguenRegistryEntry/validate(options:)``.
    public func verify(subject: Subject) throws -> [AttestationSignature] {
        let hashes = try self.hashes(subject: subject)
        return signatures.filter { !$0.verify(against: hashes) }
    }
}
