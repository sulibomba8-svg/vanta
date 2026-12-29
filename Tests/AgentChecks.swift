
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
        try layoutSmokeTest()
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
        submit("obsolete",spoken:false)
        try await settle { received.contains("obsolete") }
        backgroundInput.stringValue = "independent"; askBackground()
        try await settle { background == nil }
        try check(busy && backgroundAnswer.stringValue == "background answer","independent background response")
        submit("stale queued",spoken:false)
        submit("Actually, replacement",spoken:true)
        try await settle { !busy }
        try check(reply.string == "fresh answer" && queuedRequests.isEmpty && !received.contains("stale queued"),"redirect discards late results and clears queue")
        submit("proposal",spoken:false)
        try await settle { pending != nil }
        togglePause()
        try check(pending == nil && agent.paused != nil && !busy,"pause invalidates pending approval")
        submit("new queued",spoken:false)
        try check(queuedRequests.count == 1,"paused queue retained")
        togglePause()
        try await settle { !busy && queuedRequests.isEmpty && received.contains("new queued") }
        try check(received.contains(where:{$0.contains("Resuming after pause")}),"resume replans before queue advances")
        submit("broken",spoken:false)
        submit("after failure",spoken:false)
        try await settle { !busy && received.contains("after failure") }
        try check(agent.failed == 1 && reply.string == "fresh answer","error recovery drains queue")
        submit("obsolete",spoken:false)
        submit("stop",spoken:true)
        await Task.yield()
        try check(!busy && pending == nil && agent.current == nil,"stop invalidates the active task")
        try check(!ScreenCaptureIssue.isPermission(ScreenCaptureIssue.targetChanged),"focus change classified")
        try check((try? validateModelResponse(429)) == nil,"provider limit classified")
    }
}
#endif
