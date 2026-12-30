import AppKit
import Vision
import CryptoKit
import ApplicationServices

/// Coordinates are normalized to the display, top-left origin. No pixel history.
struct RegionMap {
    static let cols = 32, rows = 20
    let values: [UInt8]
    static func read(_ image:CGImage) -> Self? {
        guard let context = CGContext(data:nil,width:cols,height:rows,bitsPerComponent:8,bytesPerRow:cols,
            space:CGColorSpaceCreateDeviceGray(),bitmapInfo:CGImageAlphaInfo.none.rawValue) else { return nil }
        context.interpolationQuality = .low
        context.draw(image,in:CGRect(x:0,y:0,width:cols,height:rows))
        guard let data = context.data else { return nil }
        return Self(values:Array(UnsafeBufferPointer(start:data.assumingMemoryBound(to:UInt8.self),count:cols*rows)))
    }
    func change(from previous:Self?) -> CGRect? {
        guard let previous, values.count == Self.cols*Self.rows, previous.values.count == values.count else { return nil }
        var result = CGRect.null
        for i in values.indices where abs(Int(values[i])-Int(previous.values[i])) >= 12 {
            result = result.union(CGRect(x:i%Self.cols,y:i/Self.cols,width:1,height:1))
        }
        return result.isNull ? nil : result.applying(CGAffineTransform(scaleX:1/CGFloat(Self.cols),y:1/CGFloat(Self.rows)))
    }
}

struct VisualSample {
    let jpeg: Data
    let dataURL: String
    let text: String
    let fingerprint: Data
    let regions: RegionMap?
    init(_ jpeg:Data,_ text:String,_ image:CGImage, track:Bool) {
        self.jpeg = jpeg; self.text = text
        dataURL = "data:image/jpeg;base64," + jpeg.base64EncodedString()
        fingerprint = Data(SHA256.hash(data:jpeg))
        regions = track ? RegionMap.read(image) : nil
    }
}

