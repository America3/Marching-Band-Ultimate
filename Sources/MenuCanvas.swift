import UIKit
import CoreText

// The hit regions use the same coordinates as the artwork. Draw the latter in
// one pass at screen resolution so iOS never enlarges a 480-point text layer.
final class MenuCanvas: UIView {
    static let navy = 0x0b3069, secondary = 0x969aa2, yellow = 0xffd84a
    static let holdDuration: TimeInterval = 0.55
    enum Layout {
        case menu, teamPicker
        static let teamFit: CGFloat = 390.0/393.0
        func scale(_ size: CGSize) -> CGFloat {
            switch self {
            case .menu: return min(size.width/508,size.height/292.5)
            case .teamPicker: return min(size.width/480,size.height/270)*Self.teamFit
            }
        }
    }

    let base: Int
    let layout: Layout
    private let controls: Overlay
    private var layers: [(MenuInk) -> Void] = []
    var toast: String? { didSet { invalidate(box(0,110,480,48)) } }

    // Menu artwork is drawn in the same centered coordinate system as the
    // controls. Allow for the stepped shadow and the two-point press offset.
    func invalidate(_ tile: CGRect) {
        setNeedsDisplay(pressArea(tile))
    }
    private func pressArea(_ tile: CGRect) -> CGRect {
        let s = layout.scale(bounds.size), r = tile.insetBy(dx:-5,dy:-5)
        return box(bounds.midX+(r.minX-240)*s,bounds.midY+(r.minY-135)*s,r.width*s,r.height*s).integral
    }
    #if DEBUG && targetEnvironment(simulator)
    func checkPress(_ button: MenuButton) {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1; format.opaque = true
        let renderer = UIGraphicsImageRenderer(size:bounds.size,format:format)
        let area = pressArea(button.frame)
        func full() -> UIImage { renderer.image { render(in:$0.cgContext,size:bounds.size) } }
        var previous = full()
        for pressed in [true,false] {
            button.isHighlighted = pressed
            let partial = renderer.image { output in
                previous.draw(at:.zero,blendMode:.copy,alpha:1)
                output.cgContext.clip(to:area)
                render(in:output.cgContext,size:bounds.size)
            }
            previous = full()
            precondition(FieldArt.rgba(partial) == FieldArt.rgba(previous),"Menu press changed pixels")
        }
    }
    #endif

    init(_ board: Overlay, bounds: CGRect, base: Int, layout: Layout) {
        self.base = base
        self.layout = layout
        controls = board
        super.init(frame:bounds)
        isUserInteractionEnabled = false
        contentMode = .redraw
        backgroundColor = rgba(base)
        autoresizingMask = [.flexibleWidth, .flexibleHeight]
    }
    required init?(coder: NSCoder) { fatalError("Programmatic menu") }

    override func draw(_ rect: CGRect) {
        render(in:UIGraphicsGetCurrentContext()!, size:bounds.size)
    }
    func render(in context: CGContext, size: CGSize) {
        let s = layout.scale(size)
        context.saveGState()
        context.setFillColor(rgba(base).cgColor)
        context.fill(CGRect(origin:.zero,size:size))
        context.translateBy(x:size.width/2-240*s,y:size.height/2-135*s)
        context.scaleBy(x:s,y:s)
        let pen = MenuInk(context)
        for layer in layers { layer(pen) }
        if let text = toast {
            let w = pen.width(text)+24
            pen.step(box(240-w/2,114,w,40),0x0b1421)
            pen.label(text,240,130)
        }
        context.restoreGState()
    }
    func art(_ paint: @escaping (MenuInk) -> Void) { layers.append(paint) }

