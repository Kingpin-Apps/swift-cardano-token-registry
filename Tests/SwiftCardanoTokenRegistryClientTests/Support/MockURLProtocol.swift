import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// URLProtocol-based stub for `URLSession` testing. Register responses with
/// `MockURLProtocol.setResponse(.ok(body), for: url)` before issuing requests
/// through a session whose configuration registers this protocol. All static
/// state is funnelled through the internal `NSLock` so callers don't have to
/// rely on the test suite being `.serialized`.
final class MockURLProtocol: URLProtocol, @unchecked Sendable {

    enum Response {
        case ok(Data)
        case status(Int, Data)
        case error(any Error)
        case redirect(to: URL)
    }

    nonisolated(unsafe) private static var responses: [URL: Response] = [:]
    nonisolated(unsafe) private static var capturedRequests: [URLRequest] = []
    private static let lock = NSLock()

    static func setResponse(_ response: Response, for url: URL) {
        lock.lock(); defer { lock.unlock() }
        responses[url] = response
    }

    static func captured() -> [URLRequest] {
        lock.lock(); defer { lock.unlock() }
        return capturedRequests
    }

    static func reset() {
        lock.lock(); defer { lock.unlock() }
        responses.removeAll()
        capturedRequests.removeAll()
    }

    static func session() -> URLSession {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockURLProtocol.self]
        return URLSession(configuration: config)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lock.lock()
        Self.capturedRequests.append(request)
        let response = request.url.flatMap { Self.responses[$0] }
        Self.lock.unlock()

        guard let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badURL))
            return
        }

        switch response {
        case .none:
            let http = HTTPURLResponse(url: url, statusCode: 404, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data())
        case .ok(let data):
            let http = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: ["Content-Type": "application/json"])!
            client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
        case .status(let code, let data):
            let http = HTTPURLResponse(url: url, statusCode: code, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
        case .redirect(let target):
            // The session answers by stopping this load, unless it refuses the redirect.
            let http = HTTPURLResponse(url: url, statusCode: 302, httpVersion: nil, headerFields: ["Location": target.absoluteString])!
            client?.urlProtocol(self, wasRedirectedTo: URLRequest(url: target), redirectResponse: http)
            client?.urlProtocol(self, didReceive: http, cacheStoragePolicy: .notAllowed)
        case .error(let error):
            client?.urlProtocol(self, didFailWithError: error)
            return
        }

        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
