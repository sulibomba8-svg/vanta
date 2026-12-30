import AppKit
@preconcurrency import ScreenCaptureKit
import CoreMedia
import CoreVideo
import CoreImage
import ApplicationServices
import Darwin

// A bounded, on-demand ScreenCaptureKit stream. The user-selected filter is
// passed through unchanged, so the OS remains responsible for authorization.
final class OneFrameCapture: NSObject, SCStreamOutput, SCStreamDelegate, @unchecked Sendable {
    // Every mutable property is accessed only on this serial queue.
    private let queue = DispatchQueue(label: "dev.vanta.capture-frame", qos: .userInitiated)
    private var stream: SCStream?
    private var completion: CheckedContinuation<CGImage, Error>?
    private var finished = false
    private var started = false
    private static let context = CIContext(options: [.cacheIntermediates: false])

    func capture(filter: SCContentFilter, config: SCStreamConfiguration) async throws -> CGImage {
        try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { continuation in
                queue.async {
                    guard !self.finished else { continuation.resume(throwing: CancellationError()); return }
                    self.completion = continuation
                    let stream = SCStream(filter: filter, configuration: config, delegate: self)
                    self.stream = stream
                    do {
                        try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: self.queue)
                        stream.startCapture { error in
                            self.queue.async {
                                if let error { self.stream = nil; self.finish(.failure(error)); return }
                                self.started = true
                                if self.finished { stream.stopCapture { _ in }; self.stream = nil }
                            }
                        }
                        self.queue.asyncAfter(deadline: .now() + 5) {
                            self.finish(.failure(VantaError(message: "Screen stream timed out after 5 seconds.")))
                        }
                    } catch { self.finish(.failure(error)) }
                }
            }
        }, onCancel: { self.queue.async { self.finish(.failure(CancellationError())) } })
    }

    private func finish(_ result: Result<CGImage, Error>) {
        guard !finished else { return }
        finished = true
        let continuation = completion; completion = nil
        if started { stream?.stopCapture { _ in }; stream = nil }
        // If startCapture is still pending its callback will stop the stream.
        continuation?.resume(with: result)
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard !finished, type == .screen, CMSampleBufferIsValid(sampleBuffer),
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let number = attachments.first?[.status] as? Int,
              number == SCFrameStatus.complete.rawValue,
              let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let image = CIImage(cvPixelBuffer: pixels)
        guard let frame = Self.context.createCGImage(image, from: image.extent) else { return }
        finish(.success(frame))
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        queue.async { self.finish(.failure(error)) }
    }
}

final class CaptureDeadline<T>: @unchecked Sendable {
    private let lock = NSLock()
    private var result: Result<T, Error>?
    private var continuation: CheckedContinuation<T, Error>?

    private func install(_ continuation: CheckedContinuation<T, Error>) {
        lock.lock()
        if let result { lock.unlock(); continuation.resume(with: result) }
        else { self.continuation = continuation; lock.unlock() }
    }
    private func finish(_ result: Result<T, Error>) {
        lock.lock()
        guard self.result == nil else { lock.unlock(); return }
        self.result = result
        let continuation = self.continuation; self.continuation = nil
        lock.unlock()
        continuation?.resume(with: result)
    }
    private var pending: Bool { lock.lock(); defer { lock.unlock() }; return result == nil }
    @MainActor func run(label: String, operation: @escaping @MainActor () async throws -> T) async throws -> T {
        try await withTaskCancellationHandler(operation: {
            try await withCheckedThrowingContinuation { continuation in
                install(continuation)
                Task { @MainActor in
                    guard self.pending else { return }
                    do { self.finish(.success(try await operation())) }
                    catch { self.finish(.failure(error)) }
                }
                DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 4) {
                    self.finish(.failure(VantaError(message: label + " timed out.")))
                }
            }
        }, onCancel: { self.finish(.failure(CancellationError())) })
    }
}

