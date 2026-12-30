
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
        var frameTimes:[Double] = []
        for _ in 0..<20 {
            var buffer = LatestFrame<Int>()
            let t = ProcessInfo.processInfo.systemUptime
            for i in 1...10_000 { buffer.offer(i,at:UInt64(i)) }
            guard buffer.latest == 10_000, buffer.replaced == 9_999 else { throw VantaError(message:"Buffer invariant failed") }
            frameTimes.append((ProcessInfo.processInfo.systemUptime-t)*1000)
        }
        frameTimes.sort()
        print("Synthetic 10k frame-slot updates · median",(frameTimes[9]+frameTimes[10])/2,"p95",frameTimes[18],"ms · depth 1")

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
        var latencies:[Double] = []
        for i in 0..<10 {
            received.removeAll()
            submit("obsolete",spoken:false)
            try await settle { received.contains("obsolete") }
            let t = ProcessInfo.processInfo.systemUptime
            submit("replacement",spoken:false)
            try await settle { received.contains("replacement") }
            let elapsed = ProcessInfo.processInfo.systemUptime-t
            latencies.append(elapsed)
            print("replacement",i,elapsed)
            sampleResources(); print(diagnostics.stringValue)
            try await settle { !busy }
        }
        let sorted = latencies.sorted()
        let median = (sorted[4]+sorted[5])/2
        print("Simulated replacement dispatch · n=10 · median",median,"p90",sorted[8],"p95",sorted[9],"seconds")
    }
}
#endif
