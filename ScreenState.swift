import AppKit
import ApplicationServices

struct ScreenStateEngine {
    private(set) var target:ScreenTarget?
    private(set) var records:[String:ControlRecord] = [:]
    private(set) var native:AccessibilityObservation?
    private(set) var delta = LayoutDelta()
    private(set) var revision = 0
    private(set) var rich = false
    mutating func update(_ value:AccessibilityObservation, target:ScreenTarget, rich:Bool) {
        let switched = self.target != target || native?.windowTitle != value.windowTitle || native?.windowBounds != value.windowBounds
        var changed = switched || native?.focusedRole != value.focusedRole || native?.modal != value.modal
        if switched { records.removeAll(keepingCapacity:true) }
        delta = LayoutDelta()
        var found = Set<String>()
        for node in value.nodes {
            found.insert(node.path)
            if records[node.path] != node { delta.compare(records[node.path],node); records[node.path] = node; changed = true }
        }
        for id in records.keys.filter({ !found.contains($0) }) { delta.disappeared += 1; records.removeValue(forKey:id); changed = true }
        if changed { revision += 1 }
        self.target = target; native = value; self.rich = rich
    }
    func cached(_ target:ScreenTarget,rich:Bool,now:Double) -> AccessibilityObservation? {
        guard target == self.target, self.rich == rich, let native, now >= native.started, now-native.started <= 0.20 else { return nil }
        return native
    }
    func find(app:String? = nil,window:String? = nil,role:String? = nil,label:String? = nil,id:String? = nil,now:Double) -> [ControlRecord] {
        guard let target, cached(target,rich:rich,now:now) != nil,
              app == nil || target.appName == app, window == nil || native?.windowTitle == window else { return [] }
        return records.values.filter { item in
            (role == nil || role == item.role) && (id == nil || id == item.identifier) &&
            (label == nil || item.name.caseInsensitiveCompare(label!) == .orderedSame)
        }
    }
}

enum ElementResolver {
    enum Match:Equatable {
        case native(ControlRecord), visual(VisualLabel), ambiguous([String]), missing, stale
        var confidence:Float {
            switch self { case .native: return 1; case .visual(let label): return label.confidence; default:return 0 }
        }
    }
    static func resolve(_ nodes:[ControlRecord], role:String?, name:String, age:Double, visual:[VisualLabel] = []) -> Match {
        guard age >= 0 && age <= 0.5 else { return .stale }
        guard !name.isEmpty else { return .missing }
        let hits = nodes.filter { ($0.role == role || role == nil) && $0.name.caseInsensitiveCompare(name) == .orderedSame }
        if hits.count > 1 { return .ambiguous(hits.map(\.path)) }
        if let item = hits.first { return .native(item) }
        let labels = visual.filter { $0.text.caseInsensitiveCompare(name) == .orderedSame }
        if labels.count > 1 { return .ambiguous(labels.map { NSStringFromRect($0.rect) }) }
        if let label = labels.first, label.confidence >= 0.75 { return .visual(label) }
        return .missing
    }
    static func point(_ action:Action,bounds:CGRect,nodes:[ControlRecord]) -> Match {
        guard let p = ActionEngine.point(action,bounds:bounds) else { return .missing }
        let hits = nodes.filter { $0.isControl && $0.bounds?.contains(p) == true }
        if hits.count > 1 { return .ambiguous(hits.map(\.path)) }
        return hits.first.map(Match.native) ?? .missing
    }
    static func sameControl(_ a:ControlRecord,_ b:ControlRecord) -> Bool {
        a.role == b.role && a.subrole == b.subrole && a.name == b.name && a.identifier == b.identifier &&
        a.bounds != nil && a.bounds == b.bounds && b.enabled != false && (!a.identifier.isEmpty || !a.name.isEmpty)
    }
    static func toggled(_ a:ControlRecord,_ b:ControlRecord) -> Bool {
        sameControl(a,b) && ["AXCheckBox","AXSwitch"].contains(a.role) &&
        ((a.value == "0" && b.value == "1") || (a.value == "1" && b.value == "0"))
    }
}

