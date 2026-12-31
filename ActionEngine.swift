import AppKit

enum ActionPhase:String {
    case planned, attempted, executing, executed, verified, unverified, failed, interrupted
    var closed:Bool { [.verified,.unverified,.failed,.interrupted].contains(self) }
    func permits(_ next:Self) -> Bool {
        if closed { return false }
        if next == .failed || next == .interrupted { return true }
        switch (self,next) {
        case (.planned,.attempted),(.attempted,.executing),(.executing,.executed),
             (.executed,.verified),(.executed,.unverified): return true
        default: return false
        }
    }
}

/// Only transient numeric target identity is retained. No titles, prompts, keys or text.
struct ActionEvent {
    let trace:Int, step:Int, kind:String, display:CGDirectDisplayID?, pid:pid_t?
    let point:CGPoint?, started:Double, date:Date
    var phase:ActionPhase = .planned
    var time:Double
    var summary:String {
        let location = point.map { " @ \(Int($0.x)),\(Int($0.y))" } ?? ""
        let target = pid.map { " · pid \($0)" } ?? ""
        return "#\(trace).\(step)  \(kind) · \(phase.rawValue)\(target)\(location) · \(Int((time-started)*1000)) ms"
    }
}

struct EventEngine {
    private(set) var current:ActionEvent?
    private(set) var history:[ActionEvent] = []
    var limit = 48 { didSet { trim() } }
    private mutating func trim() { history.removeFirst(max(0,history.count-max(0,limit))) }
    mutating func clear() { history.removeAll(); current = nil }
    mutating func plan(_ event:ActionEvent) {
        if let active = current, !active.phase.closed { return }
        current = event
        append(event)
    }
    private mutating func append(_ event:ActionEvent) {
        guard limit > 0 else { return }
        history.append(event); trim()
    }
    @discardableResult mutating func advance(_ state:ActionPhase, trace:Int, now:Double) -> Bool {
        guard var event = current, event.trace == trace, event.phase.permits(state), now >= event.time else { return false }
        event.phase = state; event.time = now; current = event; append(event)
        return true
    }
}

enum ActionEngine {
    static func point(_ action:Action, bounds:CGRect) -> CGPoint? {
        guard ["move","click","double_click"].contains(action.type), let x = action.x, let y = action.y,
              bounds.width >= 1, bounds.height >= 1, (0...1000).contains(x), (0...1000).contains(y) else { return nil }
        return CGPoint(x:bounds.minX + (bounds.width-1)*x/1000,y:bounds.minY + (bounds.height-1)*y/1000)
    }
    static func post(_ events:[CGEvent?]) throws {
        guard !events.isEmpty, events.allSatisfy({ $0 != nil }) else { throw VantaError(message:"Input event creation failed.") }
        try Task.checkCancellation()
        for event in events { InputOrigin.post(event) }
    }
    static func mouse(_ action:Action, bounds:CGRect, source:CGEventSource) throws {
        guard let point = point(action,bounds:bounds) else { throw VantaError(message:"Invalid pointer target.") }
        var events = [CGEvent(mouseEventSource:source,mouseType:.mouseMoved,mouseCursorPosition:point,mouseButton:.left)]
        if action.type != "move" {
            for i in 1...(action.type == "double_click" ? 2 : 1) {
                for kind in [CGEventType.leftMouseDown,.leftMouseUp] {
                    let event = CGEvent(mouseEventSource:source,mouseType:kind,mouseCursorPosition:point,mouseButton:.left)
                    event?.setIntegerValueField(.mouseEventClickState,value:Int64(i))
                    events.append(event)
                }
            }
        }
        try post(events)
    }
}

/// Rolling measurements independent of network timing.
struct TimingWindow {
    private(set) var values:[Double] = []
    mutating func record(_ duration:Double) {
        guard duration >= 0, duration.isFinite else { return }
        if values.count == 128 { values.removeFirst() }
        values.append(duration*1000)
    }
    var summary:String {
        let sorted = values.sorted(), n = sorted.count
        guard n > 0 else { return "no samples" }
        let median = (sorted[(n-1)/2]+sorted[n/2])/2
        return String(format:"%.3f / %.3f ms (n=%d)",median,sorted[Int(ceil(Double(n)*0.95))-1],n)
    }
}
