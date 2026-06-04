import Testing
import Foundation
@testable import SwiftCardanoTokenRegistryClient

@Suite("ClientError")
struct ClientErrorTests {

    @available(*, deprecated)  // exercising the deprecated `.notFound` case
    @Test func notFoundEqualityKeyedBySubject() {
        #expect(ClientError.notFound(subject: "a") == .notFound(subject: "a"))
        #expect(ClientError.notFound(subject: "a") != .notFound(subject: "b"))
    }

    @Test func httpStatusEqualityKeyedByCode() {
        #expect(ClientError.httpStatus(code: 500, body: nil) == .httpStatus(code: 500, body: Data([1])))
        #expect(ClientError.httpStatus(code: 500, body: nil) != .httpStatus(code: 502, body: nil))
    }

    @Test func decodingEqualityKeyedByMessage() {
        #expect(ClientError.decoding(underlying: "x") == .decoding(underlying: "x"))
        #expect(ClientError.decoding(underlying: "x") != .decoding(underlying: "y"))
    }

    @available(*, deprecated)  // exercising the deprecated `.notFound` case
    @Test func differentVariantsAreNotEqual() {
        #expect(ClientError.notFound(subject: "a") != .decoding(underlying: "a"))
    }
}
