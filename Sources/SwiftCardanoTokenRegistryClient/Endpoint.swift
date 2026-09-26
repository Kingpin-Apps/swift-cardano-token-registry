import Foundation

/// Well-known deployments of the Cardano Foundation's metadata-server.
/// The server's path layout (`/metadata/{subject}`) is rooted at these URLs.
public enum Endpoint {
    /// Mainnet deployment maintained by the Cardano Foundation.
    public static let mainnet = URL(string: "https://tokens.cardano.org")!

    /// Preprod testnet deployment. The testnets share one metadata server,
    /// so this is the same URL as ``preview``.
    public static let preprod = URL(string: "https://metadata.world.dev.cardano.org")!

    /// Preview testnet deployment. The testnets share one metadata server,
    /// so this is the same URL as ``preprod``.
    public static let preview = URL(string: "https://metadata.world.dev.cardano.org")!
}