    func label(_ text: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat = 8,
               _ color: Int = white, _ alignment: NSTextAlignment = .center, limit: CGFloat = 480) {
        art { $0.label(text,x,y,size,color,alignment,limit:limit) }
    }
    func outline(_ title: String, _ r: CGRect) {
        let fill = base
        art { pen in
            pen.step(r,white)
            pen.step(r.insetBy(dx:2,dy:2),fill)
            let width = pen.width(title)+6
            pen.rect(box(r.midX-width/2,r.minY-3,width,8),fill)
            pen.label(title,r.midX,r.minY-3)
        }
    }
    @discardableResult
    func tile(_ name: String, _ r: CGRect, fill: Int? = nil,
              art paint: @escaping (MenuInk) -> Void, action: (() -> Void)?) -> MenuButton {
        let b = MenuButton(frame:r)
        b.canvas = self
        b.accessibilityLabel = name
        b.isEnabled = action != nil
        if let action {
            b.addAction(UIAction { _ in Audio.shared.cue("click",0.18); action() },for:.touchUpInside)
        }
        controls.addSubview(b)
        let face = fill ?? base
        art { pen in
            guard pen.cg.boundingBoxOfClipPath.intersects(r.insetBy(dx:-5,dy:-5)) else { return }
            let pressed = b.isHighlighted && b.isEnabled
            let ctx = pen.cg
            ctx.saveGState()
            ctx.translateBy(x:r.minX,y:r.minY)
            if pressed {
                ctx.translateBy(x:-2,y:2)
            } else {
                pen.step(b.bounds.offsetBy(dx:-2,dy:2),0x606060)
                pen.rect(box(-1,r.height-3,3,3),0x606060)
                pen.rect(box(0,r.height-2,2,2),0x303030)
                pen.rect(box(0,r.height-1,1,1),0x606060)
            }
            pen.step(b.bounds,b.isEnabled ? (b.isFocused ? Self.yellow:white):0xaaaaaa)
            pen.step(b.bounds.insetBy(dx:2,dy:2),b.isEnabled ? face:0x1f1f1f)
            paint(pen)
            ctx.restoreGState()
        }
        return b
    }
    @discardableResult
    func key(_ name: String, _ r: CGRect, _ fill: Int? = nil, _ size: CGFloat = 8,
             ink: Int = white, action: (() -> Void)?) -> MenuButton {
        let tint = action == nil ? 0x979797:ink
        return tile(name,r,fill:fill,art:{ pen in
            pen.label(name,r.width/2,(r.height-size)/2,size,tint,limit:r.width-10)
        },action:action)
    }
}

final class MenuButton: UIButton {
    weak var canvas: MenuCanvas?
    private var meter: CALayer?
    func enableMeter() {
        let line = CALayer()
        line.anchorPoint = CGPoint(x:0,y:0)
        line.frame = box(5,80,208,2)
        line.backgroundColor = rgba(MenuCanvas.yellow).cgColor
        line.isHidden = true
        layer.addSublayer(line)
        meter = line
    }
    override var isHighlighted: Bool {
        didSet {
            guard oldValue != isHighlighted else { return }
            canvas?.invalidate(frame)
            guard let line = meter else { return }
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            line.isHidden = !isHighlighted
            line.removeAllAnimations()
            if isHighlighted {
                let fill = CABasicAnimation(keyPath:"transform.scale.x")
                fill.fromValue = 0
                fill.toValue = 1
                fill.duration = MenuCanvas.holdDuration
                fill.timingFunction = CAMediaTimingFunction(name:.linear)
                line.add(fill,forKey:"hold")
            }
            CATransaction.commit()
        }
    }
    override func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) {
        super.didUpdateFocus(in:context,with:coordinator)
        canvas?.setNeedsDisplay()
    }
}

@MainActor
struct MenuInk {
    let cg: CGContext
    init(_ cg: CGContext) { self.cg = cg }

    func rect(_ r: CGRect, _ color: Int, alpha: CGFloat = 1) {
        cg.setFillColor(rgba(color).withAlphaComponent(alpha).cgColor)
        cg.fill(r)
    }
    func polygon(_ points: [(CGFloat,CGFloat)], _ color: Int, holes: [[(CGFloat,CGFloat)]] = []) {
        cg.beginPath()
        cg.addLines(between:points.map { CGPoint(x:$0.0,y:$0.1) })
        cg.closePath()
        for hole in holes {
            cg.addLines(between:hole.map { CGPoint(x:$0.0,y:$0.1) })
            cg.closePath()
        }
        cg.setFillColor(rgba(color).cgColor)
        cg.fillPath(using:holes.isEmpty ? .winding:.evenOdd)
    }
    func step(_ r: CGRect, _ color: Int) {
        let l = r.minX, t = r.minY, a = r.maxX, b = r.maxY
        polygon([(l+2,t),(a-2,t),(a-2,t+1),(a-1,t+1),(a-1,t+2),(a,t+2),
                 (a,b-2),(a-1,b-2),(a-1,b-1),(a-2,b-1),(a-2,b),(l+2,b),
                 (l+2,b-1),(l+1,b-1),(l+1,b-2),(l,b-2),(l,t+2),(l+1,t+2),
                 (l+1,t+1),(l+2,t+1)],color)
    }

