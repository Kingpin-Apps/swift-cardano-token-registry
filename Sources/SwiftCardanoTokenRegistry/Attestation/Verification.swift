import Foundation
import SwiftNaCl

extension AttestationSignature {
    public func verify(against hashes: HashesForAttestation) -> Bool {
        do {
            let digest = try hashes.digest()
            let key = try VerifyKey(key: publicKey)
            // SwiftNaCl's VerifyKey.verify(smessage:signature:) has an inverted
            // length check (rejects 64-byte sigs). Pass signature ‖ message as
            // smessage with signature=nil — the working path.
            _ = try key.verify(smessage: signature + digest)
            return true
        } catch {
            return false
        }
    }
}

extension Attested {
    public func verify(subject: Subject) throws -> [AttestationSignature] {
        let hashes = try self.hashes(subject: subject)
        return signatures.filter { !$0.verify(against: hashes) }
    }
}
