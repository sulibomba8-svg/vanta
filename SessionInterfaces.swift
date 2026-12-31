import Foundation

enum ModelCapability:Hashable {
    case reasoning, vision, audioInput, recognition, synthesis, realtime, tools, textDeltas
}
struct ProviderCapabilities {
    let supported:Set<ModelCapability>
    func accepts(_ needs:Set<ModelCapability>) -> Bool { needs.isSubset(of:supported) }
}
enum SessionEvent {
    case connected, transcript(String,final:Bool), reply(String), audio(Data), video(Data,at:TimeInterval)
    case interrupted, disconnected(retryable:Bool)
}
/// Future transports own bounded delivery and reconnect policy. HTTPS chat is request scoped.
protocol RealtimeTransport:AnyObject {
    var capabilities:ProviderCapabilities { get }
    func connect() async throws -> AsyncThrowingStream<SessionEvent,Error>
    func send(_ event:SessionEvent) async throws
    func interrupt()
    func disconnect()
}

enum ChatAdapter {
    static func body(config:ModelConfig,messages:[[String:Any]],mode:Int,maxTokens:Int) -> [String:Any] {
        var body:[String:Any] = ["model":config.model,"messages":messages,"temperature":0.2,"max_tokens":maxTokens,"stream":false]
        if config.url.host == "integrate.api.nvidia.com", config.model == ModelConfig.defaultModel {
            // Vanta consumes a strict JSON decision or the exact probe digits.
            body["chat_template_kwargs"] = ["enable_thinking":false]
        } else if config.url.host == "api.groq.com", config.model == "qwen/qwen3.8-27b" {
            body["reasoning_effort"] = ["none","low","high"][mode]
        }
        return body
    }
}