    // Pixel Operator 8 has a seven-pixel cap height. Use its unhinted outlines
    // and advances, including the final tracking space, just like the preview.
    private struct Letter {
        let advance: CGFloat
        let path: CGPath?
    }
    private static let font = CTFontCreateWithName("PixelOperator8-Bold" as CFString,8,nil)
    private static var glyphs: [UInt16:Letter] = [:]
    private static func glyph(_ code: UInt16) -> Letter {
        if let letter = glyphs[code] { return letter }
        let result: Letter
        if code == 0x25b8 {
            let p = CGMutablePath()
            p.move(to:CGPoint(x:1,y:4))
            p.addLine(to:CGPoint(x:4,y:2.5))
            p.addLine(to:CGPoint(x:1,y:1))
            p.closeSubpath()
            result = Letter(advance:5,path:p)
        } else {
            var c = code, g: CGGlyph = 0
            if !CTFontGetGlyphsForCharacters(font,&c,&g,1) {
                c = 63
                CTFontGetGlyphsForCharacters(font,&c,&g,1)
            }
            var size = CGSize.zero
            CTFontGetAdvancesForGlyphs(font,.horizontal,&g,&size,1)
            result = Letter(advance:size.width,path:CTFontCreatePathForGlyph(font,g,nil))
        }
        glyphs[code] = result
        return result
    }
    func width(_ s: String, _ size: CGFloat = 8, tracking: CGFloat? = nil) -> CGFloat {
        let spacing = tracking ?? size/16
        return s.utf16.reduce(CGFloat.zero) { $0 + Self.glyph($1).advance*size/8 + spacing }
    }
    func label(_ s: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat = 8,
               _ color: Int = white, _ alignment: NSTextAlignment = .center,
               limit: CGFloat = 480, tracking: CGFloat? = nil) {
        let natural = width(s,size,tracking:tracking)
        guard natural > 0 else { return }
        let w = min(natural,limit)
        let start = alignment == .left ? x : (alignment == .right ? x-w : x-w/2)
        let spacing = (tracking ?? size/16)*8/size
        cg.saveGState()
        cg.translateBy(x:start,y:y-0.36+7*size/8)
        cg.scaleBy(x:size/8*w/natural,y:-size/8)
        cg.setFillColor(rgba(color).cgColor)
        for code in s.utf16 {
            let glyph = Self.glyph(code)
            if let path = glyph.path { cg.addPath(path); cg.fillPath() }
            cg.translateBy(x:glyph.advance+spacing,y:0)
        }
        cg.restoreGState()
    }

