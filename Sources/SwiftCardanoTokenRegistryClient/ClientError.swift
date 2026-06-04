import Foundation

public enum ClientError: Error, Equatable, Sendable {
    /// Server returned a 404 (subject not in registry).
    /// - Note: `RegistryClient` no longer throws this — `fetchEntry` / `fetchProperty`
    ///   return `nil` and `batchQuery` returns an empty array. The case is retained
    ///   for SemVer; remove on the next major bump.
    @available(*, deprecated, message: "RegistryClient now returns nil on 404; this case is no longer thrown.")
    case notFound(subject: String)

    /// Server returned a non-success status code.
    case httpStatus(code: Int, body: Data?)

    /// Response body could not be decoded into the expected type.
    case decoding(underlying: String)

    /// Response had a non-JSON body where JSON was expected.
    case nonJSONResponse(body: Data?)

    public static func == (lhs: ClientError, rhs: ClientError) -> Bool {
        switch (lhs, rhs) {
        case (.notFound(let a), .notFound(let b)): return a == b
        case (.httpStatus(let a, _), .httpStatus(let b, _)): return a == b
        case (.decoding(let a), .decoding(let b)): return a == b
        case (.nonJSONResponse, .nonJSONResponse): return true
        default: return false
        }
    }
}
