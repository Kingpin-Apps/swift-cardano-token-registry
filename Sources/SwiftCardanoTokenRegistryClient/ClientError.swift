import Foundation

public enum ClientError: Error, Equatable, Sendable {
    /// Server returned a 404 (subject not in registry).
    /// - Note: `RegistryClient` no longer throws this — `fetchEntry` / `fetchProperty`
    ///   return `nil` and `batchQuery` throws ``httpStatus(code:body:)``. The case is retained
    ///   for SemVer; remove on the next major bump.
    @available(*, deprecated, message: "RegistryClient now returns nil on 404; this case is no longer thrown.")
    case notFound(subject: String)

    /// Server returned a non-success status code, such as a redirect to another
    /// server, which is not followed. `body` holds the first 4 KiB at most.
    case httpStatus(code: Int, body: Data?)

    /// Response body could not be used: it could not be decoded into the expected
    /// type, is for another subject, or is too large.
    case decoding(underlying: String)

    /// Response was not an HTTP response. `body` holds the first 4 KiB at most.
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
