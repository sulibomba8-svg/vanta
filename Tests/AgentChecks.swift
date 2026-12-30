
#if VANTA_TESTS
extension Vanta {
    func runAgentTests() async throws {
        func check(_ ok:Bool,_ name:String) throws {
            guard ok else { throw VantaError(message:name) }
            print("PASS " + name)
        }
        func settle(_ condition: () -> Bool) async throws {
            for _ in 0..<300 {
                if condition() { return }
                try await Task.sleep(nanoseconds:10_000_000)
            }
            throw VantaError(message:"Timed out waiting for test transition")
        }
        let startup = Vanta()
        try startup.startupSmokeTest()
        try check(!startup.settingsBuilt && startup.stopPicker.numberOfItems == 3 && startup.voicePause.numberOfItems == 3,"startup defers Settings without deferring runtime preferences")
        startup.panel.orderOut(nil)
        try layoutSmokeTest()
        let payload = RequestPayload(values:["messages":[["role":"user","content":"Hello 🌎"]],"stream":true])
        let encoded = try await payload.encoded()
        let parsed = try JSONSerialization.jsonObject(with:encoded) as? [String:Any]
        try check((parsed?["messages"] as? [[String:String]])?.first?["content"] == "Hello 🌎" && parsed?["stream"] as? Bool == true,"async JSON payload preserves content")
        let cancelled = Task { try await payload.encoded() }
        cancelled.cancel()
        do {
            _ = try await cancelled.value
            throw VantaError(message:"Cancelled encoding succeeded")
        } catch is CancellationError { print("PASS cancelled request encoding") }

        savedKey = "fixture"
        configuredEndpoint = "https://example.invalid/v1"
        configuredModel = "fixture"
        var received = [String]()
        testTransport = { input, partial in
            received.append(input)
            if input == "broken" { throw VantaError(message:"fixture failure") }
            if input == "obsolete" {
                try? await Task.sleep(nanoseconds:1_800_000_000)
                partial?(#"{"done":true,"status":"obsolete"}"#)
                return #"{"done":true,"status":"obsolete"}"#
            }
            if input == "independent" { return "background answer" }
            if input == "proposal" {
                return #"{"done":false,"status":"propose","action":{"type":"open_app","text":"Notes"}}"#
            }
            return #"{"done":true,"status":"fresh answer"}"#
        }
        var gate = VoiceGate()
        for i in 0..<50 { _ = gate.sample(0.002,at:Double(i)) }
        try check(gate.lastSpeech == nil,"quiet input does not extend recognition")
        let level = gate.sample(0.06,at:55)
        try check(level > 0 && gate.lastSpeech == 55,"speech updates meter from input")
        try check(gate.delay("open Safari and",profile:1) > 1 && gate.delay("open Safari",profile:1) == 0.35,"pause after conjunction")
        try check(IntentPreview.summary("open   Notes") == "open Notes" && IntentPreview.summary("enter password") == "Private instruction","preview spacing and redaction")
        submit("obsolete",spoken:false)
        try check(toastText.stringValue.contains("obsolete"),"immediate preview")
        try await settle { received.contains("obsolete") }
        submit("Meanwhile, what is 3 + 4?",spoken:true)
        try await settle { background == nil }
        try check(busy && received.contains("what is 3 + 4?"),"parallel voice question leaves foreground active")
        submit("stale",spoken:false)
        submit("Actually, replacement",spoken:true)
        try await settle { !busy }
        try check(reply.string == "fresh answer" && !received.contains("stale") && received.contains("replacement"),"redirect discards late results")
        submit("proposal",spoken:false)
        try await settle { pending != nil }
        let oldToken = generation
        submit("another task",spoken:false)
        try check(pending == nil && generation != oldToken && requiresReview,"replacing pending action invalidates approval")
        approve()
        try await settle { !busy }
        submit("proposal",spoken:false)
        try await settle { pending != nil }
        togglePause()
        try check(pending == nil && agent.paused != nil && !busy,"pause invalidates pending approval")
        togglePause()
        try await settle { !busy }
        try check(received.contains(where:{$0.contains("Resuming after pause")}),"resume replans")
        submit("broken",spoken:false)
        try await settle { !busy }
        try check(agent.failed == 1 && toastText.stringValue.hasPrefix("Stopped"),"provider error feedback")
        submit("after failure",spoken:false)
        try await settle { !busy }
        try check(reply.string == "fresh answer","new instruction starts after failure")
        for i in 0..<25 { submit("rapid \(i)",spoken:false) }
        try await settle { !busy }
        try check(received.filter { $0.hasPrefix("rapid") } == ["rapid 24"],"latest wins under rapid input")
        submit("obsolete",spoken:false)
        submit("stop",spoken:true)
        await Task.yield()
        try check(!busy && pending == nil && agent.current == nil,"stop invalidates the active task")
        try check(!ScreenCaptureIssue.isPermission(ScreenCaptureIssue.targetChanged),"focus change classified")
        try check((try? validateModelResponse(429)) == nil,"provider limit classified")
        try check(try await AppLauncher.lookup("Notes") != nil,"async app discovery")
        let box = CGRect(x:-1920,y:200,width:1920,height:1080)
        let mapped = GuideOverlay.point(x:1000,y:1000,screen:box)
        try check(mapped == CGPoint(x:-1,y:201),"secondary screen coordinate mapping")
        try check(!InputOrigin.takeover(tag:InputOrigin.tag,distance:99,moving:true) &&
                  InputOrigin.takeover(tag:0,distance:4,moving:true) &&
                  InputOrigin.takeover(tag:0,distance:0,moving:false),"manual versus posted input")
        try check(ObservationEngine.appQuestion("Which app is active?") && !ObservationEngine.appQuestion("Which app is active and close it?"),"native question is exact")
        try check(SpeechLead.sentence("The answer is 42. Next sentence") == "The answer is 42." &&
                  SpeechLead.sentence("A partial reply") == nil &&
                  SpeechLead.remaining("The answer is 42. Next sentence",after:"The answer is 42.") == "Next sentence","speech lead and suffix")
        guard let canvas = CGContext(data:nil,width:320,height:200,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue) else { throw VantaError(message:"Test image") }
        let bounds = CGRect(x:0,y:0,width:320,height:200)
        canvas.setFillColor(CGColor(gray:0,alpha:1)); canvas.fill(bounds)
        let first = try await ObservationEngine.inspect(canvas.makeImage()!,bounds:bounds,ownWindows:[],quality:0.65,useOCR:false,reusable:nil,track:true)
        canvas.setFillColor(CGColor(gray:1,alpha:1))
        let patch = CGRect(x:20,y:140,width:40,height:40)
        canvas.fill(patch)
        let changed = try await ObservationEngine.inspect(canvas.makeImage()!,bounds:bounds,ownWindows:[],quality:0.65,useOCR:false,reusable:nil,track:true)
        let decodedImage = Data(base64Encoded:String(changed.dataURL.dropFirst("data:image/jpeg;base64,".count)))
        try check(changed.dataURL.hasPrefix("data:image/jpeg;base64,") && decodedImage == changed.jpeg,"background image payload matches masked JPEG")
        let area = changed.regions?.change(from:first.regions)
        try check(area != nil && area!.maxX < 0.4 && area!.maxY < 0.5 && first.fingerprint != changed.fingerprint,"changed region and top-left orientation")
        let masked = try await ObservationEngine.inspect(canvas.makeImage()!,bounds:bounds,ownWindows:[CGRect(x:20,y:20,width:40,height:40)],quality:0.65,useOCR:false,reusable:nil,track:false)
        try check(masked.regions == nil && masked.fingerprint != changed.fingerprint && masked.text.isEmpty,"picker mask and feature rollback")
        try check(changed.regions?.change(from:changed.regions) == nil,"unchanged regions")
        submit("proposal",spoken:false)
        try await settle { pending != nil }
        let priorGeneration = generation
        takeOver("Mouse takeover")
        approve()
        try check(agent.paused != nil && pending == nil && !busy && priorGeneration != generation,"takeover revokes old approval")
        submit("stop",spoken:false)
        try check(inputMonitor == nil && appMonitor == nil && agent.paused == nil && frame == nil,"monitor and frame cleanup")
    }
}
#endif
