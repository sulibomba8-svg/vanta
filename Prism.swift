import AppKit
import QuartzCore

final class PassivePanel:NSPanel {
    override var canBecomeMain:Bool { false }
    override var canBecomeKey:Bool { false }
}

@MainActor final class CursorEngine {
    private(set) var panel:PassivePanel?
    private var last:CGPoint?
    private var dismissal:Task<Void,Never>?
    private var focus:PassivePanel?
    private(set) var latency = TimingWindow()
    static func convert(_ point:CGPoint, bounds:CGRect, screen:CGRect) -> CGPoint? {
        guard bounds.contains(point), !screen.isEmpty else { return nil }
        return CGPoint(x:screen.minX+(point.x-bounds.minX)*screen.width/bounds.width,
                       y:screen.maxY-(point.y-bounds.minY)*screen.height/bounds.height)
    }
    static func surface(_ rect:CGRect) -> PassivePanel {
        let p = PassivePanel(contentRect:rect,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:true)
        p.isOpaque = false; p.backgroundColor = .clear; p.hasShadow = false
        p.ignoresMouseEvents = true; p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        p.level = .floating; p.animationBehavior = .none
        p.contentView?.wantsLayer = true
        return p
    }
    func clear() {
        dismissal?.cancel(); dismissal = nil
        panel?.orderOut(nil); panel = nil; last = nil
        focus?.orderOut(nil); focus = nil
    }
    static func polygon(_ points:[CGPoint]) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between:points); path.closeSubpath()
        return path
    }
    private func facet(_ path:CGPath,_ color:NSColor,_ parent:CALayer) -> CAShapeLayer {
        let layer = CAShapeLayer()
        layer.path = path; layer.fillColor = color.cgColor
        layer.contentsScale = panel?.backingScaleFactor ?? 2
        parent.addSublayer(layer)
        return layer
    }
    func show(_ e:ActionEvent, rect:CGRect?, accent:NSColor, reduced:Bool, replay:Bool = false) {
        let prefs = UserDefaults.standard
        guard e.phase != .interrupted, let point = e.point, let id = e.display,
              prefs.integer(forKey:"prismDesign") != 2,
              let screen = NSScreen.screens.first(where:{ ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id }),
              let tip = Self.convert(point,bounds:CGDisplayBounds(id),screen:screen.frame) else { clear(); return }
        render(e,tip:tip,accent:accent,reduced:reduced,replay:replay)
        if !replay, let rect, rect.contains(point), rect.width <= 700, rect.height <= 350,
           prefs.bool(forKey:"prismFocus"), !e.phase.closed, e.phase != .executed,
           let top = Self.convert(rect.origin,bounds:CGDisplayBounds(id),screen:screen.frame) {
            let scale = screen.frame.width/CGDisplayBounds(id).width
            let vertical = screen.frame.height/CGDisplayBounds(id).height
            let outline = CGRect(x:top.x,y:top.y-rect.height*vertical,width:rect.width*scale,height:rect.height*vertical)
            let p = Self.surface(outline.insetBy(dx:-3,dy:-3))
            p.contentView?.layer?.borderColor = accent.withAlphaComponent(0.85).cgColor
            p.contentView?.layer?.borderWidth = 1.5; p.contentView?.layer?.cornerRadius = 7
            focus = p; p.orderFrontRegardless()
        }
    }
    func render(_ e:ActionEvent,tip:CGPoint,accent:NSColor,reduced:Bool,replay:Bool = false) {
        let prefs = UserDefaults.standard
        let still = reduced || prefs.bool(forKey:"prismStill") || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let origin = last ?? tip
        let travel = !still && e.phase == .planned && hypot(origin.x-tip.x,origin.y-tip.y) < 320
        let start = travel ? origin : tip
        let area = CGRect(origin:tip,size:CGSize(width:1,height:1)).union(CGRect(origin:start,size:CGSize(width:1,height:1))).insetBy(dx:-56,dy:-56).integral
        dismissal?.cancel(); focus?.orderOut(nil); focus = nil
        let p = panel ?? Self.surface(area)
        panel = p; last = tip
        if p.frame != area { p.setFrame(area,display:false) }
        guard let layer = p.contentView?.layer else { clear(); return }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.sublayers = nil
        let sprite = CALayer()
        sprite.position = CGPoint(x:tip.x-area.minX,y:tip.y-area.minY)
        layer.addSublayer(sprite)
        let tint = replay ? NSColor.systemPurple : e.phase == .verified ? .systemGreen : e.phase == .failed ? .systemRed : e.phase == .unverified ? .systemOrange : accent
        let size = [1.0,0.76,1.28][max(0,min(2,prefs.integer(forKey:"prismSize")))]
        let display = NSScreen.screens.first { $0.frame.contains(tip) }?.frame
        let sx:CGFloat = (display?.maxX ?? .infinity)-tip.x < 40 ? -1 : 1
        let sy:CGFloat = tip.y-(display?.minY ?? -.infinity) < 40 ? -1 : 1
        sprite.setAffineTransform(CGAffineTransform(scaleX:sx*size,y:sy*size))
        let a = CGPoint.zero, b = CGPoint(x:27,y:-10), c = CGPoint(x:15,y:-15), d = CGPoint(x:10,y:-30), h = CGPoint(x:9,y:-10)
        let rim = facet(Self.polygon([a,b,c,d]),.black.withAlphaComponent(0.84),sprite)
        rim.lineJoin = .round; rim.strokeColor = NSColor.white.cgColor; rim.lineWidth = 1.25
        if !prefs.bool(forKey:"prismNoGlow") {
            rim.shadowColor = tint.cgColor; rim.shadowRadius = 3; rim.shadowOpacity = 0.55
            rim.shadowOffset = .zero; rim.shadowPath = rim.path
        }
        _ = facet(Self.polygon([a,b,h]),tint,sprite)
        _ = facet(Self.polygon([a,h,d]),tint.blended(withFraction:0.48,of:.white) ?? .white,sprite)
        if prefs.integer(forKey:"prismDesign") == 0 {
            _ = facet(Self.polygon([CGPoint(x:17,y:-17),CGPoint(x:24,y:-14),CGPoint(x:14,y:-25)]),tint,sprite)
        }
        let core = facet(Self.polygon([h,CGPoint(x:17,y:-11),CGPoint(x:11,y:-18)]),.white,sprite)
        let fast = prefs.bool(forKey:"prismFast")
        // Shape, not just hue, distinguishes verified, uncertain and failed effects.
        if e.phase.closed {
            let symbol = CAShapeLayer(), path = CGMutablePath()
            let x:CGFloat = sx < 0 ? -32 : 32, y:CGFloat = sy < 0 ? 28 : -28
            let center = CGPoint(x:sprite.position.x+x,y:sprite.position.y+y)
            func pt(_ a:CGFloat,_ b:CGFloat) -> CGPoint { CGPoint(x:center.x+a,y:center.y+b) }
            if e.phase == .verified { path.addLines(between:[pt(-5,0),pt(-1,-4),pt(6,4)]) }
            else if e.phase == .failed {
                path.addLines(between:[pt(-4,-4),pt(4,4)]); path.move(to:pt(-4,4)); path.addLine(to:pt(4,-4))
            } else { path.addLines(between:[pt(-4,0),pt(4,0)]) }
            let disc = CAShapeLayer()
            disc.path = CGPath(ellipseIn:CGRect(x:center.x-9,y:center.y-9,width:18,height:18),transform:nil)
            disc.fillColor = NSColor.black.withAlphaComponent(0.9).cgColor
            symbol.path = path; symbol.strokeColor = tint.cgColor
            symbol.fillColor = nil; symbol.lineCap = .round; symbol.lineWidth = 2.25
            disc.addSublayer(symbol); layer.addSublayer(disc)
        }
        if !still {
            if start != tip {
                let move = CABasicAnimation(keyPath:"position")
                move.fromValue = NSValue(point:CGPoint(x:start.x-area.minX,y:start.y-area.minY))
                move.toValue = NSValue(point:sprite.position)
                move.duration = fast ? 0.085 : 0.15
                move.timingFunction = CAMediaTimingFunction(name:.easeInEaseOut)
                sprite.add(move,forKey:"glide")
                if !prefs.bool(forKey:"prismNoTrail") {
                    let trail = CAShapeLayer(), line = CGMutablePath()
                    line.move(to:CGPoint(x:start.x-area.minX,y:start.y-area.minY)); line.addLine(to:sprite.position)
                    trail.path = line; trail.lineWidth = 1.3; trail.strokeColor = tint.cgColor; trail.opacity = 0
                    layer.insertSublayer(trail,below:sprite)
                    let fade = CABasicAnimation(keyPath:"opacity"); fade.fromValue = 0.38; fade.toValue = 0; fade.duration = move.duration
                    trail.add(fade,forKey:"trail")
                }
            }
            let pulse = CABasicAnimation(keyPath:"opacity")
            pulse.fromValue = 1; pulse.toValue = 0.18; pulse.autoreverses = true
            pulse.duration = e.phase == .executed ? 0.072 : 0.38
            pulse.repeatCount = e.phase == .executed ? (e.kind == "double_click" ? 2 : 1) : (e.phase.closed ? 1 : 3)
            core.add(pulse,forKey:"signal")
        }
        CATransaction.commit()
        p.orderFrontRegardless()
        if !replay { latency.record(ProcessInfo.processInfo.systemUptime-e.time) }
        dismissal = Task { [weak self] in
            do { try await Task.sleep(nanoseconds:e.phase.closed || replay ? 650_000_000 : 2_500_000_000) } catch { return }
            self?.clear()
        }
    }
}

