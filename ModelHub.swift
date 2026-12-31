import Foundation

struct ProviderProfile {
    let name:String, base:String, defaults:[String]
    init(_ name:String,_ base:String,_ models:[String] = []) {
        self.name = name; self.base = base; defaults = models
    }
}
enum ModelHub {
    static let local = "http://127.0.0.1:11434/v1"
    static let profiles:[ProviderProfile] = [
        .init("NVIDIA NIM",ModelConfig.defaultEndpoint,[ModelConfig.defaultModel]),
        .init("OpenRouter","https://openrouter.ai/api/v1"),
        .init("Groq","https://api.groq.com/openai/v1",["qwen/qwen3.8-27b"]),
        .init("OpenAI GPT","https://api.openai.com/v1",["gpt-4.1-mini","gpt-4.1","gpt-4o-mini"]),
        .init("Anthropic Claude","https://api.anthropic.com/v1",["claude-sonnet-4-6","claude-opus-4-6"]),
        .init("DeepSeek","https://api.deepseek.com/v1",["deepseek-flash"]),
        .init("Google Gemini","https://generativelanguage.googleapis.com/v1beta/openai",["gemini-2.5-flash","gemini-2.5-pro"]),
        .init("xAI Grok","https://api.x.ai/v1",["grok-4.7"]),
        .init("Ollama · local",local),
        .init("Custom HTTPS","")
    ]
    static func base(_ input:String) -> String {
        var raw = input.trimmingCharacters(in:.whitespacesAndNewlines)
        while raw.hasSuffix("/") { raw.removeLast() }
        if raw.hasSuffix("/chat/completions") { raw.removeLast("/chat/completions".count) }
        return raw
    }
    static func nim(_ endpoint:String) -> Bool {
        URL(string:base(endpoint))?.host?.lowercased().trimmingCharacters(in:CharacterSet(charactersIn:".")) == "integrate.api.nvidia.com"
    }
    static func allows(_ id:String, endpoint:String) -> Bool {
        !nim(endpoint) || id == ModelConfig.defaultModel
    }
    static func profile(_ endpoint:String) -> ProviderProfile {
        let value = base(endpoint)
        return profiles.first { $0.base == value } ?? profiles.last!
    }
    static func billing(_ id:String,endpoint:String) -> String {
        let ep = base(endpoint)
        if ep == local { return "Local server · check model hosting" }
        if ep == profiles[1].base && (id.hasSuffix(":free") || id == "openrouter/free") { return "Free route · quota unconfirmed" }
        return "API usage may be billed"
    }
    static func permits(_ id:String,from selected:String,endpoint:String) -> Bool {
        allows(id,endpoint:endpoint) && (!billing(selected,endpoint:endpoint).hasPrefix("Free") || billing(id,endpoint:endpoint).hasPrefix("Free"))
    }
    static func isVision(_ id:String,metadata:[String:Any],endpoint:String) -> Bool {
        guard allows(id,endpoint:endpoint) else { return false }
        let arch = metadata["architecture"] as? [String:Any]
        if let modes = (arch?["input_modalities"] ?? metadata["input_modalities"] ?? metadata["supported_modalities"]) as? [String] {
            return modes.contains { $0.lowercased() == "image" }
        }
        return profile(endpoint).defaults.contains(id)
    }
    static func ollamaModels(_ session:URLSession,ids:[String]) async throws -> [String] {
        var result = [String]()
        for id in ids.prefix(32) {
            try Task.checkCancellation()
            if id.hasSuffix(":cloud") || id.contains("-cloud") { continue }
            var r = URLRequest(url:URL(string:"http://127.0.0.1:11434/api/show")!,timeoutInterval:4)
            r.httpMethod = "POST"; r.setValue("application/json",forHTTPHeaderField:"Content-Type")
            r.httpBody = try JSONSerialization.data(withJSONObject:["model":id])
            let (data,response) = try await session.data(for:r)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  let obj = try? JSONSerialization.jsonObject(with:data) as? [String:Any],
                  obj["remote_host"] == nil, (obj["capabilities"] as? [String])?.contains("vision") == true else { continue }
            result.append(id)
        }
        return result
    }
}

