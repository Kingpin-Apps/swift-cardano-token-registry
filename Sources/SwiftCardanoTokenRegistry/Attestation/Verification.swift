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
    public func verify(subject: Subject) throws -> [AttestationSignature] {
        let hashes = try self.hashes(subject: subject)
        return signatures.filter { !$0.verify(against: hashes) }
    }
}
