import Foundation

public struct Attested<Value: WellKnownProperty>: Sendable, Codable, Equatable {
    public var value: Value
    public var sequenceNumber: SequenceNumber
    public var signatures: [AttestationSignature]

    public init(
        value: Value,
        sequenceNumber: SequenceNumber = 0,
        signatures: [AttestationSignature] = []
    ) {
        self.value = value
        self.sequenceNumber = sequenceNumber
        self.signatures = signatures
    }

    enum CodingKeys: String, CodingKey {
        case value
        case sequenceNumber
        case signatures
    }

    public func hashes(subject: Subject) throws -> HashesForAttestation {
        try HashesForAttestation.make(
            subject: subject,
            property: value,
            sequenceNumber: sequenceNumber
        )
    }
}