enum ProviderIssue {
    static func message(_ status:Int, data:Data = Data(), response:HTTPURLResponse? = nil) -> String {
        let obj = try? JSONSerialization.jsonObject(with:data) as? [String:Any]
        let error = obj?["error"] as? [String:Any]
        let embedded = (error?["code"] as? Int) ?? (error?["code"] as? String).flatMap(Int.init)
        let code = status == 200 ? (embedded ?? 0) : status
        let detail = ((error?["message"] as? String) ?? (obj?["detail"] as? String) ?? "").lowercased()
        let prefix = code == 0 ? "Provider · " : "HTTP \(code) · "
        let reason:String
        switch code {
        case 400,422: reason = detail.contains("context") ? "Context too long. Shorten the request." : "Request rejected. Check model, image format and options."
        case 401: reason = "Authentication failed. Check this provider’s API key."
        case 402: reason = "Payment required. Check credits and account limits."
        case 403: reason = "Access denied. Check model permissions and policy."
        case 404: reason = "Model or endpoint unavailable. Reload models."
        case 408,504: reason = "Provider timed out. Retry later."
        case 413: reason = "Image or request too large. Try Fast mode."
        case 429:
            let retry = response?.value(forHTTPHeaderField:"Retry-After").flatMap(Int.init)
            let wait = retry.map { $0 > 0 && $0 <= 86400 ? " Retry after \($0)s." : "" } ?? ""
            let daily = !detail.contains("not exceeded") && !detail.contains("no daily") && ["daily limit exceeded","daily quota exceeded","requests per day exceeded"].contains { detail.contains($0) }
            reason = (daily ? "Provider reports a daily limit." : "Rate limited. Check model availability and provider limits.") + wait
        case 500...599: reason = "Provider temporarily unavailable."
        default: reason = "Provider rejected the request. Check account and model settings."
        }
        return prefix+reason
    }
    static func network(_ e:URLError) -> VantaError {
        let m:String
        switch e.code {
        case .timedOut: m = "Request timed out. Check provider availability."
        case .notConnectedToInternet: m = "Network offline."
        case .cannotFindHost,.dnsLookupFailed: m = "Endpoint hostname could not be resolved."
        case .cannotConnectToHost: m = "Cannot reach endpoint. Check the server and port."
        case .secureConnectionFailed,.serverCertificateUntrusted: m = "Secure connection failed. Check the certificate."
        default: m = "Network request failed (\(e.errorCode))."
        }
        return VantaError(message:m)
    }
    static func streamUnsupported(_ status:Int,_ data:Data) -> Bool {
        let text = String(decoding:data.prefix(8192),as:UTF8.self).lowercased()
        return status == 501 || ([400,422].contains(status) && text.contains("stream") && ["unsupported","not support","not allowed","must be false"].contains(where:text.contains))
    }
    static func backoff(_ response:HTTPURLResponse?) -> UInt64? {
        guard let response, [502,503,504].contains(response.statusCode) else { return nil }
        let raw = response.value(forHTTPHeaderField:"Retry-After") ?? "0"
        guard let seconds = Int(raw), (0...4).contains(seconds) else { return nil }
        return UInt64(seconds)*1_000_000_000 + UInt64.random(in:300_000_000...650_000_000)
    }
}