@MainActor final class LiveHUD {
    let window = NSPanel(contentRect:NSRect(x:0,y:0,width:338,height:130),styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:true)
    private let title = NSTextField(labelWithString:"VANTA")
    private let info = NSTextField(labelWithString:"")
    private let signal = NSTextField(labelWithString:"")
    private let detail = NSTextField(labelWithString:"")
    private let pause = NSButton()
    private var compact = false
    init(target:AnyObject,stop:Selector,takeover:Selector,hide:Selector) {
        window.isFloatingPanel = true; window.hidesOnDeactivate = false
        window.isMovableByWindowBackground = true; window.isOpaque = false; window.backgroundColor = .clear
        window.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        window.isReleasedWhenClosed = false
        let view = NSView(frame:NSRect(x:0,y:0,width:338,height:130))
        window.contentView = view; view.wantsLayer = true
        view.layer?.cornerRadius = 16; view.layer?.backgroundColor = NSColor(white:0.07,alpha:0.96).cgColor
        view.layer?.borderWidth = 1; view.layer?.borderColor = NSColor.white.withAlphaComponent(0.16).cgColor
        for (i,f) in [title,info,detail,signal].enumerated() {
            f.frame = NSRect(x:14,y:100-i*26,width:i == 0 ? 146 : 310,height:19)
            f.font = i == 0 ? .systemFont(ofSize:12,weight:.bold) : .monospacedSystemFont(ofSize:11,weight:.medium)
            f.lineBreakMode = .byTruncatingTail; f.textColor = i == 3 ? .lightGray : .white
            view.addSubview(f)
        }
        for (i,name) in ["Pause","Stop","−","×"].enumerated() {
            let b = i == 0 ? pause : NSButton()
            b.title = name; b.bezelStyle = .inline; b.controlSize = .small
            b.target = i == 2 ? self : target
            b.action = [takeover,stop,#selector(collapse),hide][i]
            b.frame = NSRect(x:[160,223,270,299][i],y:99,width:[62,46,28,28][i],height:22)
            if i >= 2 { b.setAccessibilityLabel(i == 2 ? "Collapse live HUD" : "Hide live HUD") }
            b.contentTintColor = i == 1 ? .systemRed : .white; view.addSubview(b)
        }
        window.center()
    }
    @objc private func collapse() {
        compact.toggle()
        if let fold = window.contentView?.subviews.compactMap({ $0 as? NSButton }).first(where:{ $0.action == #selector(collapse) }) {
            fold.title = compact ? "+" : "−"
            fold.setAccessibilityLabel(compact ? "Expand live HUD" : "Collapse live HUD")
        }
        var rect = window.frame
        rect.origin.y = rect.maxY - (compact ? 42 : 130)
        rect.size.height = compact ? 42 : 130
        for item in window.contentView?.subviews ?? [] { item.frame.origin.y += compact ? -88 : 88 }
        for f in [info,detail,signal] { f.isHidden = compact }
        window.setFrame(rect,display:true)
    }
    func update(_ state:String, task:String, action:String, source:String, paused:Bool, tint:NSColor) {
        if title.stringValue != state { title.stringValue = state }
        title.textColor = tint
        pause.title = paused ? "Resume" : "Pause"
        for (field,text) in [(info,task),(detail,action),(signal,source)] where field.stringValue != text {
            field.stringValue = text
        }
        if !window.isVisible {
            if let r = NSScreen.main?.visibleFrame { window.setFrameTopLeftPoint(CGPoint(x:r.maxX-354,y:r.maxY-64)) }
            window.orderFrontRegardless()
        }
    }
}