enum LocalQuestion {
    case window, focus, inventory, named(String,String)
    static func parse(_ text:String) -> Self? {
        let q = text.lowercased().trimmingCharacters(in:CharacterSet(charactersIn:"? "))
        if ["what controls are here","list controls","what can i click","qué controles hay"].contains(q) { return .inventory }
        if ObservationEngine.focusedRoleQuestion(q) { return .focus }
        if ["what window is active","which window is active"].contains(q) { return .window }
        for (prefix,role) in [("where is the button ","AXButton"),("where is the text field ","AXTextField")] {
            if q.hasPrefix(prefix) {
                let quoted = q.dropFirst(prefix.count)
                guard quoted.count > 2, quoted.count <= 82, quoted.first == "\"", quoted.last == "\"",
                      !quoted.dropFirst().dropLast().contains("\""), !TrustedPolicy.sensitiveText(q) else { return nil }
                return .named(role,String(quoted.dropFirst().dropLast()))
            }
        }
        return nil
    }
    func answer(_ value:AccessibilityObservation?,target:ScreenTarget) -> String? {
        guard let value else { return nil }
        switch self {
        case .inventory:
            let list = value.nodes.filter { $0.isControl && !$0.name.isEmpty && PerceptionEngine.kind($0) != .field && $0.enabled != false }
            guard !list.isEmpty else { return nil }
            return "Visible controls (partial) · "+list.prefix(10).map { $0.name+" ("+String($0.role.dropFirst(2))+")" }.joined(separator:", ")
        case .window: return value.windowTitle.isEmpty ? nil : "Window · "+value.windowTitle
        case .focus: return value.focusedRole.isEmpty ? nil : "Focused control · "+value.focusedRole
        case let .named(role,name):
            switch ElementResolver.resolve(value.nodes,role:role,name:name,age:ProcessInfo.processInfo.systemUptime-value.started) {
            case .ambiguous: return "Several controls match. Specify which one you mean."
            case .native(let node):
                guard let box = node.bounds, let window = target.windowBounds, window.contains(CGPoint(x:box.midX,y:box.midY)) else { return nil }
                return node.name+" · "+Self.location((box.midX-window.minX)/window.width,(box.midY-window.minY)/window.height)+" of the window"+(node.enabled == false ? " · disabled" : "")
            default: return nil
            }
        }
    }
    static func location(_ x:CGFloat,_ y:CGFloat) -> String {
        (y < 0.33 ? "upper" : y > 0.67 ? "lower" : "middle")+" "+(x < 0.33 ? "left" : x > 0.67 ? "right" : "center")
    }
}

@MainActor final class ObservationCoordinator {
    typealias Reader = (pid_t?,Bool) async -> AccessibilityObservation?
    private let reader:Reader
    private var job:Task<AccessibilityObservation?,Never>?
    private var key:ScreenTarget?
    private var detail = false
    private var ticket = 0
    private(set) var state = ScreenStateEngine()
    private(set) var hits = 0, reads = 0
    init(reader:@escaping Reader = AccessibilityEngine.read) { self.reader = reader }
    func invalidate() {
        ticket += 1; job?.cancel(); job = nil; key = nil; state = ScreenStateEngine()
    }
    func observe(_ target:ScreenTarget, rich:Bool, fresh:Bool = false) async -> AccessibilityObservation? {
        guard !Task.isCancelled else { return nil }
        if !fresh, let value = state.cached(target,rich:rich,now:ProcessInfo.processInfo.systemUptime) { hits += 1; return value }
        if !fresh, let job, key == target, detail == rich {
            let token = ticket
            let result = await job.value
            return token == ticket && !Task.isCancelled ? result : nil
        }
        let prior = job
        prior?.cancel()
        ticket += 1; let token = ticket
        key = target; detail = rich
        let task = Task { [reader] in
            _ = await prior?.value
            guard !Task.isCancelled else { return nil as AccessibilityObservation? }
            guard let value = await reader(target.pid,rich), !Task.isCancelled else { return nil }
            if let w = value.windowBounds, let expected = target.windowBounds,
               abs(w.minX-expected.minX)>3 || abs(w.minY-expected.minY)>3 || abs(w.width-expected.width)>3 || abs(w.height-expected.height)>3 {
                return nil
            }
            return value
        }
        job = task; reads += 1
        let value = await task.value
        guard ticket == token else { return nil }
        job = nil
        guard !Task.isCancelled, let value else { state = ScreenStateEngine(); return nil }
        state.update(value,target:target,rich:rich)
        return value
    }
}
