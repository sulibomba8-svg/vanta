import AppKit
import ApplicationServices

struct ControlRecord: Equatable {
    let path: String, parent: String?, role: String
    var subrole = "", label = "", detail = "", identifier = "", value = ""
    var bounds: CGRect?
    var enabled: Bool?, selected: Bool?
    var focused = false
    var actions: [String] = []
    var name: String { label.isEmpty ? detail : label }
    var isControl: Bool {
        ["AXButton","AXTab","AXCheckBox","AXRadioButton","AXPopUpButton","AXTextField",
         "AXTextArea","AXMenuItem","AXMenuButton","AXSwitch","AXLink","AXComboBox"].contains(role)
    }
}

enum AccessibilityEngine {
    static func element(_ value: CFTypeRef?) -> AXUIElement? {
        guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        return (value as! AXUIElement)
    }
    static func geometry(_ position: Any?, _ size: Any?) -> CGRect? {
        guard let p = position as CFTypeRef?, let s = size as CFTypeRef?,
              CFGetTypeID(p) == AXValueGetTypeID(), CFGetTypeID(s) == AXValueGetTypeID() else { return nil }
        var point = CGPoint.zero, extent = CGSize.zero
        guard AXValueGetValue(p as! AXValue,.cgPoint,&point), AXValueGetValue(s as! AXValue,.cgSize,&extent),
              extent.width > 0, extent.height > 0, point.x.isFinite, point.y.isFinite else { return nil }
        return CGRect(origin:point,size:extent)
    }
    static func safe(_ value: String) -> String {
        let short = String(value.prefix(100)).components(separatedBy:.newlines).joined(separator:" ")
        return TrustedPolicy.sensitiveText(short) || short.lowercased().contains("secure") ? "" : short
    }
    static func read(pid:pid_t?, includeLabels:Bool) async -> AccessibilityObservation? {
        guard let pid, AXIsProcessTrusted() else { return nil }
        let task = Task.detached(priority:.userInitiated) { scan(pid,includeLabels) }
        return await withTaskCancellationHandler(operation:{ await task.value },onCancel:{ task.cancel() })
    }
    private static func scan(_ pid:pid_t,_ rich:Bool) -> AccessibilityObservation? {
        let start = ProcessInfo.processInfo.systemUptime
        func ready() -> Bool { !Task.isCancelled && ProcessInfo.processInfo.systemUptime-start < 0.15 }
        func batch(_ node:AXUIElement,_ keys:[String]) -> [String:Any] {
            guard ready() else { return [:] }
            AXUIElementSetMessagingTimeout(node,0.04)
            var values:CFArray?
            guard AXUIElementCopyMultipleAttributeValues(node,keys as CFArray,[],&values) == .success,
                  let list = values as? [Any], list.count == keys.count else { return [:] }
            return Dictionary(uniqueKeysWithValues:zip(keys,list))
        }
        let app = AXUIElementCreateApplication(pid)
        let root = batch(app,["AXFocusedUIElement","AXFocusedWindow"])
        let focused = element(root["AXFocusedUIElement"] as CFTypeRef?)
        let focus = focused.map { batch($0,["AXRole","AXSubrole","AXWindow"]) } ?? [:]
        let role = focus["AXRole"] as? String ?? ""
        guard let window = element(focus["AXWindow"] as CFTypeRef?) ?? element(root["AXFocusedWindow"] as CFTypeRef?) else { return nil }
        var owner:pid_t = 0
        guard AXUIElementGetPid(window,&owner) == .success, owner == pid else { return nil }
        if let focused {
            guard AXUIElementGetPid(focused,&owner) == .success, owner == pid else { return nil }
        }
        let meta = batch(window,["AXSubrole","AXModal","AXTitle","AXPosition","AXSize"])
        let modal = meta["AXModal"] as? Bool == true
        let secure = (!role.isEmpty && safe(role).isEmpty) || safe(focus["AXSubrole"] as? String ?? "normal").isEmpty
        var nodes = [ControlRecord](), partial = !rich || modal || secure
        var queue:[(AXUIElement,String,String?,Int)] = [(window,"w",nil,0)]
        var seen = Set<AXUIElement>()
        var i = 0
        while rich && !modal && !secure && ready() && i < queue.count {
            let (node,path,parent,depth) = queue[i]; i += 1
            guard seen.insert(node).inserted, AXUIElementGetPid(node,&owner) == .success, owner == pid else { partial = true; continue }
            let data = batch(node,["AXRole","AXSubrole","AXTitle","AXDescription","AXIdentifier","AXPosition","AXSize","AXEnabled","AXSelected"])
            guard let kind = data["AXRole"] as? String, !safe(kind).isEmpty else { partial = true; continue }
            let sub = data["AXSubrole"] as? String ?? ""
            if !sub.isEmpty && safe(sub).isEmpty { partial = true; continue }
            var item = ControlRecord(path:path,parent:parent,role:kind)
            item.subrole = sub
            item.label = safe(data["AXTitle"] as? String ?? "")
            item.detail = safe(data["AXDescription"] as? String ?? "")
            item.identifier = safe(data["AXIdentifier"] as? String ?? "")
            item.bounds = geometry(data["AXPosition"],data["AXSize"])
            item.enabled = data["AXEnabled"] as? Bool
            item.selected = data["AXSelected"] as? Bool
            item.focused = focused.map { CFEqual(node,$0) } ?? false
            if ["AXStaticText","AXCheckBox","AXRadioButton","AXSwitch"].contains(kind) {
                let value = batch(node,["AXValue"])["AXValue"]
                item.value = safe(value as? String ?? (value as? NSNumber)?.stringValue ?? "")
            }
            if item.isControl && ready() {
                var names:CFArray?
                if AXUIElementCopyActionNames(node,&names) == .success { item.actions = Array(((names as? [String]) ?? []).prefix(8)) }
            }
            nodes.append(item)
            guard depth < 6, queue.count < 64, ready() else { partial = true; continue }
            var children:CFArray?
            let limit = min(16,64-queue.count)
            if AXUIElementCopyAttributeValues(node,"AXChildren" as CFString,0,limit,&children) == .success,
               let list = children as? [AXUIElement] {
                if list.count >= limit { partial = true }
                for (j,child) in list.prefix(limit).enumerated() { queue.append((child,path+"."+String(j),path,depth+1)) }
            } else if !item.isControl { partial = true }
        }
        guard !Task.isCancelled, AXIsProcessTrusted(), !meta.isEmpty else { return nil }
        let hints = nodes.filter { $0.isControl && !$0.name.isEmpty && !["AXTextField","AXTextArea"].contains($0.role) }
        var result = AccessibilityObservation(focusedRole:role,windowType:meta["AXSubrole"] as? String ?? "",modal:modal,
            controls:hints.prefix(8).map { $0.role+": "+String($0.name.prefix(60)) },
            elapsed:(ProcessInfo.processInfo.systemUptime-start)*1000)
        result.started = start
        result.windowTitle = rich && !secure ? safe(meta["AXTitle"] as? String ?? "") : ""
        result.windowBounds = geometry(meta["AXPosition"],meta["AXSize"])
        result.nodes = nodes
        result.partial = partial || i < queue.count
        return result
    }
}