    func field() {
        for i in 0...10 {
            let x = 8+CGFloat(i)*20
            rect(box(x,70,i==10 ? 10:20,50),i%2==0 ? 0x3f8f3a:0x3a8435)
            if i<10 { rect(box(x+19,70,1,50),white,alpha:0.75) }
        }
    }
    func qb(_ x: CGFloat) {
        cg.saveGState()
        let r = box(x,7,34,34)
        cg.clip(to:r)
        rect(r,0x5cc8ff)
        cg.translateBy(x:r.midX,y:r.midY)
        cg.rotate(by:-CGFloat.pi/4)
        for i in -3...3 { rect(box(-29,CGFloat(i)*12,58,6),0x57bcf0) }
        cg.restoreGState()
        label("QB",x+3,10,8,white,.left)
    }
    func badge(_ x: CGFloat) {
        rect(box(x,-4,31,12),0xb4b4b4)
        label("NEW",x+15.5,-2,8,0x222222)
    }
    static let pair = UIImage(named:"MenuMatchup")
    func mark(_ team: School, _ image: UIImage?, _ r: CGRect) {
        if (team.id == 64 || team.id == 71), let pair = Self.pair {
            let scale = min(r.width/85,r.height/84)
            let dx: CGFloat = team.id == 64 ? 0:92
            cg.saveGState()
            cg.clip(to:r)
            pair.draw(in:box(r.midX-(42.5+dx)*scale,r.midY-42*scale,177*scale,84*scale))
            cg.restoreGState()
        } else if let image {
            let side = min(r.width,r.height)
            cg.saveGState()
            cg.interpolationQuality = .none
            image.draw(in:box(r.midX-side/2,r.midY-side/2,side,side))
            cg.restoreGState()
        } else {
            rect(r,team.color)
            let small = r.width <= 24
            label(team.abbr.uppercased(),r.midX,r.midY-(small ? 2.5:4),small ? 5:9,white,limit:r.width-3)
        }
    }
    func wrench() {
        cg.saveGState()
        cg.translateBy(x:7.5,y:7)
        polygon([(9,0),(14,0),(14,3),(11,3),(11,6),(12,6),(12,7),(14,7),(14,6),(15,6),
                 (15,4),(17,4),(17,8),(16,8),(16,9),(15,9),(15,10),(11,10),(11,11),(10,11),
                 (10,12),(9,12),(9,13),(8,13),(8,14),(7,14),(7,15),(6,15),(6,16),(5,16),
                 (5,17),(3,17),(3,16),(2,16),(2,15),(1,15),(1,14),(0,14),(0,12),(1,12),
                 (1,11),(2,11),(2,10),(3,10),(3,9),(4,9),(4,8),(5,8),(5,7),(6,7),(6,6),
                 (7,6),(7,2),(8,2),(8,1),(9,1)],white)
        cg.restoreGState()
    }
    func back() {
        cg.saveGState()
        cg.translateBy(x:7.5,y:7)
        polygon([(0,7),(1,7),(1,6),(2,6),(2,5),(3,5),(3,4),(4,4),(4,3),(5,3),(5,2),(6,2),
                 (6,1),(8,1),(8,6),(17,6),(17,12),(8,12),(8,17),(6,17),(6,16),(5,16),
                 (5,15),(4,15),(4,14),(3,14),(3,13),(2,13),(2,12),(1,12),(1,11),(0,11)],white)
        cg.restoreGState()
    }
    func speaker(_ on: Bool) {
        cg.saveGState()
        cg.translateBy(x:7,y:6.5)
        polygon([(0,7),(4,7),(9,3),(10,3),(10,15),(9,15),(4,11),(0,11)],white)
        cg.setStrokeColor(UIColor.white.cgColor)
        cg.setLineWidth(1.3)
        cg.move(to:CGPoint(x:12,y:6))
        if on {
            cg.addQuadCurve(to:CGPoint(x:12,y:12),control:CGPoint(x:15,y:9))
            cg.move(to:CGPoint(x:15,y:4))
            cg.addQuadCurve(to:CGPoint(x:15,y:14),control:CGPoint(x:20,y:9))
        } else {
            cg.addLine(to:CGPoint(x:18,y:12))
            cg.move(to:CGPoint(x:18,y:6))
            cg.addLine(to:CGPoint(x:12,y:12))
        }
        cg.strokePath()
        cg.restoreGState()
    }
    func trophy() {
        cg.saveGState()
        cg.translateBy(x:59,y:8.6)
        polygon([(5,1),(21,1),(21,3),(25,3),(25,10),(24,10),(24,12),(22,12),(22,14),
                 (19,14),(19,15),(17,15),(17,16),(15,16),(15,20),(19,20),(19,21),(20,21),
                 (20,25),(6,25),(6,21),(7,21),(7,20),(11,20),(11,16),(9,16),(9,15),
                 (7,15),(7,14),(4,14),(4,12),(2,12),(2,10),(1,10),(1,3),(5,3)],MenuCanvas.yellow,
                holes:[[(3,5),(3,9),(4,9),(4,11),(6,11),(6,9),(5,9),(5,5)],
                       [(21,5),(21,9),(20,9),(20,11),(22,11),(22,9),(23,9),(23,5)]])
        cg.restoreGState()
    }
    func logIcon() {
        cg.saveGState()
        cg.translateBy(x:97,y:7)
        cg.setLineWidth(2)
        cg.setStrokeColor(rgba(MenuCanvas.yellow).cgColor)
        cg.addLines(between:[CGPoint(x:11,y:24),CGPoint(x:4,y:24),CGPoint(x:4,y:2),CGPoint(x:21,y:2),CGPoint(x:21,y:13)])
        for y in [CGFloat(7),11] { cg.move(to:CGPoint(x:8,y:y)); cg.addLine(to:CGPoint(x:17,y:y)) }
        cg.move(to:CGPoint(x:21,y:22)); cg.addLine(to:CGPoint(x:26,y:27))
        cg.strokePath()
        cg.strokeEllipse(in:box(11.7,13.2,10.6,10.6))
        cg.restoreGState()
    }
}
