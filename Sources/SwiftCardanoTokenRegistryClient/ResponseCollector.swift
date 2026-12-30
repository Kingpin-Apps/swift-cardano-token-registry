import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Loads one response, up to a size limit, without following a redirect to
/// another server.
///
/// It is the delegate of its task alone, so the session keeps its own delegate
/// for everything else, such as authentication. A session calls the delegate
/// of a task one call at a time, and `load` sets the continuation before the
/// task starts, so the state needs no lock.
final class ResponseCollector: NSObject, URLSessionDataDelegate, @unchecked Sendable {
    private let limit: Int
    private var body = Data()
    private var exceededLimit = false
    private var continuation: CheckedContinuation<(Data, URLResponse), any Error>?

    private init(limit: Int) {
        self.limit = limit
    }

    /// The response to `request`, and its body.
    /// - Throws: ``ClientError/decoding(underlying:)`` when the body, once
    ///   decompressed, is larger than `limit` bytes, or the session's own error.
    static func load(_ request: URLRequest, session: URLSession, limit: Int) async throws -> (Data, URLResponse) {
        let collector = ResponseCollector(limit: limit)
        #if canImport(FoundationNetworking)
        // This Foundation never calls the delegate of a task, only that of a session. The
        // new session has the caller's configuration, but not the caller's delegate.
        let session = URLSession(configuration: session.configuration, delegate: collector, delegateQueue: nil)
        defer { session.finishTasksAndInvalidate() }
        let task = session.dataTask(with: request)
        #else
        let task = session.dataTask(with: request)
        task.delegate = collector
        #endif
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                collector.continuation = continuation
                task.resume()
            }
        } onCancel: {
            task.cancel()
        }
    }

    func urlSession(
        _ session: URLSession,
        task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest,
        completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        // A refused redirect ends the task with the redirect itself as its response.
        let staysOnServer = Self.server(of: request.url) == Self.server(of: task.originalRequest?.url)
        completionHandler(staysOnServer ? request : nil)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        guard !exceededLimit else { return }
        guard data.count <= limit - body.count else {
            exceededLimit = true
            body = Data()
            dataTask.cancel()
            return
        }
        body.append(data)
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        let result: Result<(Data, URLResponse), any Error>
        if exceededLimit {
            result = .failure(ClientError.decoding(underlying: "the response is larger than \(limit) bytes"))
        } else if let error {
            result = .failure(error)
        } else if let response = task.response {
            result = .success((body, response))
        } else {
            result = .failure(URLError(.badServerResponse))
        }
        continuation?.resume(with: result)
        continuation = nil
    }

    /// The scheme, host and port of a URL, the port given even when it is the usual one.
    private static func server(of url: URL?) -> [String] {
        let scheme = url?.scheme?.lowercased() ?? ""
        let port = url?.port ?? (scheme == "https" ? 443 : 80)
        return [scheme, url?.host?.lowercased() ?? "", String(port)]
    }
}
