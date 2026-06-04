import Foundation

public enum TokenRegistryError: Error, Equatable, Sendable {
    case validation(String)
    case decoding(String)
    case signing(String)
    case verification(String)
    case policy(String)
}
