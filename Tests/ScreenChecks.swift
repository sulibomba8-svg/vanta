#if VANTA_TESTS
import AppKit
import CoreText
@MainActor enum ScreenChecks {
    static func run(_ check:(Bool,String)throws->Void) async throws {
        let box = CGRect(x:-800,y:0,width:800,height:600)
        let target = ScreenTarget(pid:123,displayID:2,windowID:4,windowBounds:box,appName:"Fixture")
        let other = ScreenTarget(pid:123,displayID:2,windowID:5,windowBounds:box,appName:"Fixture")
        var button = ControlRecord(path:"w.0",parent:"w",role:"AXButton",label:"Play",identifier:"player",bounds:CGRect(x:-425,y:280,width:50,height:40),enabled:true)
        button.actions = ["AXPress"]
        let field = ControlRecord(path:"w.1",parent:"w",role:"AXTextField",label:"Search",focused:true)
        var snap = AccessibilityObservation(focusedRole:"AXTextField",windowType:"AXStandardWindow",modal:false,controls:[],elapsed:1)
        snap.windowTitle = "Demo"; snap.windowBounds = box; snap.nodes = [button,field]
        var state = ScreenStateEngine()
        state.update(snap,target:target,rich:true)
        let now = snap.started
        try check(state.find(app:"Fixture",window:"Demo",role:"AXButton",label:"play",id:"player",now:now) == [button],"query by app, window, role, label and ID")
        try check(state.find(role:"AXTextField",now:now).first?.focused == true && field.parent == "w","field focus and hierarchy")
        try check(state.find(now:now+1).isEmpty && state.cached(other,rich:true,now:now) == nil,"expired and switched window rejected")
        state.update(snap,target:target,rich:true)
        try check(state.revision == 1,"unchanged snapshot does not advance revision")
        var delta = snap; delta.nodes = [field]
        state.update(delta,target:target,rich:true)
        try check(state.revision == 2 && state.records[button.path] == nil,"partial update drops disappeared controls")
        try check(ElementResolver.resolve([button,button],role:"AXButton",name:"Play",age:0) == .ambiguous(["w.0","w.0"]),"duplicate match never selected")
        try check(ElementResolver.resolve([button],role:nil,name:"",age:0) == .missing && ElementResolver.resolve([button],role:nil,name:"Play",age:1) == .stale,"empty label and stale match")
        let click = Action(type:"click",x:500,y:500,text:nil,key:nil,direction:nil,amount:nil)
        try check(ElementResolver.point(click,bounds:box,nodes:[button]) == .native(button),"negative display origin hit test")
        var disabled = button; disabled.enabled = false
        var moved = button; moved.bounds = button.bounds?.offsetBy(dx:4,dy:0)
        try check(!ElementResolver.sameControl(button,disabled) && !ElementResolver.sameControl(button,moved),"disabled and moved control rejected")
        var toggle = ControlRecord(path:"w.3",parent:"w",role:"AXCheckBox",label:"Loop",value:"0",bounds:button.bounds)
        let before = toggle; toggle.value = "1"
        try check(ElementResolver.toggled(before,toggle) && !ElementResolver.toggled(toggle,toggle),"switch verification requires state transition")
        try check(AccessibilityEngine.safe("AXSecureTextField").isEmpty && AccessibilityEngine.safe("password").isEmpty,"secure fields excluded")
        snap.started = ProcessInfo.processInfo.systemUptime
        try check(LocalQuestion.parse("Where is the button \"Play\"?")?.answer(snap,target:target) == "Play · middle center of the window" && LocalQuestion.parse("Where is the button \"Play\" and click it") == nil,"local read-only intent and position")
        let cache = ObservationCoordinator { _,_ in
            try? await Task.sleep(nanoseconds:2_000_000)
            var copy = snap; copy.started = ProcessInfo.processInfo.systemUptime; return copy
        }
        async let a = cache.observe(target,rich:true)
        async let b = cache.observe(target,rich:true)
        let result = await (a,b)
        try check(result.0 != nil && result.1 != nil && cache.reads == 1,"coalesced native reads")
        _ = await cache.observe(target,rich:true)
        try check(cache.hits == 1,"short-lived native reuse")
        let cancelled = Task { await cache.observe(other,rich:true,fresh:true) }
        await Task.yield(); cancelled.cancel(); cache.invalidate()
        let old = await cancelled.value
        try check(old == nil && cache.state.records.isEmpty,"cancelled observation cannot repopulate state")
        let denied = ObservationCoordinator { _,_ in nil }
        let none = await denied.observe(target,rich:true)
        try check(none == nil && denied.state.records.isEmpty,"missing native evidence")
        let visual = VisualLabel(text:"Play",confidence:0.9,rect:box)
        try check(ElementResolver.resolve([],role:nil,name:"Play",age:0,visual:[visual]) == .visual(visual),"visual evidence without native authority")
        try check(ProviderCapabilities(supported:[.reasoning,.vision]).accepts([.realtime]) == false,"request provider cannot claim realtime")
        var timings = [Double]()
        for _ in 0..<101 {
            let t = ProcessInfo.processInfo.systemUptime
            for _ in 0..<100 {
                guard ElementResolver.resolve(snap.nodes,role:"AXButton",name:"Play",age:0) == .native(button) else { throw VantaError(message:"resolution failed") }
            }
            timings.append((ProcessInfo.processInfo.systemUptime-t)*10)
        }
        timings.sort(); print("Local fixture lookup ms median",timings[50],"p95",timings[95],"failures 0/10100")
        guard let ctx = CGContext(data:nil,width:800,height:400,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue) else { throw VantaError(message:"OCR fixture") }
        ctx.setFillColor(CGColor(gray:1,alpha:1)); ctx.fill(CGRect(x:0,y:0,width:800,height:400))
        ctx.textPosition = CGPoint(x:80,y:320)
        let line = NSAttributedString(string:"VANTA SCREEN",attributes:[.font:NSFont.systemFont(ofSize:42),.foregroundColor:NSColor.black])
        CTLineDraw(CTLineCreateWithAttributedString(line),ctx)
        let image = ctx.makeImage()!
        let first = try VisualUnderstandingEngine.inspect(image,previous:nil)
        if first.failed { print("SKIP Vision OCR runtime unavailable") }
        else { try check(first.text.uppercased().contains("SCREEN"),"Vision OCR on rendered fixture") }
        var synthetic = first
        synthetic.failed = false; synthetic.bands = VisualUnderstandingEngine.bands(image)
        synthetic.labels = [VisualLabel(text:"fixture",confidence:1,rect:CGRect(x:0.1,y:0.1,width:0.5,height:0.1))]
        let reused = try VisualUnderstandingEngine.inspect(image,previous:synthetic)
        try check(reused.reused == 4 && reused.labels == synthetic.labels,"identical pixels skip recognition")
        ctx.setFillColor(CGColor(gray:0,alpha:1)); ctx.fill(CGRect(x:0,y:10,width:100,height:50))
        let edited = ctx.makeImage()!
        let keys = VisualUnderstandingEngine.bands(edited)
        try check(keys.count == 4 && keys.prefix(3) == synthetic.bands.prefix(3) && keys.last != synthetic.bands.last,"bottom-only visual change")
        let partial = try VisualUnderstandingEngine.inspect(edited,previous:synthetic)
        if !partial.failed { try check(partial.reused == 3 && partial.text.contains("fixture"),"unaffected OCR regions survive") }
        if AXIsProcessTrusted(), let app = NSWorkspace.shared.frontmostApplication, app.processIdentifier != ProcessInfo.processInfo.processIdentifier {
            let actual = await AccessibilityEngine.read(pid:app.processIdentifier,includeLabels:true)
            print("Real AX sample available:",actual != nil,"nodes:",actual?.nodes.count ?? 0)
        } else { print("SKIP live AX: permission or external foreground window unavailable") }
    }
}
#endif
