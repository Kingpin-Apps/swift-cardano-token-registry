import Foundation

public struct HashesForAttestation: Hashable, Sendable {
    public let subject: Data
    public let property: Data
    public let value: Data
    public let sequenceNumber: Data

    public init(subject: Data, property: Data, value: Data, sequenceNumber: Data) {
        self.subject = subject
        self.property = property
        self.value = value
        self.sequenceNumber = sequenceNumber
    }

    public func digest() throws -> Data {
        try blake2b256(subject + property + value + sequenceNumber)
    }

    public static func make<P: WellKnownProperty>(
        subject: Subject,
        property: P,
        sequenceNumber: SequenceNumber
    ) throws -> HashesForAttestation {
        try HashesForAttestation(
            subject: subject.cborHash(),
            property: P.propertyName.cborHash(),
            value: property.valueHash(),
            sequenceNumber: sequenceNumber.cborHash()
        )
    }
}