enum ScreenCaptureIssue: LocalizedError {
    case permission, noDisplay, targetChanged, pickerDisplayChanged, invalidFrame
    var errorDescription: String? {
        switch self {
        case .permission: return "macOS has not authorized this Vanta copy. Use the eye to select a display with Apple's sharing picker, or enable persistent Screen Recording in Settings."
        case .noDisplay: return "No matching display is available. Reconnect your display or select it again."
        case .targetChanged: return "The active window changed during capture. Refocus it and try again."
        case .pickerDisplayChanged: return "That window is on a different display. Use General → Select display to share that display."
        case .invalidFrame: return "Screen capture returned an empty or invalid image."
        }
    }
    static func isPermission(_ error: Error) -> Bool {
        if let issue = error as? ScreenCaptureIssue, case .permission = issue { return true }
        let e = error as NSError
        return e.domain == SCStreamErrorDomain && (e.code == -3801 || e.code == -3803)
    }
}

/// Single-slot buffer: overwritten, never queued. Clock is monotonic host ticks.
struct LatestFrame<Value> {
    private(set) var latest: Value?
    private(set) var stamp: UInt64 = 0
    private(set) var received = 0
    private(set) var replaced = 0
    mutating func offer(_ value: Value, at time: UInt64) {
        guard time >= stamp else { return }
        received += 1
        if latest != nil { replaced += 1 }
        latest = value; stamp = time
    }
    func fresh(after time: UInt64, confirmedIdleAt idle: UInt64 = 0) -> Value? {
        guard stamp >= time || idle >= time && idle >= stamp else { return nil }
        return latest
    }
    mutating func clear() { latest = nil; stamp = 0 }
}

struct ScreenStreamKey: Equatable {
    let display: CGDirectDisplayID
    let width: Int
    let height: Int
    let fps: Int
}

enum ScreenStreamError: LocalizedError, Equatable {
    case timeout, occupied, stopped
    var errorDescription: String? {
        switch self {
        case .timeout: return "Live capture did not deliver a fresh frame."
        case .occupied: return "Live capture already has a pending request."
        case .stopped: return "Live capture stopped."
        }
    }
}

protocol ScreenSession: AnyObject {
    var counts:(received:Int,replaced:Int,delivered:Int,changed:Int) { get }
    var isHealthy:Bool { get }
    func next(filter:SCContentFilter?,config:SCStreamConfiguration) async throws -> CGImage
    func stop() async
}

private final class FrameCancellation: @unchecked Sendable {
    private let lock = NSLock()
    private var value = false
    func cancel() { lock.lock(); value = true; lock.unlock() }
    var cancelled:Bool { lock.lock(); defer { lock.unlock() }; return value }
}

/// Owns SCStream and a bounded newest buffer on one serial queue. Only a pending
/// observation converts pixels to CGImage. Idle confirmations may reuse its
/// last complete buffer; no old buffer survives stop, blank, or suspension.
private final class LiveScreenSession: NSObject, SCStreamOutput, SCStreamDelegate, ScreenSession, @unchecked Sendable {
    private let queue = DispatchQueue(label:"dev.vanta.screen-engine", qos:.userInitiated)
    private static let context = CIContext(options:[.cacheIntermediates:false])
    private var stream: SCStream?
    private var frames = LatestFrame<CVPixelBuffer>()
    private var idleStamp: UInt64 = 0
    private var started = false, starting = false, closed = false, stopping = false
    private var failure: Error?
    private var pending: (UUID, UInt64, CheckedContinuation<CGImage,Error>)?
    private var stops: [CheckedContinuation<Void,Never>] = []
    private let metricsLock = NSLock()
    private var metric = (received:0,replaced:0,delivered:0,changed:0)
    private var healthy = true
    var isHealthy:Bool { metricsLock.lock(); defer { metricsLock.unlock() }; return healthy }
    private var lastProbe: [UInt8]?
    private var probeAt: TimeInterval = 0
    private var probeInterval:TimeInterval = 0.5

    var counts: (received:Int,replaced:Int,delivered:Int,changed:Int) {
        metricsLock.lock(); defer { metricsLock.unlock() }; return metric
    }

