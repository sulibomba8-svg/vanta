import AppKit

@MainActor enum GroundingChecks {
    static func run(_ check:(Bool,String)throws->Void) throws {
        let display = CGRect(x:-1440,y:-200,width:1440,height:900)
        let rect = CGRect(x:-1210,y:10,width:180,height:30)
        var toggle = ControlRecord(path:"w.1",parent:"w",role:"AXCheckBox",label:"Wrap",identifier:"wrap",value:"0",bounds:rect,enabled:true)
        let group = ControlRecord(path:"w",parent:nil,role:"AXToolbar",bounds:display)
        let image = ControlRecord(path:"w.0",parent:"w",role:"AXImage",label:"Logo",bounds:rect)
        var value = AccessibilityObservation(focusedRole:"",windowType:"AXStandardWindow",modal:false,controls:[],elapsed:1)
        value.windowBounds = display
        value.nodes = [group,image,toggle]
        let label = VisualLabel(text:"Wrap",confidence:0.95,rect:CGRect(x:0.2,y:0.24,width:0.05,height:0.02))
        let entries = PerceptionEngine.map(value,display:display,labels:[label],step:3)
        try check(entries.count == 1 && entries[0].corroborated && entries[0].group == "AXToolbar","native/OCR association without decorative targets")
        let payload = #"{"status":"Toggle Wrap","done":false,"action":{"type":"click","targetRef":"s3-w.1"}}"#
        let proposed = try Decision.parse(payload).action!
        let action = try GroundingEngine.bind(proposed,entries:entries,display:display,nodes:value.nodes)
        let point = ActionEngine.point(action,bounds:display)!
        try check(abs(point.x-rect.midX)<0.001 && abs(point.y-rect.midY)<0.001,"bound point at actual control center")
        var expired = proposed; expired.targetRef = "s2-w.1"
        try check((try? GroundingEngine.bind(expired,entries:entries,display:display,nodes:value.nodes)) == nil,"expired control reference stops input")
        try check((try? GroundingEngine.bind(proposed,entries:entries,display:display,nodes:value.nodes+[toggle])) == nil,"overlap rejects even an explicit reference")
        var moved = toggle
        moved.bounds = rect.offsetBy(dx:2,dy:0)
        try check(!GroundingEngine.equivalent(toggle,moved),"small layout shift requires revalidation")
        moved = ControlRecord(path:"w.2",parent:"w",role:"AXCheckBox",label:"Wrap",identifier:"wrap",value:"0",bounds:rect,enabled:true)
        try check(!GroundingEngine.equivalent(toggle,moved),"replaced hierarchy path rejected")
        var after = toggle; after.value = "1"
        try check(GroundingEngine.verified(toggle,after) && !GroundingEngine.verified(toggle,toggle),"state change needed for native verification")
        let tab = ControlRecord(path:"w.2",parent:"w",role:"AXTab",label:"View",bounds:rect,enabled:true,selected:false)
        var selected = tab; selected.selected = true
        try check(GroundingEngine.verified(tab,selected) && !GroundingEngine.verified(tab,tab),"tab selection evidence")
        let field = ControlRecord(path:"w.3",parent:"w",role:"AXTextField",label:"Sensitive fixture",bounds:rect,enabled:true)
        var focused = field; focused.focused = true
        try check(GroundingEngine.verified(field,focused),"focus acquisition verified")
        value.nodes = [field]
        let prompt = PerceptionEngine.prompt(PerceptionEngine.map(value,display:display,labels:[],step:1),display:display)
        try check(!prompt.contains(field.label) && prompt.contains("AXTextField"),"no field text in provider map")
        toggle.enabled = false; value.nodes = [toggle]
        try check(PerceptionEngine.map(value,display:display,labels:[],step:2).isEmpty,"disabled control not offered")
        var delta = LayoutDelta()
        var resized = field; resized.bounds = rect.insetBy(dx:4,dy:1); resized.focused = true
        delta.compare(field,resized)
        try check(delta.moved == 1 && delta.resized == 1 && delta.state == 1,"motion, resize and focus deltas")
        var costs = TimingWindow()
        toggle.enabled = true; value.nodes = [group,image,toggle]
        for _ in 0..<101 {
            let start = ProcessInfo.processInfo.systemUptime
            for _ in 0..<100 {
                let map = PerceptionEngine.map(value,display:display,labels:[label],step:3)
                let result = try GroundingEngine.bind(proposed,entries:map,display:display,nodes:value.nodes)
                guard result.x == action.x else { throw VantaError(message:"Unstable target") }
            }
            costs.record((ProcessInfo.processInfo.systemUptime-start)/100)
        }
        print("Map and bind batch averages",costs.summary,"failures 0/10100")
        // Exercise real AppKit controls in our own disposable document window.
        let panel = NSPanel(contentRect:CGRect(x:30,y:50,width:320,height:120),styleMask:[.titled,.nonactivatingPanel],backing:.buffered,defer:false)
        panel.title = "Vanta · disposable control check"
        let box = NSButton(checkboxWithTitle:"Wrap",target:nil,action:nil)
        box.frame = CGRect(x:20,y:60,width:150,height:26)
        let input = NSTextField(frame:CGRect(x:20,y:16,width:260,height:26))
        panel.contentView?.addSubview(box); panel.contentView?.addSubview(input)
        panel.orderFrontRegardless()
        defer { panel.orderOut(nil) }
        let top = NSScreen.screens.first?.frame.maxY ?? 900
        let screen = panel.screen
        print(screen == nil ? "No attached screen · AppKit panel with synthetic display bounds" : "AppKit panel on attached display")
        func quartz(_ rect:CGRect) -> CGRect { CGRect(x:rect.minX,y:top-rect.maxY,width:rect.width,height:rect.height) }
        let desktop = quartz(screen?.frame ?? panel.frame.insetBy(dx:-80,dy:-80))
        func sample() -> ControlRecord {
            var item = toggle
            item.bounds = quartz(panel.convertToScreen(box.convert(box.bounds,to:nil)))
            item.value = box.state == .on ? "1" : "0"
            return item
        }
        let before = sample()
        value.windowBounds = quartz(panel.frame); value.nodes = [before]
        let map = PerceptionEngine.map(value,display:desktop,labels:[],step:3)
        let target = try GroundingEngine.bind(proposed,entries:map,display:desktop,nodes:value.nodes)
        guard let hit = ActionEngine.point(target,bounds:desktop) else { throw VantaError(message:"No AppKit target") }
        let location = panel.convertPoint(fromScreen:CGPoint(x:hit.x,y:top-hit.y))
        try check(panel.contentView?.hitTest(location) === box,"generated point hits real AppKit checkbox")
        box.performClick(nil)
        try check(GroundingEngine.verified(before,sample()),"AppKit click verified by independent checkbox read")
        input.stringValue = "One two"; input.selectText(nil)
        if let editor = input.currentEditor() as? NSTextView {
            editor.insertText("three",replacementRange:NSRange(location:4,length:3))
            try check(editor.string == "One three","AppKit field editor selected range replacement")
        } else { print("SKIP AppKit editor unavailable") }
        box.frame.origin.x += 30
        try check(!GroundingEngine.equivalent(before,sample()),"real AppKit moved target rejected")
    }
}
