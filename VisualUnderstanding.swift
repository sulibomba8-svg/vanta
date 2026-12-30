import Vision
import CryptoKit
import Foundation

struct VisualLabel: Equatable {
    let text:String, confidence:Float, rect:CGRect // normalized, top left
}
struct VisualIndex {
    var bands:[Data] = []
    var labels:[VisualLabel] = []
    var reused = 0
    var failed = false
    var text:String { String(labels.map(\.text).joined(separator:"\n").prefix(2400)) }
}
enum VisualUnderstandingEngine {
    // Hash actual masked pixels. A lossy preview or downsample is insufficient to reuse text.
    static func bands(_ image:CGImage) -> [Data] {
        let w = image.width, h = image.height
        guard h >= 256, let context = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:4*w,
            space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue) else { return [] }
        context.draw(image,in:CGRect(x:0,y:0,width:w,height:h))
        guard let ptr = context.data else { return [] }
        return (0..<4).map { i in
            let a = h*i/4, b = h*(i+1)/4
            var digest = SHA256()
            digest.update(data:Data("\(w)x\(h):\(i)".utf8))
            digest.update(bufferPointer:UnsafeRawBufferPointer(start:ptr.advanced(by:a*w*4),count:(b-a)*w*4))
            return Data(digest.finalize())
        }
    }
    static func inspect(_ image:CGImage, previous:VisualIndex?) throws -> VisualIndex {
        let keys = bands(image)
        var result = VisualIndex(bands:keys)
        var area = CGRect(x:0,y:0,width:1,height:1)
        if let previous, !previous.failed, keys.count == 4, previous.bands.count == 4 {
            let changes = keys.indices.filter { keys[$0] != previous.bands[$0] }
            guard let lo = changes.first, let hi = changes.last else {
                result.labels = previous.labels; result.reused = 4; return result
            }
            let top = max(0,CGFloat(lo)/4-0.06), bottom = min(1,CGFloat(hi+1)/4+0.06)
            // Extend through old text crossing either edge before replacing the interval.
            area = CGRect(x:0,y:top,width:1,height:bottom-top)
            for label in previous.labels where area.intersects(label.rect) { area = area.union(label.rect) }
            result.labels = previous.labels.filter { !$0.rect.intersects(area) }
            result.reused = 3-(hi-lo)
        }
        try Task.checkCancellation()
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .fast
        request.usesLanguageCorrection = false
        request.regionOfInterest = CGRect(x:0,y:max(0,1-area.maxY),width:1,height:min(1,area.height))
        do { try VNImageRequestHandler(cgImage:image).perform([request]) }
        catch { return VisualIndex(failed:true) }
        try Task.checkCancellation()
        for observation in (request.results ?? []).prefix(160) {
            guard let candidate = observation.topCandidates(1).first else { continue }
            let r = observation.boundingBox
            result.labels.append(VisualLabel(text:String(candidate.string.prefix(256)),confidence:candidate.confidence,
                rect:CGRect(x:r.minX,y:1-r.maxY,width:r.width,height:r.height)))
        }
        result.labels.sort { $0.rect.minY == $1.rect.minY ? $0.rect.minX < $1.rect.minX : $0.rect.minY < $1.rect.minY }
        result.labels = Array(result.labels.prefix(160))
        return result
    }
}
