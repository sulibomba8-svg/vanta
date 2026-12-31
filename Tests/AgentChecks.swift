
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
        try await ScreenChecks.run(check)
        try PrismChecks.run(check)
        try GroundingChecks.run(check)
        let nim = ModelConfig.defaultEndpoint
        let omni = ModelConfig.defaultModel
        try check(VisionModels.filter([["id":"other","input_modalities":["image"]],["id":omni]],endpoint:nim) == [omni],"NIM only lists Omni")
        try check(!VisionModels.isKnownModel("other",endpoint:nim) && !ModelHub.permits("other",from:omni,endpoint:nim),"NIM cache and fallback policy")
        try check((try? ModelConfig(endpoint:nim+"/chat/completions",model:"other",key:"fixture")) == nil,"NIM request guard")
        let mismatched = ObservationCoordinator { _,_ in
            try? await Task.sleep(nanoseconds:4_000_000)
            var sample = AccessibilityObservation(focusedRole:"",windowType:"",modal:false,controls:[],elapsed:0)
            sample.windowBounds = CGRect(x:0,y:90,width:250,height:500)
            return sample
        }
        let fixtureTarget = ScreenTarget(pid:33,displayID:1,windowID:55,windowBounds:CGRect(x:0,y:0,width:250,height:500),appName:"Fixture")
        async let firstRead = mismatched.observe(fixtureTarget,rich:true)
        async let secondRead = mismatched.observe(fixtureTarget,rich:true)
        let reads = await (firstRead,secondRead)
        try check(reads.0 == nil && reads.1 == nil && mismatched.reads == 1,"coalesced native reads both reject moved window")
        let rate = TokenTariff(["pricing":["prompt":"0.000001","completion":"0.000002"]])
        try check(rate?.example.contains("0.00200") == true && TokenTariff([:]) == nil,"pricing only from numeric provider metadata")
        let simulated = Vanta()
        let fixtureConfig = URLSessionConfiguration.ephemeral
        fixtureConfig.protocolClasses = [FixtureProtocol.self]
        simulated.session = URLSession(configuration:fixtureConfig)
        defer { simulated.session.invalidateAndCancel() }
        simulated.restrictPaid = false
        simulated.requestLimit = 0
        let meter = AudioMeterGate()
        try check(meter.reserve(at:1) && !meter.reserve(at:2),"one pending meter event")
        meter.release()
        try check(!meter.reserve(at:1.01) && meter.reserve(at:1.06),"meter interval preserves speech tap")
        try check(LiveSessionClock.samplingRate(12,thermal:.serious,lowPower:false) == 4 && LiveSessionClock.samplingRate(12,thermal:.nominal,lowPower:true) == 8,"thermal and energy sampling ceilings")
        var pair = LiveSessionClock(speech:1,frame:1.25)
        try check(pair.alignment.contains("250"),"audio and frame arrival clock")
        pair.reset()
        try check(pair.speech == nil && pair.frame == nil,"session metadata reset")
        let quota = try RouterAccount.summary(Data(#"{"data":{"free_model_daily_requests":{"remaining":31,"limit":50}}}"#.utf8))
        try check(quota.contains("31 of 50"),"OpenRouter quota reads evidence")
        simulated.restrictPaid = true
        let paid = try ModelConfig(endpoint:ModelConfig.defaultEndpoint,model:ModelConfig.defaultModel,key:"fixture")
        let rejected = try? await simulated.request([],config:paid)
        try check(rejected == nil && simulated.performance.count == 0,"free-only guard before dispatch")
        simulated.restrictPaid = false
        for profile in ModelHub.profiles {
            let base = profile.base.isEmpty ? "https://example.invalid/v1" : profile.base
            let cfg = try ModelConfig(endpoint:base+"/chat/completions",model:profile.defaults.first ?? "fixture",key:"fixture")
            let body = ChatAdapter.body(config:cfg,messages:[],mode:0,maxTokens:128)
            let normal = try await simulated.request([],config:cfg)
            var receivedText = ""
            let streamed = try await simulated.request([],config:cfg,onPartial:{ receivedText = $0 })
            try check(cfg.url.absoluteString == base+"/chat/completions" && normal == "answer" && streamed == normal && receivedText == normal,"fixture JSON + SSE · "+profile.name)
            if base == ModelConfig.defaultEndpoint {
                try check((body["chat_template_kwargs"] as? [String:Bool])?["enable_thinking"] == false && body["reasoning_budget"] == nil,"NIM strict response options")
            }
        }
        let daily = Data(#"{"error":{"message":"daily quota exceeded sensitiveFixture"}}"#.utf8)
        let http = HTTPURLResponse(url:URL(string:"https://example.invalid")!,statusCode:429,httpVersion:nil,headerFields:["Retry-After":"12"])
        try check(!ProviderIssue.message(429).contains("daily") && ProviderIssue.message(429,response:http).contains("12s"),"rate limit without daily inference")
        try check(ProviderIssue.message(429,data:daily).contains("daily") && !ProviderIssue.message(429,data:daily).contains("sensitiveFixture"),"explicit daily error and redaction")
        try check(ProviderIssue.message(402) != ProviderIssue.message(403) && ProviderIssue.message(401) != ProviderIssue.message(429),"billing, policy and key errors distinct")
        try check(!ProviderIssue.streamUnsupported(400,Data("invalid image".utf8)) && ProviderIssue.streamUnsupported(422,Data("stream unsupported".utf8)),"no duplicate request on unrelated 400")
        try check(!ModelHub.permits("paid",from:"x:free",endpoint:"https://openrouter.ai/api/v1"),"no free to paid fallback")
        try check((try? ModelConfig(endpoint:"http://127.0.0.1:9999/v1",model:"m",key:"k")) == nil,"local endpoint restricted")
        var stats = PerformanceEngine()
        try stats.begin("m",limit:1)
        stats.finish("m",ms:12,first:3,success:false,cancelled:false)
        try check(!stats.reliable("m") && (try? stats.begin("m",limit:1)) == nil,"failed model routing and session cap")
        try check(VisionModels.filter([["id":"text","input_modalities":["text"]],["id":"camera","architecture":["input_modalities":["image"]]]],endpoint:"https://openrouter.ai/api/v1") == ["camera"],"capability filter")
        let startup = Vanta()
        try startup.startupSmokeTest()
        try check(!startup.settingsBuilt && startup.stopPicker.numberOfItems == 3 && startup.voicePause.numberOfItems == 3,"startup defers Settings without deferring runtime preferences")
        startup.panel.orderOut(nil)
        try layoutSmokeTest()
        try check(!startup.expandedBuilt && !startup.toastBuilt,"compact startup leaves optional views unconstructed")
        for item in settingsTabs.tabViewItems {
            settingsTabs.selectTabViewItem(item)
            settings.contentView?.layoutSubtreeIfNeeded()
            guard let scroll = item.view as? SettingsScrollView,
                  let page = scroll.documentView as? FlippedSettingsView else { throw VantaError(message:"Settings page missing") }
            page.reflow(width:scroll.contentSize.width)
            let ordered = page.subviews.sorted { $0.frame.minY < $1.frame.minY }
            let contained = ordered.allSatisfy { $0.frame.width > 0 && $0.frame.height > 0 && page.bounds.contains($0.frame) }
            let separated = zip(ordered,ordered.dropFirst()).allSatisfy { $0.0.frame.maxY <= $0.1.frame.minY }
            try check(contained && separated,"Settings row geometry: " + item.label)
        }
        settingsTabs.selectTabViewItem(at:0)
        if let scroll = settingsTabs.selectedTabViewItem?.view as? SettingsScrollView,
           let page = scroll.documentView as? FlippedSettingsView {
            page.reflow(width:scroll.contentSize.width)
            let oldHeight = settingStatus.frame.height
            settingStatus.stringValue = String(repeating:"A longer connection status explains the provider response. ",count:12)
            page.reflow(width:scroll.contentSize.width)
            try check(settingStatus.frame.height >= oldHeight && page.bounds.contains(settingStatus.frame),"Settings status text reflows")
        }
        var buffer = LatestFrame<Int>()
        try check(buffer.fresh(after:1) == nil,"empty frame buffer")
        for i in 1...10_000 { buffer.offer(i,at:UInt64(i)) }
        try check(buffer.latest == 10_000 && buffer.received == 10_000 && buffer.replaced == 9_999,"bounded newest-frame buffer under overload")
        buffer.offer(1,at:2)
        try check(buffer.latest == 10_000 && buffer.fresh(after:10_001) == nil,"reject stale frame and out-of-order delivery")
        try check(buffer.fresh(after:10_001,confirmedIdleAt:10_002) == 10_000,"fresh idle confirmation permits last complete frame")
        buffer.clear()
        try check(buffer.latest == nil && buffer.fresh(after:10_001,confirmedIdleAt:10_003) == nil,"blank or interrupted frame invalidates cached pixels")
        let cfg = SCStreamConfiguration()
        let key = ScreenStreamKey(display:1,width:64,height:64,fps:8)
        let fixture = FixtureScreenSession()
        let engine = ScreenEngine(makeSession:{ fixture },requiresFilter:false)
        let a = try await engine.next(key:key,filter:nil,config:cfg)
        let sample = VisualSample(Data([1]),VisualIndex(),a,track:false)
        let cached = ScreenFrame(jpeg:sample.jpeg,capturedAt:Date(),displayID:1,bounds:.zero,targetPID:33,recognizedText:"",target:fixtureTarget,fingerprint:sample.fingerprint,regions:nil,change:nil,dataURL:sample.dataURL,accessibility:nil,liveImage:a,processedSample:sample,options:4)
        try check(cached.reusableSample(image:a,target:fixtureTarget,options:4) != nil && cached.reusableSample(image:a,target:fixtureTarget,options:0) == nil,"idle reuse requires matching processing options")
        let b = try await engine.next(key:key,filter:nil,config:cfg)
        try check(a.width == 16 && b.width == 16 && engine.starts == 1 && fixture.calls == 2,"persistent session reuse")
        fixture.error = ScreenStreamError.timeout
        do {
            _ = try await engine.next(key:key,filter:nil,config:cfg)
            throw VantaError(message:"Expected fixture timeout")
        } catch ScreenStreamError.timeout { }
        engine.noteFallback()
        try check(engine.starts == 1 && engine.fallbacks == 1 && engine.key == key,"timeout retains stream for screenshot fallback")
        fixture.error = nil
        engine.stop()
        try check(engine.key == nil,"stop invalidates configuration immediately")
        do {
            _ = try await engine.next(key:key,filter:nil,config:cfg)
            throw VantaError(message:"Started while retiring")
        } catch ScreenStreamError.occupied { }
        await engine.waitForRetirement()
        try check(fixture.stops == 1 && !engine.isRetiring,"retirement waits for stop")
        let changedKey = ScreenStreamKey(display:2,width:64,height:64,fps:8)
        _ = try await engine.next(key:changedKey,filter:nil,config:cfg)
        try check(engine.starts == 2 && engine.key == changedKey,"restart on new display")
        fixture.error = VantaError(message:"simulated permission failure")
        do {
            _ = try await engine.next(key:changedKey,filter:nil,config:cfg)
            throw VantaError(message:"Expected simulated capture failure")
        } catch { try check(engine.key == nil,"capture failure invalidates stream") }
        await engine.waitForRetirement()
        try check(fixture.stops == 2,"failed session retired")
        engine.suspendForMemoryPressure()
        do {
            _ = try await engine.next(key:key,filter:nil,config:cfg)
            throw VantaError(message:"Started during memory pressure")
        } catch ScreenStreamError.stopped { }
        try check(engine.starts == 2,"memory pressure prevents restarting live capture")
        try check(ObservationEngine.focusedRoleQuestion("What kind of control is focused?") && !ObservationEngine.focusedRoleQuestion("What kind of control is focused and click it?"),"native role question is exact")
        let metadata = AccessibilityObservation(focusedRole:"AXButton",windowType:"AXDialog",modal:true,controls:[],elapsed:1)
        try check(metadata.prompt.contains("Ask for review"),"native modal state retains confirmation instruction")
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
        try check(events.current?.phase == .planned && events.current?.point == nil,"pending app launch is planned without a cursor location")
        let oldToken = generation
        submit("another task",spoken:false)
        try check(pending == nil && generation != oldToken && requiresReview,"replacing pending action invalidates approval")
        try check(events.current?.phase == .interrupted && events.current?.trace == oldToken,"replacement interrupts the planned action trace")
        approve()
        try await settle { !busy }
        let beforeReplay = received
        hudEnabled = true
        replayHistory()
        try await settle { replayLine != nil }
        try check(hud?.window.isVisible == true && replayLine?.contains("planned") == true,"real HUD displays read-only replay")
        let controls = hud?.window.contentView?.subviews.compactMap { $0 as? NSButton } ?? []
        let collapse = controls.first { $0.title == "−" }
        collapse?.performClick(nil)
        try check(hud?.window.frame.height == 42,"HUD collapses without closing")
        collapse?.performClick(nil)
        try check(hud?.window.frame.height == 130 && received == beforeReplay && pending == nil,"HUD restore and replay issue no request")
        closeHUDForShutdown()
        replayLine = nil
        try check(hud?.window.isVisible == false && replayTask?.isCancelled == true,"HUD cleanup cancels replay")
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
        try check(!ProviderIssue.message(429,data:Data(#"{"error":{"message":"free-models-per-day"}}"#.utf8)).contains("daily"),"bucket name alone does not prove exhaustion")
        try check((try? validateModelResponse(202)) == nil,"queued response is not completion")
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

#if VANTA_TESTS
private final class FixtureScreenSession: ScreenSession {
    var calls = 0, stops = 0
    var error:Error?
    var counts:(received:Int,replaced:Int,delivered:Int,changed:Int) { (calls,0,calls,0) }
    var isHealthy:Bool { true }
    func next(filter:SCContentFilter?,config:SCStreamConfiguration) async throws -> CGImage {
        calls += 1
        if let error { throw error }
        return CGContext(data:nil,width:16,height:16,bitsPerComponent:8,bytesPerRow:0,space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!.makeImage()!
    }
    func stop() async { stops += 1 }
}
#endif