struct PerformanceEngine {
    struct Stats {
        var attempts = 0, answers = 0, failed = 0, cancelled = 0, tokens = 0
        var latency = [Double](), first = [Double]()
        var remaining:String?
        var cost = 0.0, priced = 0
        mutating func usage(_ data:[String:Any]) {
            guard let usage = data["usage"] as? [String:Any] else { return }
            if let count = usage["total_tokens"] as? Int, (0...100_000_000).contains(count) { tokens += count }
            if let amount = usage["cost"] as? Double, amount.isFinite, amount >= 0 { cost += amount; priced += 1 }
        }
        var summary:String {
            let a = latency.sorted(), f = first.sorted()
            func timing(_ list:[Double]) -> String {
                let n = list.count
                guard n > 0 else { return "—" }
                return String(format:"%.0f/%.0f ms",(list[(n-1)/2]+list[n/2])/2,list[Int(ceil(Double(n)*0.95))-1])
            }
            let ms = timing(a)
            let firstMS = timing(f)
            let costs = priced == 0 ? "unreported" : String(format:"$%.5f (%d reports)",cost,priced)
            return "\(answers)/\(attempts) answered · \(failed) failed · \(cancelled) cancelled\nMedian/p95 \(ms) · first text \(firstMS)\nReported tokens \(tokens) · cost \(costs) · remaining requests \(remaining ?? "unknown")"
        }
    }
    var stats = [String:Stats]()
    private(set) var count = 0
    mutating func begin(_ key:String,limit:Int) throws {
        guard limit == 0 || count < limit else { throw VantaError(message:"Session request cap reached. Adjust it in Model Hub.") }
        if stats.count >= 64 && stats[key] == nil { stats.removeAll() }
        count += 1; stats[key,default:Stats()].attempts += 1
    }
    mutating func finish(_ key:String,ms:Double,first:Double?,success:Bool,cancelled:Bool) {
        guard var s = stats[key] else { return }
        if cancelled { s.cancelled += 1 }
        else if success {
            s.answers += 1
            s.latency = Array((s.latency+[ms]).suffix(32))
            if let first { s.first = Array((s.first+[first]).suffix(32)) }
        } else { s.failed += 1 }
        stats[key] = s
    }
    func reliable(_ key:String) -> Bool {
        guard let s = stats[key] else { return true }
        return s.failed == 0 || s.answers > 2*s.failed
    }
}

enum RouterAccount {
    static func summary(_ data:Data) throws -> String {
        guard let obj = try JSONSerialization.jsonObject(with:data) as? [String:Any],
              let account = obj["data"] as? [String:Any] else { throw VantaError(message:"Quota unavailable.") }
        var info = [String]()
        if let counts = account["free_model_daily_requests"] as? [String:Any],
           let remaining = counts["remaining"] as? Int, let limit = counts["limit"] as? Int, remaining >= 0, limit >= remaining {
            info.append("Free today (UTC): \(remaining) of \(limit) left")
        }
        if let cap = account["limit_remaining"] as? Double, cap.isFinite {
            info.append(String(format:"Key budget remaining: $%.3f",cap))
        }
        return info.isEmpty ? "No numeric quota reported for this key." : info.joined(separator:" · ")
    }
}

enum RetrySignal:Error { case delayed(UInt64), buffered }

struct TokenTariff {
    let input:Double, output:Double
    init?(_ entry:[String:Any]) {
        guard let prices = entry["pricing"] as? [String:Any],
              let a = prices["prompt"] as? String, let b = prices["completion"] as? String,
              let x = Double(a), let y = Double(b), x.isFinite, y.isFinite,
              x >= 0, y >= 0, x < 1, y < 1 else { return nil }
        input = x; output = y
    }
    var example:String { String(format:"Example: $%.5f for 1k input + 500 output tokens, excluding extras",input*1000+output*500) }
}

/// Only metadata reported in this catalog response. Absent fields stay unknown.
struct CatalogEvidence {
    let input:[String]?, output:[String]?, parameters:[String]?, context:Int?
    init(_ item:[String:Any]) {
        let a = item["architecture"] as? [String:Any]
        input = (a?["input_modalities"] ?? item["input_modalities"]) as? [String]
        output = (a?["output_modalities"] ?? item["output_modalities"]) as? [String]
        parameters = item["supported_parameters"] as? [String]
        context = item["context_length"] as? Int
    }
    var summary:String {
        func flag(_ list:[String]?,_ name:String) -> String {
            guard let list else { return "?" }
            return list.contains(name) ? "yes" : "unlisted"
        }
        let tokens = context.flatMap { $0 > 0 ? String($0) : nil } ?? "?"
        return "Catalog · context "+tokens+" · tools "+flag(parameters,"tools")+" · audio in/out "+flag(input,"audio")+"/"+flag(output,"audio")
    }
}

enum StreamFrame {
    static func parse(_ payload:String) throws -> [String:Any] {
        guard let object = try? JSONSerialization.jsonObject(with:Data(payload.utf8)) as? [String:Any] else {
            throw VantaError(message:"Malformed stream. Incomplete output discarded.")
        }
        if object["error"] != nil { throw VantaError(message:ProviderIssue.message(200,data:Data(payload.utf8))) }
        return object
    }
}