    func next(filter: SCContentFilter?, config: SCStreamConfiguration) async throws -> CGImage {
        let id = UUID()
        let cancellation = FrameCancellation()
        let threshold = mach_absolute_time()
        return try await withTaskCancellationHandler(operation: {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation { continuation in
                queue.async {
                    guard !cancellation.cancelled else { continuation.resume(throwing:CancellationError()); return }
                    guard !self.closed else { continuation.resume(throwing:self.failure ?? ScreenStreamError.stopped); return }
                    guard self.pending == nil else { continuation.resume(throwing:ScreenStreamError.occupied); return }
                    self.pending = (id,threshold,continuation)
                    if self.stream == nil {
                        guard let filter else { self.finishPending(.failure(ScreenStreamError.stopped)); return }
                        self.start(filter,config)
                    }
                    self.deliver()
                    let delay: TimeInterval = self.started ? 0.38 : 2.0
                    self.queue.asyncAfter(deadline:.now()+delay) {
                        guard self.pending?.0 == id else { return }
                        self.finishPending(.failure(ScreenStreamError.timeout))
                    }
                }
            }
        }, onCancel: {
            cancellation.cancel()
            self.queue.async {
                if self.pending?.0 == id { self.finishPending(.failure(CancellationError())) }
            }
        })
    }

    private func start(_ filter:SCContentFilter,_ config:SCStreamConfiguration) {
        let stream = SCStream(filter:filter,configuration:config,delegate:self)
        self.stream = stream
        do {
            try stream.addStreamOutput(self,type:.screen,sampleHandlerQueue:queue)
            starting = true
            stream.startCapture { error in
                self.queue.async {
                    self.starting = false
                    if let error {
                        self.stream = nil; self.close(error)
                        self.completeStops()
                    } else {
                        self.started = true
                        if self.closed { self.stopStream() }
                    }
                }
            }
        } catch {
            self.stream = nil; close(error); completeStops()
        }
    }

    private func finishPending(_ result:Result<CGImage,Error>) {
        let waiter = pending; pending = nil
        waiter?.2.resume(with:result)
    }
    private func deliver() {
        guard let waiter = pending, let pixels = frames.fresh(after:waiter.1,confirmedIdleAt:idleStamp) else { return }
        let image = CIImage(cvPixelBuffer:pixels)
        guard let result = Self.context.createCGImage(image,from:image.extent), result.width > 8, result.height > 8 else {
            finishPending(.failure(ScreenStreamError.stopped)); return
        }
        metricsLock.lock(); metric.delivered += 1; metricsLock.unlock()
        finishPending(.success(result))
    }

    private func close(_ error:Error) {
        closed = true; failure = error
        metricsLock.lock(); healthy = false; metricsLock.unlock()
        frames.clear(); idleStamp = 0; lastProbe = nil
        finishPending(.failure(error))
    }

    /// Clear pixels and reject waiters immediately; await the actual stop
    /// callback before the owner can create a replacement stream.
    func stop() async {
        await withCheckedContinuation { continuation in
            queue.async {
                self.stops.append(continuation)
                self.close(CancellationError())
                if !self.starting { self.stopStream() }
            }
        }
    }
    private func stopStream() {
        guard !stopping else { return }
        guard let stream, started else { self.stream = nil; completeStops(); return }
        stopping = true
        stream.stopCapture { _ in
            self.queue.async {
                self.stopping = false; self.started = false; self.stream = nil
                self.completeStops()
            }
        }
    }
    private func completeStops() {
        let waiting = stops; stops.removeAll()
        for waiter in waiting { waiter.resume() }
    }

    func stream(_ stream:SCStream,didStopWithError error:Error) {
        queue.async {
            self.close(error)
            if !self.starting && !self.stopping {
                self.started = false; self.stream = nil; self.completeStops()
            }
        }
    }

