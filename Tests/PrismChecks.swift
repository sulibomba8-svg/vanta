import AppKit

@MainActor enum PrismChecks {
    static func run(_ check:(Bool,String)throws->Void) throws {
        let action = Action(type:"double_click",x:500,y:250,text:nil,key:nil,direction:nil,amount:nil)
        let bounds = CGRect(x:-2000,y:-100,width:2001,height:1001)
        let point = ActionEngine.point(action,bounds:bounds)!
        try check(point == CGPoint(x:-1000,y:150),"input uses global Quartz coordinates")
        let screen = CGRect(x:-1000,y:80,width:1000.5,height:500.5)
        let converted = CursorEngine.convert(point,bounds:bounds,screen:screen)
        try check(converted == CGPoint(x:-500,y:455.5),"scaled negative-origin display mapping")
        try check(CursorEngine.convert(point,bounds:.zero,screen:screen) == nil,"removed display yields no cursor")
        try check((try? ActionEngine.post([nil])) == nil,"missing input cannot report dispatch")
        let stamp = ProcessInfo.processInfo.systemUptime
        func event(_ trace:Int) -> ActionEvent {
            ActionEvent(trace:trace,step:1,kind:action.type,display:nil,pid:nil,point:point,started:stamp,date:Date(),time:stamp)
        }
        var engine = EventEngine()
        engine.plan(event(1))
        try check(!engine.advance(.verified,trace:1,now:stamp),"proposal cannot transition to success")
        engine.plan(event(2))
        try check(engine.current?.trace == 1 && !engine.advance(.attempted,trace:2,now:stamp),"concurrent and stale actions rejected")
        for phase:ActionPhase in [.attempted,.executing,.executed,.unverified] {
            try check(engine.advance(phase,trace:1,now:stamp),"timeline "+phase.rawValue)
        }
        try check(!engine.advance(.verified,trace:1,now:stamp),"unknown outcome remains unverified")
        for i in 2...10001 {
            engine.plan(event(i))
            engine.advance(.interrupted,trace:i,now:stamp)
        }
        try check(engine.history.count == 48 && !engine.advance(.executed,trace:10001,now:stamp),"10k interruptions bounded with no obsolete completion")
        engine.limit = 0
        try check(engine.history.isEmpty,"history retention clears records")
        let cursor = CursorEngine()
        let before = NSEvent.mouseLocation, key = NSApp.keyWindow
        var timings = TimingWindow()
        for i in 1...128 {
            autoreleasepool {
                var e = event(i)
                e.time = ProcessInfo.processInfo.systemUptime
                e.phase = i % 2 == 0 ? .executed : .planned
                cursor.render(e,tip:CGPoint(x:120+i%30,y:120),accent:.systemBlue,reduced:false)
                cursor.panel?.displayIfNeeded()
                timings.record(ProcessInfo.processInfo.systemUptime-e.time)
            }
        }
        print("Prism submit",cursor.latency.summary,"through AppKit displayIfNeeded",timings.summary)
        try check(cursor.panel?.ignoresMouseEvents == true && cursor.panel?.canBecomeKey == false && cursor.panel?.canBecomeMain == false && NSApp.keyWindow === key,"passive overlay and focus")
        print("Native pointer remained stationary during fixture:",before == NSEvent.mouseLocation)
        try check(cursor.panel?.contentView?.layer?.sublayers?.count ?? 10 <= 2,"bounded cursor layer count")
        cursor.clear()
        try check(cursor.panel == nil,"immediate overlay dismissal")
        try check(AudioEngine.endpoint(partialAge:3,silence:0.05,delay:0.35) == .repeatPrompt,"no stale partial commit over continuous speech")
        try check(AudioEngine.endpoint(partialAge:0.4,silence:0.2,delay:0.35) == .wait && AudioEngine.endpoint(partialAge:0.4,silence:0.25,delay:0.35) == .commit,"voice gate waits for silence")
        let invalid = Action(type:"key",x:1,y:2,text:nil,key:"ENTER",direction:nil,amount:nil)
        try check((try? invalid.validate()) == nil,"keyboard action cannot substitute a pointer target")
        let issue = ProviderIssue.message(200,data:Data(#"{"error":{"code":"429","message":"no daily limit exceeded"}}"#.utf8))
        try check(issue.contains("Rate limited") && !issue.contains("daily"),"embedded provider status with negated daily limit")
        var stats = PerformanceEngine.Stats()
        stats.latency = [10,20]
        try check(stats.summary.contains("15/20 ms"),"even sample median and nearest rank p95")
        var frames = LatestFrame<Int>()
        frames.offer(1,at:42); frames.offer(2,at:42)
        try check(frames.latest == 1 && frames.received == 1,"duplicate frame stamp rejected")
        try check((try? StreamFrame.parse("{broken")) == nil,"corrupt stream cannot drop a fragment silently")
        let info = CatalogEvidence(["context_length":8192,"supported_parameters":["tools"],"architecture":["input_modalities":["image","audio"]]])
        try check(info.summary.contains("8192") && info.summary.contains("tools yes") && info.summary.contains("yes/?"),"reported capabilities preserve unknown output")
    }
}