/// A source may deliver a single capture or the next image of a future stream.
@MainActor protocol FrameSource: AnyObject {
    func captureImage(displayID:CGDirectDisplayID, width:Int) async throws -> CGImage
}
enum ObservationEngine {
    @MainActor static func next(_ source:FrameSource,target:ScreenTarget,mode:Int) async throws -> CGImage {
        try Task.checkCancellation()
        return try await source.captureImage(displayID:target.displayID,width:[1024,1280,1920][mode])
    }
    static func appQuestion(_ text:String) -> Bool {
        ["which app is active","what app is active","which app am i using","what app am i using","what application is in focus"].contains(text.lowercased().trimmingCharacters(in:.punctuationCharacters))
    }
    static func focusedRoleQuestion(_ text:String) -> Bool {
        ["what kind of control is focused","which type of control is focused","what type of control is focused"].contains(text.lowercased().trimmingCharacters(in:.punctuationCharacters))
    }
    static func inspect(_ image:CGImage, bounds:CGRect, ownWindows:[CGRect], quality:Double,
                        useOCR:Bool, reusable:(Data,String)?, track:Bool) async throws -> VisualSample {
        let worker = Task.detached(priority:.userInitiated) { () throws -> VisualSample in
                var safeImage = image
                if !ownWindows.isEmpty {
                    guard let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { throw VantaError(message:"Screen masking failed.") }
                    context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
                    context.setFillColor(CGColor(gray: 0.08, alpha: 1))
                    for window in ownWindows {
                        let rect = window.intersection(bounds)
                        if !rect.isNull {
                            let sx = CGFloat(image.width) / bounds.width, sy = CGFloat(image.height) / bounds.height
                            context.fill(CGRect(x: (rect.minX - bounds.minX)*sx, y: (bounds.maxY - rect.maxY)*sy, width: rect.width*sx, height: rect.height*sy).insetBy(dx: -2, dy: -2))
                        }
                    }
                    guard let masked = context.makeImage() else { throw VantaError(message:"Screen masking failed.") }
                    safeImage = masked
                }
                let jpeg = NSBitmapImageRep(cgImage: safeImage).representation(using: .jpeg, properties: [.compressionFactor: quality])
                try Task.checkCancellation()
                guard let jpeg else { throw VantaError(message:"Screen encoding failed.") }
                var text = ""
                if useOCR, let reusable, reusable.0 == jpeg { return VisualSample(jpeg,reusable.1,safeImage,track:track) }
                if useOCR {
                    let request = VNRecognizeTextRequest()
                    request.recognitionLevel = .fast
                    request.usesLanguageCorrection = false
                    try? VNImageRequestHandler(cgImage: safeImage).perform([request])
                    text = String((request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n").prefix(2400))
                }
                return VisualSample(jpeg,text,safeImage,track:track)
        }
        return try await withTaskCancellationHandler(operation:{ try await worker.value },onCancel:{ worker.cancel() })
    }
}

enum InputOrigin {
    static let tag: Int64 = 0x56414E54413232
    static func post(_ event:CGEvent?) {
        event?.setIntegerValueField(.eventSourceUserData,value:tag)
        event?.post(tap:.cghidEventTap)
    }
    static func takeover(tag:Int64, distance:CGFloat, moving:Bool) -> Bool {
        tag != self.tag && (!moving || distance >= 3)
    }
}

@MainActor final class GuideOverlay {
    private var window:NSPanel?
    private var dismissal:Task<Void,Never>?
    static func point(x:Double,y:Double,screen:CGRect) -> CGPoint {
        CGPoint(x:screen.minX+(screen.width-1)*x/1000, y:screen.maxY-(screen.height-1)*y/1000)
    }
    func clear() {
        dismissal?.cancel()
        dismissal = nil
        window?.orderOut(nil)
        window = nil
    }
    func show(_ action:Action, display:CGDirectDisplayID, step:Int, tint:NSColor, motion:Bool) {
        clear()
        guard let x = action.x, let y = action.y, (0...1000).contains(x), (0...1000).contains(y),
              let screen = NSScreen.screens.first(where:{ ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == display }) else { return }
        let center = Self.point(x:x,y:y,screen:screen.frame)
        let rect = CGRect(x:center.x-86,y:center.y-64,width:172,height:128)
        let panel = NSPanel(contentRect:rect,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:true)
        panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = false
        panel.ignoresMouseEvents = true; panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        panel.level = .floating
        let view = NSView(frame:CGRect(origin:.zero,size:rect.size))
        panel.contentView = view; view.wantsLayer = true
        let ring = CAShapeLayer()
        let path = CGMutablePath()
        path.addEllipse(in:CGRect(x:69,y:47,width:34,height:34))
        let dx:CGFloat = center.x > screen.frame.midX ? -1 : 1
        let dy:CGFloat = center.y > screen.frame.midY ? -1 : 1
        let tip = CGPoint(x:86+dx*15,y:64+dy*15)
        path.move(to:CGPoint(x:86+dx*32,y:64+dy*32)); path.addLine(to:tip)
        path.addLine(to:CGPoint(x:tip.x+dx*8,y:tip.y)); path.move(to:tip)
        path.addLine(to:CGPoint(x:tip.x,y:tip.y+dy*8))
        ring.path = path; ring.lineWidth = 2.5; ring.lineJoin = .round
        ring.fillColor = NSColor.clear.cgColor; ring.strokeColor = tint.cgColor
        ring.shadowColor = NSColor.black.cgColor; ring.shadowRadius = 2; ring.shadowOpacity = 0.8
        ring.shadowOffset = .zero; view.layer?.addSublayer(ring)
        let label = NSTextField(labelWithString:"\(step) · \(action.type == "move" ? "Move" : "Click")?")
        label.font = .systemFont(ofSize:11,weight:.semibold)
        label.alignment = .center; label.textColor = .white
        label.frame = NSRect(x:86+dx*45-37,y:64+dy*43-9,width:74,height:18)
        label.wantsLayer = true; label.layer?.cornerRadius = 8
        label.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.87).cgColor
        view.addSubview(label)
        if motion {
            let a = CABasicAnimation(keyPath:"strokeEnd")
            a.fromValue = 0; a.toValue = 1; a.duration = 0.16
            ring.add(a,forKey:"reveal")
        }
        window = panel; panel.setFrame(rect,display:true); panel.orderFrontRegardless()
        dismissal = Task { [weak self] in
            try? await Task.sleep(nanoseconds:3_500_000_000)
            if !Task.isCancelled { self?.clear() }
        }
    }
}