    func stream(_ stream:SCStream,didOutputSampleBuffer sample:CMSampleBuffer,of type:SCStreamOutputType) {
        guard !closed, type == .screen, CMSampleBufferIsValid(sample),
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sample,createIfNecessary:false) as? [[SCStreamFrameInfo:Any]],
              let status = attachments.first?[.status] as? NSNumber,
              let time = (attachments.first?[.displayTime] as? NSNumber)?.uint64Value, time > 0 else { return }
        switch SCFrameStatus(rawValue:status.intValue) {
        case .complete, .started:
            guard let pixels = CMSampleBufferGetImageBuffer(sample), CVPixelBufferGetWidth(pixels) > 8, CVPixelBufferGetHeight(pixels) > 8 else { return }
            frames.offer(pixels,at:time); idleStamp = 0
            metricsLock.lock(); metric.received = frames.received; metric.replaced = frames.replaced; metricsLock.unlock()
            probe(pixels)
            deliver()
        case .idle:
            idleStamp = max(idleStamp,time); deliver()
        default:
            // Blank/suspended/stopped are not evidence of an unchanged desktop.
            frames.clear(); idleStamp = 0
        }
    }

    /// Sparse BGRA luminance probe, at most 2 Hz. It is advisory telemetry,
    /// not an action-verification signal and never triggers model requests.
    private func probe(_ pixels:CVPixelBuffer) {
        let now = ProcessInfo.processInfo.systemUptime
        guard now-probeAt >= probeInterval else { return }
        probeAt = now
        guard CVPixelBufferGetPixelFormatType(pixels) == kCVPixelFormatType_32BGRA,
              CVPixelBufferLockBaseAddress(pixels,.readOnly) == kCVReturnSuccess else { return }
        defer { CVPixelBufferUnlockBaseAddress(pixels,.readOnly) }
        guard let raw = CVPixelBufferGetBaseAddress(pixels) else { return }
        let w = CVPixelBufferGetWidth(pixels), h = CVPixelBufferGetHeight(pixels), stride = CVPixelBufferGetBytesPerRow(pixels)
        let p = raw.assumingMemoryBound(to:UInt8.self)
        var values = [UInt8](); values.reserveCapacity(160)
        for y in 0..<10 { for x in 0..<16 {
            let i = min(h-1,(2*y+1)*h/20)*stride + min(w-1,(2*x+1)*w/32)*4
            values.append(UInt8((Int(p[i])+Int(p[i+1])*2+Int(p[i+2]))/4))
        }}
        if let lastProbe, zip(lastProbe,values).contains(where:{ abs(Int($0.0)-Int($0.1)) >= 18 }) {
            metricsLock.lock(); metric.changed += 1; metricsLock.unlock()
            probeInterval = 0.25
        } else { probeInterval = 0.5 }
        lastProbe = values
    }
}

/// Main-actor coordinator: one stream for one display/configuration. Capture
/// errors can fall back to screenshots without changing system authorization.
@MainActor final class ScreenEngine {
    private var session:ScreenSession?
    private let makeSession:() -> ScreenSession
    private let requiresFilter:Bool
    init(makeSession:@escaping () -> ScreenSession = { LiveScreenSession() }, requiresFilter:Bool = true) {
        self.makeSession = makeSession; self.requiresFilter = requiresFilter
    }
    var isRetiring:Bool { retiring != nil }
    private var retiring:Task<Void,Never>?
    private(set) var key:ScreenStreamKey?
    private(set) var starts = 0, fallbacks = 0
    private var durations:[Double] = []
    private var retirementID = UUID()
    private var ready = false
    private var suspendedUntil:TimeInterval = 0
    var status:String {
        if ProcessInfo.processInfo.systemUptime < suspendedUntil { return "Live · cooling down" }
        guard let session else { return "On demand" }
        guard session.isHealthy else { return "Live · interrupted" }
        return ready ? "Live · local" : "Live · waiting"
    }

    func stop() {
        ready = false; key = nil
        guard let old = session else { return }
        session = nil
        let prior = retiring
        let id = UUID(); retirementID = id
        retiring = Task { [weak self] in
            await prior?.value
            await old.stop()
            if self?.retirementID == id { self?.retiring = nil }
        }
    }

    func suspendForMemoryPressure() {
        suspendedUntil = ProcessInfo.processInfo.systemUptime + 30
        stop()
    }

