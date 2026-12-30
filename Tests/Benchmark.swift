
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
        for i in 0..<3 {
            received.removeAll()
            submit("obsolete",spoken:false)
            try await settle { received.contains("obsolete") }
            let t = ProcessInfo.processInfo.systemUptime
            submit("replacement",spoken:false)
            try await settle { received.contains("replacement") }
            print("replacement",i,ProcessInfo.processInfo.systemUptime-t)
            sampleResources(); print(diagnostics.stringValue)
            try await settle { !busy }
        }
    }
}
#endif
