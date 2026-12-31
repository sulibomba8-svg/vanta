import Foundation

final class FixtureProtocol:URLProtocol {
    override class func canInit(with request:URLRequest) -> Bool { true }
    override class func canonicalRequest(for request:URLRequest) -> URLRequest { request }
    override func stopLoading() {}
    override func startLoading() {
        guard let url = request.url else { return }
        let local = url.host == "127.0.0.1"
        let auth = request.value(forHTTPHeaderField:"Authorization")
        let valid = request.httpMethod == "POST" && url.path.hasSuffix("/chat/completions") &&
            (local ? auth == nil : auth == "Bearer fixture")
        let stream = request.value(forHTTPHeaderField:"Accept") == "text/event-stream"
        let code = valid ? 200 : 401
        let json = #"{"choices":[{"message":{"content":"answer"},"finish_reason":"stop"}],"usage":{"total_tokens":18}}"#
        let sse = "data: {\"choices\":[{\"delta\":{\"content\":\"answer\"},\"finish_reason\":\"stop\"}]}\n\ndata: [DONE]\n\n"
        let response = HTTPURLResponse(url:url,statusCode:code,httpVersion:"HTTP/1.1",headerFields:["Content-Type":stream ? "text/event-stream":"application/json"])!
        client?.urlProtocol(self,didReceive:response,cacheStoragePolicy:.notAllowed)
        client?.urlProtocol(self,didLoad:Data((stream ? sse : json).utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}
