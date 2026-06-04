import Foundation
import SwiftCardanoTokenRegistry

/// Request body for `POST /metadata/query`. `subjects` is required; `properties`
/// optionally narrows the response to a subset of attested fields per subject.
public struct BatchQueryRequest: Sendable, Codable {
    public var subjects: [String]
    public var properties: [String]?

    public init(subjects: [Subject], properties: [String]? = nil) {
        self.subjects = subjects.map(\.value)
        self.properties = properties
    }

    public init(subjects: [String], properties: [String]? = nil) {
        self.subjects = subjects
        self.properties = properties
    }
}

/// Response body for `POST /metadata/query`.
public struct BatchQueryResponse: Sendable, Codable {
    public var subjects: [GoguenRegistryEntry]

    public init(subjects: [GoguenRegistryEntry]) {
        self.subjects = subjects
    }
}