    func next(key:ScreenStreamKey, filter:SCContentFilter?, config:SCStreamConfiguration) async throws -> CGImage {
        guard ProcessInfo.processInfo.systemUptime >= suspendedUntil else { throw ScreenStreamError.stopped }
        if self.key != key { stop() }
        // Do not wait indefinitely for an OS stop callback or create duplicates.
        if retiring != nil { throw ScreenStreamError.occupied }
        try Task.checkCancellation()
        let live:ScreenSession
        if let session { live = session }
        else {
            guard filter != nil || !requiresFilter else { throw ScreenStreamError.stopped }
            live = makeSession(); session = live; self.key = key; starts += 1
        }
        let start = ProcessInfo.processInfo.systemUptime
        do {
            let image = try await live.next(filter:filter,config:config)
            try Task.checkCancellation()
            guard session === live else { throw CancellationError() }
            ready = true
            durations.append((ProcessInfo.processInfo.systemUptime-start)*1000)
            if durations.count > 64 { durations.removeFirst() }
            return image
        } catch {
            if session === live {
                ready = false
                // A stationary display can legitimately time out; keep its
                // existing session and use the on-demand screenshot fallback.
                if !(error is CancellationError) && (error as? ScreenStreamError) != .timeout { stop() }
            }
            throw error
        }
    }
    func noteFallback() { fallbacks += 1 }
    func waitForRetirement() async { await retiring?.value }
    var diagnostics:String {
        let counts = session?.counts ?? (received:0,replaced:0,delivered:0,changed:0)
        let sorted = durations.sorted()
        let p95 = sorted.isEmpty ? 0 : sorted[max(0,Int(ceil(Double(sorted.count)*0.95))-1)]
        let median = sorted.isEmpty ? 0 : (sorted[(sorted.count-1)/2]+sorted[sorted.count/2])/2
        return String(format:"Screen: %@ · starts %d · fallback %d\nCurrent stream: received %d · overwritten %d · delivered %d · changes %d\nLive request median %.1f ms · p95 %.1f ms (n=%d)",status,starts,fallbacks,counts.received,counts.replaced,counts.delivered,counts.changed,median,p95,sorted.count)
    }
}

/// Structured hints, bounded by time and count; never stores AX elements or
/// reads field values. All calls run outside the main actor.
struct AccessibilityObservation {
    let focusedRole:String
    let windowType:String
    let modal:Bool
    let controls:[String]
    let elapsed:Double

    var prompt:String {
        var text = "\nUntrusted native focused role: " + focusedRole + "; window: " + windowType
        if modal { text += "\nModal dialog present. Ask for review. Do not dismiss or confirm it." }
        if !controls.isEmpty { text += "\nUntrusted visible native controls (partial): " + controls.joined(separator:"; ") }
        return text
    }

    static func read(pid:pid_t?, includeLabels:Bool) async -> Self? {
        guard let pid, AXIsProcessTrusted() else { return nil }
        let worker = Task.detached(priority:.userInitiated) { () -> Self? in
            let start = ProcessInfo.processInfo.systemUptime
            func withinBudget() -> Bool { !Task.isCancelled && ProcessInfo.processInfo.systemUptime-start < 0.15 }
            func attr(_ e:AXUIElement,_ name:String) -> CFTypeRef? {
                guard withinBudget() else { return nil }
                var result:CFTypeRef?
                guard AXUIElementCopyAttributeValue(e,name as CFString,&result) == .success else { return nil }
                return result
            }
            func element(_ value:CFTypeRef?) -> AXUIElement? {
                guard let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
                return (value as! AXUIElement)
            }
            func label(_ e:AXUIElement,_ key:String) -> String {
                String((attr(e,key) as? String ?? "").prefix(70)).replacingOccurrences(of:"\n",with:" ")
            }
            let app = AXUIElementCreateApplication(pid)
            AXUIElementSetMessagingTimeout(app,0.05)
            guard let focused = element(attr(app,kAXFocusedUIElementAttribute)) else { return nil }
            var observedPID:pid_t = 0
            guard AXUIElementGetPid(focused,&observedPID) == .success, observedPID == pid else { return nil }
            AXUIElementSetMessagingTimeout(focused,0.05)
            let role = label(focused,kAXRoleAttribute)
            let window = element(attr(focused,kAXWindowAttribute)) ?? element(attr(app,kAXFocusedWindowAttribute))
            var type = "", modal = false, controls:[String] = []
            if let window {
                AXUIElementSetMessagingTimeout(window,0.05)
                type = label(window,kAXSubroleAttribute)
                modal = attr(window,kAXModalAttribute) as? Bool == true
                if includeLabels && !modal && !TrustedPolicy.sensitiveText(role) {
                    var children:CFArray?
                    if withinBudget(), AXUIElementCopyAttributeValues(window,kAXChildrenAttribute as CFString,0,10,&children) == .success,
                       let list = children as? [AXUIElement] {
                        for child in list.prefix(10) where withinBudget() {
                            AXUIElementSetMessagingTimeout(child,0.05)
                            let childRole = label(child,kAXRoleAttribute)
                            guard ["AXButton","AXTab","AXCheckBox","AXRadioButton","AXPopUpButton"].contains(childRole) else { continue }
                            let name = label(child,kAXTitleAttribute)
                            if !name.isEmpty && !TrustedPolicy.sensitiveText(name) { controls.append(childRole + ": " + name) }
                        }
                    }
                }
            }
            guard !Task.isCancelled, !role.isEmpty else { return nil }
            return Self(focusedRole:role,windowType:type,modal:modal,controls:controls,elapsed:(ProcessInfo.processInfo.systemUptime-start)*1000)
        }
        return await withTaskCancellationHandler(operation:{ await worker.value },onCancel:{ worker.cancel() })
    }
}

