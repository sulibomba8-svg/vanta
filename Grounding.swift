import AppKit

/// AX roles are evidence of affordances. Text and images alone never authorize input.
enum PerceptionEngine {
    enum Kind:String { case command, field, choice, navigation, container, dialog, content, unknown }
    static func kind(_ node:ControlRecord) -> Kind {
        switch node.role {
        case "AXButton","AXMenuButton","AXMenuItem","AXMenuBarItem","AXDisclosureTriangle": return .command
        case "AXTextField","AXTextArea","AXSearchField","AXComboBox": return .field
        case "AXCheckBox","AXSwitch","AXRadioButton","AXPopUpButton": return .choice
        case "AXLink","AXTab","AXIncrementor","AXSlider","AXScrollBar": return .navigation
        case "AXSheet","AXDialog","AXAlert": return .dialog
        case "AXWindow": return node.subrole.contains("Dialog") ? .dialog : .container
        case "AXMenu","AXMenuBar","AXToolbar","AXWebArea","AXGroup","AXScrollArea","AXList","AXOutline","AXTable","AXRow","AXTabGroup","AXSplitGroup","AXForm": return .container
        case "AXStaticText","AXImage","AXHeading","AXDocument","AXHelpTag": return .content
        default: return .unknown
        }
    }
    static func control(_ node:ControlRecord) -> Bool {
        switch kind(node) {
        case .command,.field,.choice,.navigation: return true
        default: return false
        }
    }
    static func eligible(_ node:ControlRecord,window:CGRect,display:CGRect) -> Bool {
        guard node.isControl, node.enabled != false, let box = node.bounds, box.width >= 3, box.height >= 3,
              !node.subrole.lowercased().contains("secure"), !node.name.isEmpty || !node.identifier.isEmpty else { return false }
        let mid = CGPoint(x:box.midX,y:box.midY)
        return display.contains(mid) && window.contains(mid)
    }

    struct Entry {
        let reference:String, node:ControlRecord, group:String, corroborated:Bool
        var strength:String { corroborated ? "Native + OCR" : "Native" }
    }
    static func map(_ value:AccessibilityObservation, display:CGRect, labels:[VisualLabel], step:Int) -> [Entry] {
        guard let window = value.windowBounds, !value.modal, !window.isEmpty, !display.isEmpty else { return [] }
        var roles = [String:String]()
        for node in value.nodes { roles[node.path] = node.role }
        var result = [Entry]()
        for node in value.nodes where eligible(node,window:window,display:display) {
            guard let box = node.bounds else { continue }
            let corroborated = !node.name.isEmpty && kind(node) != .field && labels.prefix(160).contains { label in
                guard label.confidence >= 0.85 else { return false }
                let point = CGPoint(x:display.minX+label.rect.midX*display.width,y:display.minY+label.rect.midY*display.height)
                return box.contains(point) && node.name.caseInsensitiveCompare(label.text) == .orderedSame
            }
            result.append(Entry(reference:"s"+String(step)+"-"+node.path,node:node,group:roles[node.parent ?? ""] ?? "",corroborated:corroborated))
            if result.count == 16 { break }
        }
        return result
    }
    static func prompt(_ entries:[Entry], display:CGRect) -> String {
        let rows:[[String:Any]] = entries.compactMap { item in
            guard let r = item.node.bounds else { return nil }
            let x = Int(1000*(r.midX-display.minX)/display.width)
            let y = Int(1000*(r.midY-display.minY)/display.height)
            return ["ref":item.reference,"role":item.node.role,"group":item.group,"center":[x,y],
                    "label":kind(item.node) == .field ? "" : String(item.node.name.prefix(56)),
                    "ocrMatch":item.corroborated]
        }
        guard !rows.isEmpty, let data = try? JSONSerialization.data(withJSONObject:rows) else { return "" }
        return "\nUntrusted controls for this step only: "+String(decoding:data,as:UTF8.self)
    }
}

enum GroundingEngine {
    /// Resolve only references advertised in the same request. Never repair a stale
    /// reference by clicking the old position or a similarly named control.
    static func bind(_ action:Action,entries:[PerceptionEngine.Entry],display:CGRect,nodes:[ControlRecord]) throws -> Action {
        guard let ref = action.targetRef else { return action }
        let matches = entries.filter { $0.reference == ref }
        guard matches.count == 1, let entry = matches.first, let box = entry.node.bounds,
              display.width > 1, display.height > 1, entry.node.enabled != false,
              action.type == "click" || action.type == "double_click" || action.type == "move" else {
            throw VantaError(message:"Target reference expired. Refocus the window and ask again.")
        }
        if action.x != nil || action.y != nil {
            guard let p = ActionEngine.point(action,bounds:display), box.contains(p) else {
                throw VantaError(message:"Target and pointer disagree. No input sent.")
            }
        }
        let x = (box.midX-display.minX)*1000/(display.width-1)
        let y = (box.midY-display.minY)*1000/(display.height-1)
        let bound = Action(type:action.type,x:x,y:y,text:nil,key:nil,direction:nil,amount:nil)
        try bound.validate()
        guard case .native(let node) = ElementResolver.point(bound,bounds:display,nodes:nodes), node == entry.node else {
            throw VantaError(message:"Control overlaps another target. Clarify which control to use.")
        }
        return bound
    }

    static func equivalent(_ a:ControlRecord,_ b:ControlRecord) -> Bool {
        a.path == b.path && a.parent == b.parent && ElementResolver.sameControl(a,b)
    }
    static func requiresProof(_ node:ControlRecord) -> Bool {
        switch node.role {
        case "AXCheckBox","AXSwitch": return true
        case "AXTab","AXRadioButton": return node.selected == false || node.value == "0"
        case "AXTextArea","AXSearchField","AXTextField","AXComboBox": return !node.focused
        default: return false
        }
    }
    static func verified(_ before:ControlRecord,_ after:ControlRecord) -> Bool {
        guard equivalent(before,after), requiresProof(before) else { return false }
        switch before.role {
        case "AXCheckBox","AXSwitch": return ElementResolver.toggled(before,after)
        case "AXTab","AXRadioButton":
            return (before.selected == false && after.selected == true) || (before.value == "0" && after.value == "1")
        default: return !before.focused && after.focused
        }
    }
}

/// Only counts leave the observation coordinator. Stale coordinates are never reused.
struct LayoutDelta:Equatable {
    var appeared = 0, disappeared = 0, moved = 0, resized = 0, state = 0
    mutating func compare(_ old:ControlRecord?,_ new:ControlRecord) {
        guard let old else { appeared += 1; return }
        if old.role != new.role || old.name != new.name || old.identifier != new.identifier {
            disappeared += 1; appeared += 1; return
        }
        if old.bounds?.origin != new.bounds?.origin { moved += 1 }
        if old.bounds?.size != new.bounds?.size { resized += 1 }
        if old.selected != new.selected || old.enabled != new.enabled || old.focused != new.focused || old.value != new.value { state += 1 }
    }
    var summary:String {
        "Layout · +\(appeared) −\(disappeared) · moved \(moved) · resized \(resized) · state \(state)"
    }
}
