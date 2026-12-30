import Foundation

public struct GoguenRegistryEntry: Sendable, Codable, Equatable {
    public var subject: Subject?
    public var policy: WellKnown.Policy?
    public var name: Attested<WellKnown.Name>?
    public var description: Attested<WellKnown.Description>?
    public var ticker: Attested<WellKnown.Ticker>?
    public var url: Attested<WellKnown.Url>?
    public var logo: Attested<WellKnown.Logo>?
    public var decimals: Attested<WellKnown.Decimals>?

    public init(
        subject: Subject? = nil,
        policy: WellKnown.Policy? = nil,
        name: Attested<WellKnown.Name>? = nil,
        description: Attested<WellKnown.Description>? = nil,
        ticker: Attested<WellKnown.Ticker>? = nil,
        url: Attested<WellKnown.Url>? = nil,
        logo: Attested<WellKnown.Logo>? = nil,
        decimals: Attested<WellKnown.Decimals>? = nil
    ) {
        self.subject = subject
        self.policy = policy
        self.name = name
        self.description = description
        self.ticker = ticker
        self.url = url
        self.logo = logo
        self.decimals = decimals
    }

    package enum CodingKeys: String, CodingKey {
        case subject
        case policy
        case name
        case description
        case ticker
        case url
        case logo
        case decimals
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encodeIfPresent(subject, forKey: .subject)
        try c.encodeIfPresent(policy, forKey: .policy)
        try c.encodeIfPresent(name, forKey: .name)
        try c.encodeIfPresent(description, forKey: .description)
        try c.encodeIfPresent(ticker, forKey: .ticker)
        try c.encodeIfPresent(url, forKey: .url)
        try c.encodeIfPresent(logo, forKey: .logo)
        try c.encodeIfPresent(decimals, forKey: .decimals)
    }
}