extension AccessibilityEngine {
    static func axAttribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &value) == .success else { return nil }
        return value
    }

    static func axString(_ element: AXUIElement, _ name: String) -> String {
        axAttribute(element, name) as? String ?? ""
    }

    static func signature(_ action: Action, pid:pid_t, bounds:CGRect) -> String? {
        guard AXIsProcessTrusted(), !Task.isCancelled else { return nil }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.06)
        var target: AXUIElement?
        if let x = action.x, let y = action.y {
            let point = CGPoint(x: bounds.minX + (bounds.width - 1) * x / 1000,
                                y: bounds.minY + (bounds.height - 1) * y / 1000)
            let system = AXUIElementCreateSystemWide()
            AXUIElementSetMessagingTimeout(system, 0.06)
            _ = AXUIElementCopyElementAtPosition(system, Float(point.x), Float(point.y), &target)
        } else { target = element(axAttribute(app, kAXFocusedUIElementAttribute)) }
        guard let target, !Task.isCancelled else { return nil }
        AXUIElementSetMessagingTimeout(target,0.04)
        var observedPID: pid_t = 0
        guard AXUIElementGetPid(target, &observedPID) == .success, observedPID == pid else { return nil }
        var parts = [axString(target, kAXRoleAttribute), axString(target, kAXSubroleAttribute),
                     axString(target, kAXTitleAttribute), axString(target, kAXDescriptionAttribute),
                     axString(target, kAXIdentifierAttribute)]
        guard !parts[0].isEmpty, axAttribute(target,kAXEnabledAttribute) as? Bool != false else { return nil }
        if let rect = AccessibilityEngine.geometry(axAttribute(target,kAXPositionAttribute),axAttribute(target,kAXSizeAttribute)) {
            parts.append(NSStringFromRect(rect))
        }
        if let parent = element(axAttribute(target, kAXParentAttribute)) {
            AXUIElementSetMessagingTimeout(parent,0.04)
            parts += [axString(parent, kAXRoleAttribute), axString(parent, kAXTitleAttribute)]
        }
        if let window = element(axAttribute(target,kAXWindowAttribute)) {
            AXUIElementSetMessagingTimeout(window,0.04)
            parts.append(axString(window,kAXSubroleAttribute))
            parts.append((axAttribute(window,kAXModalAttribute) as? Bool) == true ? "modal" : "regular")
        }
        return parts.joined(separator: "|")
    }

}
