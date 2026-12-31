import Foundation

enum Steering: Equatable {
    case pause, resume, stop, redirect(String), instruction
    private static let redirectPattern = try? NSRegularExpression(pattern: #"(?i)^(?:actually|instead|change of plan|stop what you['’]re doing and|stop and|wait[, ]+instead|do this instead)[,: ]+(.+)$"#)
    static func parse(_ text: String) -> Self {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        let normalized = input.lowercased().replacingOccurrences(of: "’", with: "'")
        if ["para", "detente", "cancela", "cancelar", "stop", "cancel", "stop everything", "cancel everything", "stop what you're doing"].contains(normalized) { return .stop }
        if ["espera","pausa","pausar","wait", "hold on", "pause", "pause task", "don't do that", "wait, don't do that", "wait don't do that"].contains(normalized) { return .pause }
        if ["continúa","reanuda","reanudar","resume", "resume task", "continue task"].contains(normalized) { return .resume }
        if let match = redirectPattern?.firstMatch(in:input,range:NSRange(input.startIndex...,in:input)),
           let range = Range(match.range(at: 1), in: input) {
            let value = String(input[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty { return .redirect(value) }
        }
        return .instruction
    }
}

struct AgentSession {
    struct Checkpoint {
        let goal: String
        let vision: Bool
        let evidence: [String]
        let steps: Int
        let started: TimeInterval
    }
    private(set) var current: Checkpoint?
    private(set) var paused: Checkpoint?
    private(set) var events: [String] = []
    private(set) var completed = 0, failed = 0, cancelled = 0
    private(set) var lastDispatch: TimeInterval?
    private var outstanding = 0
    var unverified: Bool { outstanding > 0 }
    var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
    mutating func log(_ event: String) {
        let elapsed = current.map { String(format:"%.2fs  ", max(0, now - $0.started)) } ?? ""
        events.append(elapsed + String(event.prefix(160)))
        if events.count > 60 { events.removeFirst(events.count - 60) }
    }
    mutating func start(_ goal: String, vision: Bool, restoring: Checkpoint? = nil) {
        current = Checkpoint(goal: goal, vision: vision, evidence: restoring?.evidence ?? [], steps: restoring?.steps ?? 0, started: now)
        paused = nil; lastDispatch = nil; if restoring == nil { outstanding = 0 }
        log(restoring == nil ? "Started" : "Resumed · rechecking context")
    }
    mutating func dispatched(_ kind: String) {
        let time = now
        if let lastDispatch { log(String(format:"%.2fs since prior action", time - lastDispatch)) }
        lastDispatch = time; outstanding += 1
        observe("Dispatched \(kind) · outcome unknown")
    }
    mutating func observe(_ message: String, verified: Bool = false) {
        guard let c = current else { return }
        current = Checkpoint(goal:c.goal, vision:c.vision, evidence:Array((c.evidence + [message]).suffix(8)), steps:c.steps, started:c.started)
        if verified { outstanding = max(0, outstanding - 1) }
        log(message)
    }
    mutating func suspend(step: Int) {
        guard let c = current else { return }
        log("Paused · pending proposals discarded")
        paused = Checkpoint(goal:c.goal, vision:c.vision, evidence:c.evidence, steps:step, started:c.started)
        current = nil
    }
    enum Outcome { case complete, failed, cancelled }
    mutating func end(_ outcome: Outcome) {
        guard current != nil || paused != nil else { return }
        switch outcome {
        case .complete: completed += 1; log(unverified ? "Response ready · effect unverified" : "Response ready")
        case .failed: failed += 1; log("Failed")
        case .cancelled: cancelled += 1; log("Cancelled")
        }
        current = nil; paused = nil
    }
    var summary: String { "\(completed) replies · \(failed) failed · \(cancelled) cancelled" }
}

enum AgentPolicy {
    static func model(_ selected: String, measurements: [String: Double], mode: Int, enabled: Bool, eligible: (String) -> Bool) -> String {
        guard enabled, mode == 0 else { return selected }
        return measurements.filter { $0.value.isFinite && $0.value > 0 && eligible($0.key) }
            .min { $0.value < $1.value }?.key ?? selected
    }
    static func test() throws {
        guard Steering.parse("Wait, don’t do that.") == .pause,
              Steering.parse("Actually, open Notes.") == .redirect("open Notes"),
              Steering.parse("Stop what you're doing and open Safari") == .redirect("open Safari"),
              Steering.parse("How do I stop this?") == .instruction,
              Steering.parse("stop!") == .stop, Steering.parse("resume") == .resume else { throw VantaError(message:"Steering regression") }
        var s = AgentSession()
        s.start("check", vision:true); s.dispatched("click"); s.suspend(step:2)
        guard let saved = s.paused, saved.steps == 2, s.current == nil else { throw VantaError(message:"Pause regression") }
        s.start(saved.goal, vision:false, restoring:saved)
        guard s.current?.vision == false, s.unverified, s.current?.evidence.count == 1 else { throw VantaError(message:"Resume regression") }
        s.dispatched("open"); s.observe("focused", verified:true)
        guard s.unverified else { throw VantaError(message:"Lost unverified action") }
        s.end(.cancelled); s.end(.complete)
        for i in 0..<100 { s.log(String(i)) }
        guard s.events.count == 60, s.cancelled == 1, s.completed == 0,
              model("manual", measurements:["fast":1,"blocked":0.5], mode:0, enabled:true, eligible: { $0 == "fast" }) == "fast",
              model("manual", measurements:["fast":1], mode:2, enabled:true, eligible: { _ in true }) == "manual" else { throw VantaError(message:"Agent policy regression") }
    }
}

enum ExecutionPhase: String {
    case idle, listening, understanding, starting, executing, waiting, completed, failed, cancelled, paused, review
}

struct TaskClock {
    private(set) var phase = ExecutionPhase.idle
    private var since = ProcessInfo.processInfo.systemUptime
    private var start: TimeInterval?
    private var first = false
    mutating func begin() {
        since = ProcessInfo.processInfo.systemUptime
        start = since
        first = false
        phase = .understanding
    }
    mutating func move(_ next: ExecutionPhase) -> String? {
        guard next != phase else { return nil }
        let now = ProcessInfo.processInfo.systemUptime
        defer { phase = next; since = now }
        guard let start else { return nil }
        var line = String(format:"%@ %.0f ms → %@", phase.rawValue, (now-since)*1000, next.rawValue)
        if next == .executing && !first {
            first = true
            line += String(format:" · first dispatch %.0f ms",(now-start)*1000)
        }
        if [.completed,.cancelled,.failed].contains(next) {
            line += String(format:" · total %.0f ms",(now-start)*1000)
            self.start = nil
        }
        return line
    }
}

enum IntentPreview {
    static func summary(_ input: String) -> String {
        let clean = input.split(whereSeparator: { $0.isWhitespace }).joined(separator:" ")
        if TrustedPolicy.sensitiveText(clean) { return "Private instruction" }
        return clean.count <= 92 ? clean : String(clean.prefix(89)) + "…"
    }
    // Only explicitly independent questions or narrow, self-contained requests.
    static func independent(_ text: String, active: Bool) -> String? {
        for prefix in ["meanwhile, ", "meanwhile ", "separate question: ", "in parallel, "] where text.lowercased().hasPrefix(prefix) {
            let body = String(text.dropFirst(prefix.count))
            if body.range(of:#"(?i)^(what|who|when|why|how|explain|define|translate|calculate)\b"#,options:.regularExpression) != nil { return body }
        }
        guard active, text.range(of:#"(?i)^(?:what is|what's|calculate)\s+[0-9][0-9 +*/%.?()×÷-]*$"#,options:.regularExpression) != nil else { return nil }
        return text
    }
}

struct VoiceGate {
    var floor: Float = 0.002
    var lastSpeech: TimeInterval?
    mutating func sample(_ rms: Float, at now: TimeInterval) -> Float {
        guard rms.isFinite else { return 0 }
        let speaking = rms > max(0.007, floor * 3)
        if speaking { lastSpeech = now }
        else { floor = floor * 0.94 + min(0.025,rms) * 0.06 }
        return min(1,max(0,(rms-floor)*12))
    }
    func delay(_ text: String, profile: Int) -> Double {
        let base = [0.75,0.35,1.3][max(0,min(2,profile))]
        let word = text.lowercased().split(separator:" ").last.map(String.init) ?? ""
        if ["and","then","to","the","or","with","actually","instead","and then","y","después","el","la","de"].contains(word) || text.hasSuffix(",") { return max(1.05,base) }
        return base
    }
}

enum SpeechLead {
    static func sentence(_ text:String) -> String? {
        let excerpt = String(text.prefix(220))
        guard !excerpt.contains("://"), !excerpt.contains("@"), !excerpt.contains("\u{60}"),
              !TrustedPolicy.sensitiveText(excerpt),
              let boundary = excerpt.range(of:#"[.!?]\s+(?=\S)"#,options:.regularExpression) else { return nil }
        let part = String(excerpt[..<boundary.upperBound]).trimmingCharacters(in:.whitespacesAndNewlines)
        return part.count >= 12 ? part : nil
    }
    static func remaining(_ text:String, after lead:String) -> String? {
        guard text.hasPrefix(lead) else { return nil }
        return String(text.prefix(1200).dropFirst(lead.count)).trimmingCharacters(in:.whitespacesAndNewlines)
    }
}

/// Speech receives every buffer. Metering permits one pending main-thread event.
final class AudioMeterGate: @unchecked Sendable {
    private let lock = NSLock()
    private var pending = false
    private var next = 0.0
    func reserve(at now:Double) -> Bool {
        guard lock.try() else { return false }
        defer { lock.unlock() }
        guard !pending, now >= next else { return false }
        pending = true; next = now+0.055
        return true
    }
    func release() { lock.lock(); pending = false; lock.unlock() }
}

/// Shared monotonic timing only. No media or transcripts are retained.
struct LiveSessionClock {
    var speech:Double?
    var frame:Double?
    mutating func reset() { speech = nil; frame = nil }
    var alignment:String {
        guard let speech, let frame, abs(frame-speech) < 10 else { return "No recent voice/frame pair" }
        return String(format:"Frame arrival relative to speech: %+.0f ms",(frame-speech)*1000)
    }
    static func samplingRate(_ desired:Int,thermal:ProcessInfo.ThermalState,lowPower:Bool) -> Int {
        if thermal == .serious || thermal == .critical { return min(desired,4) }
        return lowPower ? min(desired,8) : desired
    }
}

/// Scheduling uses a monotonic clock. A stale partial must not commit over active speech.
enum AudioEngine {
    enum Endpoint:Equatable { case wait, commit, repeatPrompt }
    static func endpoint(partialAge:Double,silence:Double,delay:Double) -> Endpoint {
        if silence < 0.23 { return partialAge >= delay+2.5 ? .repeatPrompt : .wait }
        return partialAge >= delay ? .commit : .wait
    }
}
