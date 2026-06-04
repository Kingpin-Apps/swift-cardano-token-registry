import Foundation
import SwiftCardanoCore
import SwiftNaCl

extension SigningKeyProtocol {
    public func makeAttestationSignature(
        for hashes: HashesForAttestation
    ) throws -> AttestationSignature {
        let digest = try hashes.digest()
        let signature = try sign(data: digest)
        let nacl = try SwiftNaCl.SigningKey(seed: payload)
        return AttestationSignature(
            publicKey: nacl.verifyKey.bytes,
            signature: signature
        )
    }
}

extension ExtendedSigningKeyProtocol {
    public func makeAttestationSignature(
        for hashes: HashesForAttestation
    ) throws -> AttestationSignature {
        let digest = try hashes.digest()
        let signature = try sign(data: digest)
        // Extended-key payload layout: privateKey(64) || publicKey(32) || chainCode(32).
        // Attestation signatures store only the 32-byte Ed25519 public key.
        guard payload.count >= 96 else {
            throw TokenRegistryError.signing(
                "extended signing key payload is \(payload.count) bytes, need at least 96")
        }
        let publicKey = payload.subdata(in: 64..<96)
        return AttestationSignature(
            publicKey: publicKey,
            signature: signature
        )
    }
}

extension Attested {
    public mutating func sign(subject: Subject, with key: any SigningKeyProtocol) throws {
        let hashes = try self.hashes(subject: subject)
        let sig = try key.makeAttestationSignature(for: hashes)
        signatures.append(sig)
    }

    public mutating func sign(subject: Subject, with key: any ExtendedSigningKeyProtocol) throws {
        let hashes = try self.hashes(subject: subject)
        let sig = try key.makeAttestationSignature(for: hashes)
        signatures.append(sig)
    }
}
