import Foundation

enum Steering: Equatable {
    case pause, resume, stop, redirect(String), enqueue
    static func parse(_ text: String) -> Self {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        let normalized = input.lowercased().replacingOccurrences(of: "’", with: "'")
        if ["stop", "cancel", "stop everything", "cancel everything", "stop what you're doing"].contains(normalized) { return .stop }
        if ["wait", "hold on", "pause", "pause task", "don't do that", "wait, don't do that", "wait don't do that"].contains(normalized) { return .pause }
        if ["resume", "resume task", "continue task"].contains(normalized) { return .resume }
        let pattern = #"(?i)^(?:actually|instead|change of plan|stop what you['’]re doing and|stop and|wait[, ]+instead|do this instead)[,: ]+(.+)$"#
        if let match = try? NSRegularExpression(pattern: pattern).firstMatch(in: input, range: NSRange(input.startIndex..., in: input)),
           let range = Range(match.range(at: 1), in: input) {
            let value = String(input[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !value.isEmpty { return .redirect(value) }
        }
        return .enqueue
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
              Steering.parse("How do I stop this?") == .enqueue,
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