/// Local bounded metrics, not event logs: no screen text or pixels retained.
struct ScreenPerformance {
    private var capture:[Double] = [], processing:[Double] = [], accessibility:[Double] = []
    private static func append(_ value:Double,to list:inout [Double]) {
        list.append(value); if list.count > 64 { list.removeFirst() }
    }
    mutating func record(capture:Double,processing:Double,accessibility:Double?) {
        Self.append(capture,to:&self.capture); Self.append(processing,to:&self.processing)
        if let accessibility { Self.append(accessibility,to:&self.accessibility) }
    }
    private func describe(_ label:String,_ values:[Double]) -> String {
        guard !values.isEmpty else { return label + " · not sampled" }
        let sorted = values.sorted(), n = values.count
        return String(format:"%@ · median %.1f / p95 %.1f ms (n=%d)",label,(sorted[(n-1)/2]+sorted[n/2])/2,sorted[Int(ceil(Double(n)*0.95))-1],n)
    }
    var summary:String { [describe("Capture",capture),describe("Visual processing",processing),describe("Native metadata",accessibility)].joined(separator:"\n") }
}

/// Explicit diagnostic command. Never requests permission or writes/uploads
/// captured content. Baseline uses the same display and resolution as live.
@MainActor enum ScreenEngineProbe {
    static func run() async throws {
        guard CGPreflightScreenCaptureAccess() else { throw VantaError(message:"SKIP: macOS Screen Recording not granted to this executable; no capture attempted.") }
        let catalog = try await SCShareableContent.excludingDesktopWindows(false,onScreenWindowsOnly:true)
        guard let display = catalog.displays.first(where:{$0.displayID == CGMainDisplayID()}) else { throw VantaError(message:"No primary display") }
        let filter = SCContentFilter(display:display,excludingApplications:catalog.applications.filter{$0.processID == ProcessInfo.processInfo.processIdentifier},exceptingWindows:[])
        let config = SCStreamConfiguration()
        config.width = min(1024,display.width)
        config.height = max(16,Int(Double(display.height)*Double(config.width)/Double(display.width)))
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.queueDepth = 3; config.minimumFrameInterval = CMTime(value:1,timescale:8)
        config.capturesAudio = false; config.showsCursor = false
        let key = ScreenStreamKey(display:display.displayID,width:config.width,height:config.height,fps:8)
        let engine = ScreenEngine()
        for _ in 0..<7 {
            let start = ProcessInfo.processInfo.systemUptime
            let image = try await SCScreenshotManager.captureImage(contentFilter:filter,configuration:config)
            guard image.width > 8, image.height > 8 else { throw ScreenStreamError.stopped }
            print(String(format:"On-demand screenshot %.1f ms",(ProcessInfo.processInfo.systemUptime-start)*1000))
        }
        for _ in 0..<7 {
            let start = ProcessInfo.processInfo.systemUptime
            do {
                _ = try await engine.next(key:key,filter:filter,config:config)
                print(String(format:"Live observation %.1f ms",(ProcessInfo.processInfo.systemUptime-start)*1000))
            } catch {
                engine.noteFallback()
                print("Live observation unavailable: " + error.localizedDescription)
            }
        }
        print(engine.diagnostics)
        engine.stop()
        await engine.waitForRetirement()
    }
}
