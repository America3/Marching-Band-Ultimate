import Combine
import SpriteKit
import UIKit

private extension SKLabelNode {
    func showText(_ value: String) {
        if text != value { text = value }
    }
}

private extension Point {
    var cg: CGPoint { CGPoint(x: x, y: y) }
    init(_ location: CGPoint) { self.init(Double(location.x), Double(location.y)) }
}

final class FieldScene: SKScene, ObservableObject {
    enum Screen { case menu, playing, paused }
    @Published private(set) var screen = Screen.menu
    @Published var strength = 8
    @Published var extended = false
    @Published var concept = 0
    private(set) var live = false
    private var model = PassingDrill()
    var pulseFrame: ((Double, PassingDrill) -> (strength: Double, wobble: Double))?
    private var routeNoise = 0.0, routeTime = 0.0
    private var lastLunge = -1
    private var attempts = 0
    private var catches = 0
    private var lastTime: TimeInterval?
    private var idle = 0.0
    private var loggedPhase: PassingDrill.Phase?
    private var loggedTick = -15, loggedTips = 0, loggedPick: Int?
    private var frameCount = 0, gapCount = 0, coalesced = 0
    private var updating = false
    // Offset only the rendered field. Changing the SKView transform during
    // update feeds layout back into SpriteKit on some displays.
    var crowdOffset = CGPoint.zero
    private var frameTotal = 0.0, worstGap = 0.0
    private var inputBegan = 0.0, inputStart = Point.zero
    private func traceFrame(_ delta: Double, applied: Double) {
        guard delta > 0, timeScale > 0 else { return }
        frameCount += 1; frameTotal += delta; worstGap = max(worstGap,delta)
        if delta > 0.05 {
            gapCount += 1
            GameDiagnostics.shared.event("FRAME_GAP","tick=\(model.ticks) phase=\(model.phase) replay=\(replaying) " +
                "rawMs=\(GameDiagnostics.number(delta*1000)) appliedMs=\(GameDiagnostics.number(applied*1000))")
        }
        if frameTotal >= 3 { tracePerformance() }
    }
    private func tracePerformance() {
        guard frameCount > 0 else { return }
        GameDiagnostics.shared.event("PERF","frames=\(frameCount) fps=\(GameDiagnostics.number(Double(frameCount)/frameTotal)) " +
            "worstMs=\(GameDiagnostics.number(worstGap*1000)) over50ms=\(gapCount) coalesced=\(coalesced) replay=\(replaying) speed=\(timeScale)")
        frameCount = 0; frameTotal = 0; worstGap = 0; gapCount = 0; coalesced = 0
    }
    // At most four periodic state samples per simulated second. Phase changes,
    // launches, tips, interceptions and contact get their own immediate record.
    private func traceState() {
        let changed = loggedPhase != model.phase || loggedTips != model.deflections.count || loggedPick != model.interceptor
        guard changed || model.ticks-loggedTick >= 15 else { return }
        loggedTick = model.ticks; loggedPhase = model.phase
        loggedTips = model.deflections.count; loggedPick = model.interceptor
        GameDiagnostics.shared.event("STATE",model.diagnosticState +
            " chaser=\(model.chaser ?? -9) camera=\(cameraOrigin.debugPair) zoom=\(GameDiagnostics.number(zoom))")
        if let hit = model.impact, changed {
            GameDiagnostics.shared.event("CONTACT","type=dive tick=\(model.ticks) age=\(hit.launchAge) " +
                "velocity=\(hit.velocity.debugPair) tackler=\(model.tackler ?? -9) returnTackler=\(model.returnTackler ?? -9)")
        } else if model.phase == .dead && (model.tackler != nil || model.returnTackler != nil) {
            GameDiagnostics.shared.event("CONTACT","type=body tick=\(model.ticks) tackler=\(model.tackler ?? -9) returnTackler=\(model.returnTackler ?? -9)")
        }
    }
    private func trackTouch(_ touch: UITouch) {
        mainTouch = touch
        inputBegan = touch.timestamp; inputStart = input(touch)
        GameDiagnostics.shared.event("INPUT","begin tick=\(model.ticks) phase=\(model.phase) chasing=\(chasing) selected=\(model.defender ?? -9)")
    }
    private weak var mainTouch: UITouch?
    private weak var modeTouch: UITouch?
    private var steerOrigin: Point?
    var art = FieldArt()
    var timeScale = 1.0
    @Published var preSnap = false
    @Published var endPlay = false
    @Published var replaying = false
    @Published var elapsed = 0
    private var contest = false
    private var kickHeard = false
    private var mirroredKits = false
    private var defending = false
    private var steerEnabled = true
    private var cpuContext = PlayContext()
    private var taps = TouchSequence()
    private var travel = 0.0
    private var yardLine = 2000.0
    private var stripes = [SKSpriteNode]()
    private var runnerStart = Point.zero
    private var runnerTime = 0.0
    private var startingHeading = Point(1,0)
    private var floated = false
    private var cpuRun = false
    private let callout = SKLabelNode(fontNamed:"PixelOperator8-Bold")
    private var frames = [PassingDrill]()
    private var replayTime = 0.0, replayIndex = 0
    private var sidelineFrames = [(SKSpriteNode,[SKTexture],Double,SKTexture?)]()
    private var sidelinePhase = -1
    private let targets = (0..<4).map { _ in SKLabelNode(fontNamed:"PixelOperator8-Bold") }
    private var names = [String]()
    var leftward = false
    private var readyDirection: Bool?
    private let grassNode = SKSpriteNode()
    private let crowdNode = SKSpriteNode()
    private let rings = (0..<8).map { _ in SKSpriteNode() }
    private var stars = [SKSpriteNode](), outlines = [SKSpriteNode]()
    private var goalposts = [SKSpriteNode]()
    private var special = false
    private let shade = SKSpriteNode(texture:nil,color:.clear,size:CGSize(width:2600,height:540))
    private var kickoffLight = 1, condition = 0, seasonWeek = 1
    private var currentLight: StadiumLight?
    private var weather: SKEmitterNode?
    private var finalFrame: PassingDrill?
    var result: PassingDrill { finalFrame ?? model }

    func stadium(_ team: School, weather condition: Int, neutral: String? = nil,
                 visitors: School? = nil, lighting: Int = 1, homeTeam: School? = nil,
                 kit: Int = 0, rivalry: Bool = false, week: Int = 1) {
        let began = CACurrentMediaTime()
        let home = homeTeam ?? team
        // Build independent bitmaps while the scene prepares its textures.
        // Finish the whole installation before play starts, as before.
        let surface = StadiumJob {
            VenueArt.field(team,title:neutral,home:home,away:visitors ?? team,weather:condition,rivalry:rivalry)
        }
        let crowd = StadiumJob {
            StadiumArt.fans(home,visitor:neutral == nil ? nil:visitors,weather:condition)
        }
        art.prepareForPlay()
        setSidelines(home,uniform:kit)
        if let image = surface.take() {
            let field = SKTexture(image:image)
            field.filteringMode = .nearest
            grassNode.texture = field
        } else {
            grassNode.texture = art.grass
        }
        installCrowd(crowd.take())
        kickoffLight = condition == 3 ? 4:lighting
        self.condition = condition
        seasonWeek = week
        shade.alpha = 1
        illuminate(quarter:1,seconds:60,duration:60)
        weather?.removeFromParent()
        weather = nil
        if condition == 1 || condition == 2 {
            let rain = condition == 1
            let e = SKEmitterNode()
            // Rain falls vertically at 1.8...4.5 room units per 60 Hz tick.
            // Convert to the half-scale scene. Vary the depth of each shower.
            e.particleBirthRate = rain ? 185:80
            e.particleLifetime = rain ? 2.35:4
            e.particleLifetimeRange = rain ? 1.6:0
            e.particleSpeed = rain ? 94.5:80
            e.particleSpeedRange = rain ? 81:0
            e.emissionAngle = rain ? -.pi/2 : -.pi/2 - 0.16
            e.particleColor = .white
            e.particleAlpha = rain ? 0.32:0.75
            e.particleSize = CGSize(width:rain ? 0.8:1.5,height:rain ? 4:1.5)
            e.position = CGPoint(x:size.width/2,y:275)
            e.particlePositionRange = CGVector(dx:rain ? size.width:900,dy:18)
            if rain { e.advanceSimulationTime(3.2) }
            e.zPosition = 31; addChild(e); weather = e
        }
        let ms = GameDiagnostics.number((CACurrentMediaTime()-began)*1000)
        GameDiagnostics.shared.event("PREP","stadiumMs=\(ms) venue=\(team.id) weather=\(condition)")
    }

    func illuminate(quarter: Int, seconds: Int, duration: Int) {
        let light = StadiumLight(slot:kickoffLight,weather:condition,week:seasonWeek,
                                 quarter:quarter,seconds:seconds,duration:duration)
        guard currentLight != light else { return }
        shade.texture = light.texture()
        currentLight = light
    }

    func play(_ play: PassingDrill, side: Int, defense: Bool, line: Double, labels: [String], steer: Bool, context: PlayContext = PlayContext(), forcePass: Bool = false) {
        special = false
        model = play
        contest = true
        live = true
        mirroredKits = side == 1
        defending = defense
        steerEnabled = steer
        yardLine = Double(300+line*20)
        concept = play.concept
        names = labels
        cpuContext = context
        cpuRun = defense && !forcePass && Double.random(in:0..<1) >= context.passChance
        screen = .playing
        begin()
    }
    func timeoutCallout() {
        // Attach to the field at the spot of the call, so the message
        // moves with the camera and can finish across the whistle.
        let label = SKLabelNode(fontNamed:"PixelOperator8-Bold")
        label.name = "timeout"
        label.fontSize = 17; label.fontColor = .black
        label.text = "Time Out!"
        label.position = (model.ballSpot+Point(0,54)).cg
        label.xScale = leftward ? -1:1
        label.zPosition = 20
        turf.addChild(label)
        let rise = SKAction.moveBy(x:0,y:30,duration:0.78)
        let fade = SKAction.sequence([.wait(forDuration:0.42),.fadeOut(withDuration:0.36)])
        label.run(.sequence([.group([rise,fade]),.removeFromParent()]))
    }

    private var waitingForTouch = false
    func waitForRunner() { waitingForTouch = model.phase == .running }

    private func begin() {
        waitingForTouch = false
        tracePerformance()
        loggedPhase = nil; loggedTick = -15; loggedTips = 0; loggedPick = nil
        GameDiagnostics.shared.event("PLAY","contest=\(contest) defense=\(defending) left=\(leftward) steer=\(steerEnabled) " +
            "concept=\(model.concept) formation=\(model.formation) scheme=\(model.scheme) kickoff=\(model.returning) cpuRun=\(defending && cpuRun)")
        turf.childNode(withName:"timeout")?.removeFromParent()
        routeNoise = 0; routeTime = 0; lastLunge = -1
        frames = contest ? [model] : []; kickHeard = false
        taps = TouchSequence()
        finalFrame = nil
        replaying = false
        mainTouch = nil; modeTouch = nil; steerOrigin = nil
        lastTime = nil; idle = 0; elapsed = 0
        preSnap = model.phase == .ready
        endPlay = false
        drawRoutes(); pan(reset:true,delta:0); render(); traceState()
    }
    private var chasing: Bool { model.interceptor == nil ? defending : !defending }
    func switchPlayer() {
        guard chasing, !replaying, screen == .playing else { return }
        taps = TouchSequence()
        let old = model.chaser ?? model.defender ?? -9
        model.switchPlayer(now:CACurrentMediaTime())
        GameDiagnostics.shared.event("INPUT","switch tick=\(model.ticks) from=\(old) to=\(model.chaser ?? model.defender ?? -9)")
    }
    func tackle() {
        model.tackle()
        GameDiagnostics.shared.event("INPUT","tackle tick=\(model.ticks) diving=\(model.tackling) jumping=\(model.jumping)")
    }
    func replay() {
        guard endPlay && !frames.isEmpty else { return }
        tracePerformance()
        GameDiagnostics.shared.event("REPLAY","start frames=\(frames.count) ticks=\(model.ticks)")
        replayTime = 0; replayIndex = 0
        lastTime = nil
        replaying = true
    }
    func stopReplay() {
        tracePerformance()
        GameDiagnostics.shared.event("REPLAY","stop index=\(replayIndex) tick=\(model.ticks)")
        if let finalFrame = finalFrame { model = finalFrame }
        replaying = false
        pan(reset:true,delta:0); render()
    }
    private let turf = SKNode()
    private let routes = SKNode()
    private var players = [SKSpriteNode]()
    private var shadows = [SKSpriteNode]()
    private let football = SKSpriteNode()
    private let marker = SKSpriteNode()
    private let ballShadow = SKSpriteNode(color: .black.withAlphaComponent(0.4), size: CGSize(width: 9, height: 4))
    private var dots = [SKSpriteNode]()
    private var dotShadows = [SKSpriteNode]()
    private let star = SKSpriteNode()
    private let topLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let bottomLabel = SKLabelNode(fontNamed: "Menlo-Bold")
    private let topPanel = SKSpriteNode(color: FieldArt.color(0x0b2543), size: CGSize(width: 302, height: 20))
    private let bottomPanel = SKSpriteNode(color: FieldArt.color(0x0b2543), size: CGSize(width: 320, height: 17))
    private let gold = FieldArt.color(0xffd052)
    private let starYellow = FieldArt.color(0xffff00), starRed = FieldArt.color(0xff0000)
    private let highlightRed = FieldArt.color(0xff4040), highlightBlue = FieldArt.color(0x74a4ff)
    private let highlightWhite = FieldArt.color(0xffffff)
    private var zoom = 2.0
    var cameraZoom = false
    private var gestureScale = 2.0
    private var cameraOrigin = Point.zero

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .aspectFit
        backgroundColor = FieldArt.color(0x07192b)
        isUserInteractionEnabled = true
        // A hidden SKView can defer didMove until the first kickoff. Set up
        // the practice nodes before any stadium or match state is applied.
        buildField()
    }
    required init?(coder aDecoder: NSCoder) { fatalError("Use init(size:)") }

    func fit(_ available: CGSize) {
        guard available.height > 0 else { return }
        let ratio = available.width / available.height
        let bufferWidth = (540*ratio).rounded()
        let canvas = CGSize(width:max(480,(bufferWidth/2).rounded()),height:max(270,480/ratio))
        guard canvas != size else { return }
        size = canvas
        placeHUD()
        if !special { pan(reset: true, delta: 0) }
    }

    override func didMove(to view: SKView) {
        view.isMultipleTouchEnabled = true
    }

    private func buildField() {
        addChild(turf)
        func layer(_ sprite: SKSpriteNode,_ texture: SKTexture, _ y: CGFloat) {
            sprite.texture = texture; sprite.size = texture.size()
            sprite.anchorPoint = .zero
            sprite.setScale(2)
            sprite.position.y = y
            turf.addChild(sprite)
        }
        layer(grassNode,art.grass, 0)
        layer(crowdNode,art.crowd, 474)
        shade.position = CGPoint(x:1300,y:270)
        shade.zPosition = 1.1
        turf.addChild(shade)
        for i in 0...1 {
            let stand = SKSpriteNode(texture:SKTexture(image:FieldArt.graphic("goal_stand_co",i)))
            stand.texture?.filteringMode = .nearest; stand.setScale(2)
            stand.position = CGPoint(x:i==0 ? 90:2510,y:268); stand.zPosition = 11.9
            turf.addChild(stand)
            let goal = SKSpriteNode(texture:SKTexture(image:FieldArt.graphic("goal_post",2)))
            goal.texture?.filteringMode = .nearest
            goal.setScale(2); goal.zPosition = 12
            goal.position = CGPoint(x:i==0 ? 80:2489,y:281)
            let far = SKSpriteNode(texture:goal.texture); far.setScale(2)
            far.position = CGPoint(x:goal.position.x,y:goal.position.y+66)
            far.zPosition = 11.8; turf.addChild(far)
            goalposts.append(goal); turf.addChild(goal)
        }
        let ring = SKTexture(image:FieldArt.graphic("highlight"))
        ring.filteringMode = .nearest
        for n in rings {
            n.texture = ring; n.colorBlendFactor = 1
            n.zPosition = 2.8; turf.addChild(n)
        }
        callout.fontSize = 17; callout.fontColor = .black
        callout.zPosition = 18; callout.isHidden = true; turf.addChild(callout)
        for n in targets {
            n.fontSize = 12; n.zPosition = 13; n.fontColor = .black
            turf.addChild(n)
        }
        for (x, color) in [(1800, 0x0000ff), (2000, 0xffff00)] {
            let stripe = SKSpriteNode(color: FieldArt.color(color), size: CGSize(width: 2, height: 339))
            stripe.position = CGPoint(x: CGFloat(x), y: 240)
            stripe.zPosition = 1
            stripe.alpha = 0.6
            let frame: CGFloat = stripes.isEmpty ? 32:0
            let crop = VenueArt.crew.cgImage!.cropping(to:box(frame,298,32,27))!
            let chain = SKSpriteNode(texture:SKTexture(cgImage:crop))
            chain.texture?.filteringMode = .nearest
            chain.anchorPoint = CGPoint(x:0.5,y:1.0/27); chain.setScale(2)
            chain.position.y = 174
            stripe.addChild(chain)
            turf.addChild(stripe); stripes.append(stripe)
        }
        routes.zPosition = 2
        turf.addChild(routes)
        // QB, four targets, four coverage players, five blockers and five rushers.
        for _ in 0..<22 {
            let shadow = SKSpriteNode(color: .black.withAlphaComponent(0.30), size: CGSize(width: 20, height: 5))
            shadow.zPosition = 3
            turf.addChild(shadow)
            shadows.append(shadow)
            let node = SKSpriteNode()
            turf.addChild(node)
            players.append(node)
            let badge = SKSpriteNode(), outline = SKSpriteNode()
            setPose(badge,art.pose("star_s"))
            setPose(outline,art.pose("stand_highlight"))
            for n in [badge,outline] {
                n.colorBlendFactor = 1; n.color = FieldArt.color(0xffff00)
                n.isHidden = true; turf.addChild(n)
            }
            badge.zPosition = 14
            stars.append(badge); outlines.append(outline)
        }
        for _ in 0..<20 {
            let dot = SKSpriteNode()
            setPose(dot, art.pose("aim"))
            dot.zPosition = 16
            turf.addChild(dot)
            dots.append(dot)
            let ground = SKSpriteNode(color: .black.withAlphaComponent(0.55), size: CGSize(width: 3, height: 3))
            ground.zPosition = 3
            turf.addChild(ground)
            dotShadows.append(ground)
        }
        setPose(marker, art.pose("bouncespot"))
        marker.colorBlendFactor = 1
        marker.color = gold
        marker.alpha = 0.72
        marker.zPosition = 3
        setPose(star, art.pose("star_s"))
        star.colorBlendFactor = 1
        star.color = gold
        star.zPosition = 14
        football.zPosition = 15
        ballShadow.zPosition = 3
        for n in [marker, star, football, ballShadow] { turf.addChild(n) }
        for panel in [topPanel, bottomPanel] {
            panel.zPosition = 40
            panel.alpha = 0.95
            addChild(panel)
        }
        for label in [topLabel, bottomLabel] {
            label.zPosition = 41
            label.fontColor = .white
            label.verticalAlignmentMode = .center
            label.fontSize = 9
            addChild(label)
        }
        topLabel.fontSize = 10
        placeHUD()
        drawRoutes()
        pan(reset: true, delta: 0)
        render()
    }

    private func placeHUD() {
        topPanel.position = CGPoint(x: size.width / 2, y: 257)
        topLabel.position = topPanel.position
        bottomPanel.position = CGPoint(x: size.width / 2, y: 15)
        bottomLabel.position = bottomPanel.position
    }

    private func setPose(_ node: SKSpriteNode, _ pose: FieldArt.Pose, facing: Double = 1) {
        if node.texture !== pose.texture {
            // SpriteKit's size setter includes the existing transform. Reset it
            // before changing frames or the next pose is half as tall.
            node.setScale(1)
            node.texture = pose.texture
            node.size = pose.texture.size()
            node.anchorPoint = pose.pivot
        }
        let scale: CGFloat = facing < 0 ? -2:2
        if node.xScale != scale { node.xScale = scale }
        if node.yScale != 2 { node.yScale = 2 }
    }

    func start(live: Bool) {
        art.prepareForPlay()
        special = false; leftward = false
        grassNode.texture = art.grass; crowdNode.removeAllActions(); crowdNode.texture = art.crowd; crowdNode.colorBlendFactor = 0
        contest = false
        defending = false
        mirroredKits = false
        shade.alpha = 0
        grassNode.removeAllChildren(); sidelineFrames.removeAll()
        weather?.removeFromParent()
        weather = nil
        yardLine = 2000
        names = []
        self.live = live
        catches = 0
        attempts = 0
        reset()
        screen = .playing
    }

    private func reset() {
        model = PassingDrill(concept: concept, strength: strength, live: live, extended: extended)
        begin()
    }

    func pauseGame() {
        guard screen == .playing else { return }
        readyDirection = nil
        taps = TouchSequence()
        if chasing { model.control(.zero) }
        else if model.phase == .aiming || model.phase == .ready { model.cancelGesture() }
        mainTouch = nil
        modeTouch = nil
        steerOrigin = nil
        tracePerformance()
        screen = .paused
    }

    func resumeGame() {
        lastTime = nil
        screen = .playing
    }

    func home() { screen = .menu }

    private var routeLines = [SKShapeNode]()
    private func drawRoutes(reuse: Bool = false) {
        if !reuse {
            routes.removeAllChildren()
            routeLines.removeAll(keepingCapacity:true)
        }
        var slot = 0
        if model.returning { return }
        if contest && !reuse {
            let qb = model.qb.pos
            let stem = SKShapeNode(rectOf:CGSize(width:66,height:5))
            stem.fillColor = .white; stem.strokeColor = .clear; stem.position = (qb-Point(33,0)).cg
            let tip = SKShapeNode(circleOfRadius:5)
            tip.fillColor = .white; tip.strokeColor = .clear; tip.position = (qb-Point(66,0)).cg
            routes.addChild(stem); routes.addChild(tip)
        }
        for (i,route) in model.routes.enumerated() {
            var points = route.points
            // Wobble a copy in room coordinates. Catch targets and route
            // reads continue to use the unmodified receiver paths.
            if routeNoise >= 0.03 && points.count > 1 {
                let k = routeNoise, t = routeTime
                let seed = Double(i+1)*1.37, speed = 2.2+3.5*k
                for j in points.indices {
                    let n = Double(j), u = n/Double(points.count-1)
                    let amp = 7*k*(0.25+0.75*u)
                    let x = sin(t*speed+n*1.9+seed)*(0.7+0.3*sin(t*7.3+n))
                    points[j] = points[j]+Point(x,-cos(t*speed*1.27+n*2.6+seed))*amp
                }
            }
            guard points.count > 1, let first = points.first, let last = points.last else { continue }
            let path = CGMutablePath()
            path.move(to: first.cg)
            for p in points.dropFirst() { path.addLine(to: p.cg) }
            let direction = (last - points[points.count-2]).unit
            let end = last - direction * 13
            let normal = Point(-direction.y, direction.x) * 8
            path.move(to: (end + normal).cg)
            path.addLine(to: last.cg)
            path.addLine(to: (end - normal).cg)
            for back in [true, false] {
                if slot < routeLines.count {
                    routeLines[slot].path = path
                    slot += 1
                    continue
                }
                let line = SKShapeNode(path:path)
                routeLines.append(line); slot += 1
                line.strokeColor = back ? .black : (i == 4 ? FieldArt.color(0x74a4ff) : FieldArt.color(0x56d856))
                line.alpha = back ? 0.5 : 1
                line.lineJoin = .round
                line.lineCap = .round
                line.lineWidth = 5
                line.isAntialiased = false
                line.position.y = back ? -2 : 0
                line.zPosition = back ? 0 : 0.1
                routes.addChild(line)
            }
        }
    }

    private func pan(reset: Bool, delta: Double) {
        let aiming = model.phase == .ready || model.phase == .aiming
        let ball = model.ballSpot
        if let k = model.kickoff, k.received == nil {
            let lead = min(125.0,Double(model.liveTicks)*2)
            followKick(max(260,k.ball.x-lead))
            return
        }
        // Only an aiming camera with zoom enabled uses receiver distances.
        // Keep the original order and distances, without allocating an array.
        let needsRange = aiming && (!contest || cameraZoom)
        let farthest = needsRange ? model.receivers.lazy.map { ($0.pos - self.model.qb.pos).length }.max() ?? 300:300
        if contest {
            let full = 540 / Double(size.height)
            let scale = FieldCamera.zoom(zoom/full,enabled:cameraZoom,aiming:aiming,
                                         furthest:farthest,seconds:delta,reset:reset)
            zoom = full*scale
            let span = Double(size.width)*zoom
            let origin = FieldCamera.origin(cameraOrigin.x,focus:ball.x,span:span,seconds:delta,reset:reset)
            let center = aiming ? 240 : 240+(ball.y-240)*0.5
            let gain = reset ? 1 : 1-pow(0.95,max(0,delta)*60)
            let y = cameraOrigin.y+(center-270*scale-cameraOrigin.y)*gain
            cameraOrigin = Point(origin,max(0,min(540*(1-scale),y)))
            positionCamera()
            return
        }
        let aimZoom = min(2, max(1.6, 3.2 - 360 / max(1, farthest)))
        let ideal = aiming ? aimZoom : 1.2
        if reset { zoom = 2 }
        else { zoom += (ideal - zoom) * (1 - pow(0.98, delta * 60)) }
        let w = Double(size.width) * zoom, h = Double(size.height) * zoom
        let requested = Point((aiming ? model.scrimmage:ball.x) - w * (aiming ? 0.4 : 0.5), (aiming ? 260 : ball.y) - h / 2)
        let gain = reset ? 1 : 1 - pow(0.97, delta * 60)
        let p = cameraOrigin + (requested - cameraOrigin) * gain
        cameraOrigin = Point(max(0, min(2600 - w, p.x)), max(0, min(540 - h, p.y)))
        positionCamera()
    }
    private func positionCamera() {
        turf.xScale = (leftward ? -1:1)/zoom
        turf.yScale = 1/zoom
        turf.position = (cameraOrigin * (-1 / zoom)).cg
        if leftward { turf.position.x = size.width + cameraOrigin.x/zoom }
        turf.position.x += crowdOffset.x
        turf.position.y -= crowdOffset.y
        // Printed numbers and wordmarks stay readable when the drive flips.
        grassNode.xScale = leftward ? -2:2
        grassNode.position.x = leftward ? 2600:0
    }
    private func input(_ touch: UITouch) -> Point {
        let v = touch.location(in:self)
        let origin = leftward ? Point(size.width,0) : .zero
        return origin+SkillMove.fieldInput(Point(v),leftward:leftward)
    }

    #if targetEnvironment(simulator)
    func checkKickoffField() {
        precondition(special && screen == .menu && grassNode.texture?.filteringMode == .nearest)
        precondition(topPanel.isHidden && bottomPanel.isHidden && routes.isHidden)
        precondition(players.count == 22 && players.allSatisfy { $0.isHidden })
    }

    func exerciseCrowd() {
        precondition(screen == .playing && preSnap && pulseFrame != nil)
        let nodes = routes.children.map(ObjectIdentifier.init)
        lastTime = nil
        for tick in 0...1920 {
            autoreleasepool { update(1+Double(tick)/60) }
        }
        for i in 1...8194 {
            autoreleasepool { update(33+3*Double(i)/8194) }
        }
        precondition(lastTime! > 35.98 && routes.children.map(ObjectIdentifier.init) == nodes)
        precondition(preSnap && !endPlay && model.ticks == 0)
        lastTime = nil
    }
    #endif
    override func update(_ currentTime: TimeInterval) {
        guard screen == .playing else { return }
        let raw = currentTime - (lastTime ?? currentTime)
        // Keep the last admitted timestamp. A callback burst cannot advance
        // physics twice or force thousands of path rebuilds per second.
        guard !updating, lastTime == nil || raw >= 1.0/144 else {
            coalesced += 1
            return
        }
        updating = true
        defer { updating = false }
        let dt = max(0,min(raw,0.12))
        traceFrame(raw,applied:dt)
        lastTime = currentTime
        if waitingForTouch { return }
        if replaying {
            replayTime += dt * 0.78
            guard let last = frames.last, replayTime*60 < Double(last.ticks)+40 else { stopReplay(); return }
            // Look up by simulation time, including frames recorded after a slow display refresh.
            while replayIndex+1 < frames.count && Double(frames[replayIndex+1].ticks) <= replayTime*60 {
                replayIndex += 1
            }
            model = frames[replayIndex]
            pan(reset:replayIndex == 0,delta:dt*0.78); render()
            return
        }
        if let pulseFrame {
            let pulse = pulseFrame(dt,model)
            model.crowdStrength = pulse.strength
            if !defending && model.phase == .ready && (routeNoise >= 0.03 || pulse.wobble >= 0.03) {
                if currentTime-routeTime >= 1.0/65 || pulse.wobble < 0.03 {
                    routeNoise = pulse.wobble; routeTime = currentTime
                    drawRoutes(reuse:true)
                }
            }
        }
        if model.phase == .dead || model.phase == .ready {
            if timeScale > 0 { idle += dt }
            if contest && (model.phase == .ready || idle < 2.5 || model.result == .touchdown || model.pickSix) {
                pan(reset:false,delta:dt)
                if model.phase == .ready && readyDirection == leftward {
                    pulseLineup()
                } else { render() }
            }
            return
        }
        let snapped = contest && preSnap
        if snapped {
            preSnap = false
            if !model.returning { Audio.shared.college.snap(model) }
        }
        let oldCarrier = model.carrier, wasLoose = model.phase == .loose
        let wasPicked = model.interceptor != nil
        let wrapped = model.wrap != nil, cut = model.cutTick == model.ticks
        model.advance(dt * timeScale)
        if contest && Audio.shared.college.live {
            if (!wasPicked && model.interceptor != nil) ||
                ((snapped || oldCarrier == nil) && model.carrier != nil) {
                Audio.shared.college.possession(model)
            }
            if !wasLoose && model.phase == .loose { Audio.shared.college.looseBall() }
            if timeScale > 0 {
                Audio.shared.college.movement(model,escaped:wrapped && model.wrap == nil,cut:cut)
            }
        }
        traceState()
        if model.diveLaunch != lastLunge {
            lastLunge = model.diveLaunch
            GameDiagnostics.shared.event("LUNGE","tick=\(model.ticks) launch=\(lastLunge) ball=\(model.ballSpot.debugPair)")
            Audio.shared.cue("lunge",0.47)
        }
        if contest && !wasPicked && model.interceptor != nil {
            // A held stick, throwing finger or jump tap must never count
            // as the first cut or dive after ownership changes.
            mainTouch = nil; modeTouch = nil; steerOrigin = nil
            taps = TouchSequence()
            Audio.shared.cue("audience_dis",0.32)
        }
        if contest {
            if let k = model.kickoff, !kickHeard, model.ticks >= k.contact {
                Audio.shared.cue("kick",0.8); kickHeard = true
            }
            if model.phase == .dead || (frames.last?.ticks ?? -2) + 2 <= model.ticks { frames.append(model) }
            if elapsed != model.clockSeconds { elapsed = model.clockSeconds }
            if model.phase == .dead { finalFrame = model; endPlay = true }
        }
        if model.phase == .dead {
            tracePerformance()
            attempts += 1
            if let i = model.carrier, i >= 0 { catches += 1 }
            mainTouch = nil
            modeTouch = nil
            steerOrigin = nil
            idle = 0
        }
        pan(reset: false, delta: dt*timeScale)
        render()
    }

    private func showPlayer(_ index: Int, _ p: Point, _ key: String, frame: Int = 0,
                            facing: Double = 1, away: Bool = false) {
        let n = players[index]
        if n.isHidden { n.isHidden = false }
        setPose(n, art.pose(key, frame: frame, away: away != mirroredKits), facing: facing)
        if n.position != p.cg { n.position = p.cg }
        if n.zRotation != 0 { n.zRotation = 0 }
        let depth = 10 - CGFloat(p.y / 100)
        if n.zPosition != depth { n.zPosition = depth }
        let shadow = shadows[index]
        if shadow.position != p.cg { shadow.position = p.cg }
        if shadow.isHidden { shadow.isHidden = false }
        if key.hasPrefix("dive") || key.hasPrefix("falling") {
            if shadow.texture !== n.texture {
                shadow.setScale(1); shadow.texture = n.texture
                shadow.size = n.size; shadow.anchorPoint = n.anchorPoint
                shadow.color = .black; shadow.colorBlendFactor = 1
                shadow.alpha = 0.2; shadow.yScale = -0.6
            }
            shadow.xScale = n.xScale
        } else if shadow.texture != nil {
            shadow.texture = nil; shadow.setScale(1); shadow.size = CGSize(width:20,height:5)
            shadow.anchorPoint = CGPoint(x:0.5,y:0.5); shadow.alpha = 0.3
        }
    }

    private var recoveryTicks: Int {
        if replaying { return max(0,Int(replayTime*60)-model.ticks) }
        return Int(min(3,idle)*60)
    }
    private func showTackler(_ index: Int, _ runner: Runner, age: Int, away: Bool = true, bulky: Bool = false) {
        guard let hit = model.impact else {
            showFall(index,runner.pos,age:age,ball:false,facing:runner.facing,away:away)
            return
        }
        let p = runner.pos+hit.offset(age), direction = hit.facing(runner.facing)
        let fromLaunch = age+hit.launchAge
        if fromLaunch < 43 {
            showPlayer(index,p,bulky ? "dive_bulky":"dive",frame:hit.frame(age),facing:direction,away:away)
        } else {
            showFall(index,p,age:fromLaunch-3,ball:false,facing:direction,away:away)
        }
    }
    private func showFallenCarrier(_ index: Int, _ runner: Runner, age: Int, away: Bool) {
        let shift = model.impact?.offset(age) ?? .zero
        let facing = model.impact?.facing(runner.facing) ?? runner.facing
        showFall(index,runner.pos+shift,age:age,ball:model.spill == nil,facing:facing,away:away)
    }
    private var alternateBall: Bool { art.ballIndex == 1 || art.ballIndex == 4 }
    private func showFall(_ i: Int, _ p: Point, age: Int, ball: Bool, facing: Double, away: Bool = true) {
        let base = age < 40 ? "falling":(age < 70 ? "getup":"stand")
        let key = base + (ball ? (age < 40 && alternateBall ? "_ball2":"_ball"):"")
        let frame = age < 40 ? max(0,age)/20:(age < 70 ? (age-40)/15:0)
        showPlayer(i,p,key,frame:frame,facing:facing,away:away)
    }
    private func showCarrier(_ index: Int, _ runner: Runner, down: Bool, age: Int, away: Bool = false) {
        let t = model.ticks, afterCatch = t-model.caughtAt
        let pos = runner.pos, facing = runner.facing
        if model.tookKnee {
            showPlayer(index,pos,"kneel",facing:facing,away:away)
        } else if model.result == .touchdown || model.pickSix {
            // Visual follow-through only. Keep the spot, scoring distance
            // and replay model at the crossing while the runner slows down.
            let direction = model.pickSix ? -1.0:1.0
            let u = min(1,Double(age)/46)
            let travel = 84*u*(2-u)*direction
            let end = Point(min(2440,max(160,pos.x+travel)),pos.y)
            let moving = age < 46 && !model.diving
            let pose = moving ? "run_ball":"celebrate"
            let frame = moving ? runner.runFrame+age/6:max(0,age-46)/30
            showPlayer(index,end,pose,frame:frame,facing:direction,away:away)
        } else if down && (model.returnTackler != nil || model.tackler != nil || model.spill != nil || model.result == .sack) {
            showFallenCarrier(index,runner,age:age,away:away)
        } else if model.diving || (down && !model.outOfBounds) {
            if down && age >= 21 {
                showPlayer(index,pos,age < 51 ? "getup_ball":"stand_ball",frame:min(1,(age-21)/15),facing:facing,away:away)
            } else {
                showPlayer(index,pos,alternateBall ? "dive_ball2":"dive_ball",frame:down ? 2:model.diveFrame,facing:facing,away:away)
            }
        } else if let contact = model.wrap {
            showPlayer(index,pos,"wrestle",frame:contact.age/15,facing:facing,away:away)
        } else if model.stutter > 0 {
            let frame = (SkillMove.stutterTicks-model.stutter)*8/60
            showPlayer(index,pos,"jockey",frame:min(3,frame),facing:facing,away:away)
        } else if model.truck > 0 || t-model.truckAt < 15 {
            let a = model.truck > 0 ? 20-model.truck:20+t-model.truckAt
            showPlayer(index,pos,"stiffarm",frame:min(5,a*8/60),facing:facing,away:away)
        } else if model.carryPose == .catchHigh {
            showPlayer(index,pos,"jump_catch_ball",frame:min(4,2+afterCatch*8/60),facing:facing,away:away)
        } else {
            let still = model.phase == .dead
            showPlayer(index,pos,still ? "stand_ball":"run_ball",frame:runner.runFrame,facing:facing,away:away)
        }
    }

    private func showKickoff(_ k: Kickoff) {
        let t = model.ticks-k.contact
        let dead = model.phase == .dead, caught = k.received != nil
        for node in dots where !node.isHidden { node.isHidden = true }
        for node in dotShadows where !node.isHidden { node.isHidden = true }
        let runner = model.receivers[4]
        if caught { showCarrier(0,runner,down:dead && model.result == .keeper && !model.outOfBounds,age:recoveryTicks) }
        else { showPlayer(0,runner.pos,runner.velocity.length < 0.12 ? "stand":"run",frame:runner.runFrame,facing:runner.facing) }
        func draw(_ index: Int, _ body: Runner, paired: Bool, down: Int, away: Bool) {
            if down > 0 {
                showFall(index,body.pos,age:min(39,100-down)+max(0,31-down),ball:false,facing:body.facing,away:away)
                return
            }
            let pose = t <= 0 ? "stand":(paired ? "wrestle":"run")
            showPlayer(index,body.pos,pose,frame:paired ? model.ticks/15:body.runFrame,facing:body.facing,away:away)
        }
        for i in k.blockers.indices {
            draw(1+i,k.blockers[i],paired:k.partner[i] >= 0,down:k.down[i],away:false)
        }
        for j in model.coverage.indices {
            let defender = model.coverage[j]
            if j == 10 && t < 15 {
                let pose = t < -18 ? "stand":(t < 0 ? "kick1":"kick2")
                showPlayer(21,defender.pos,pose,frame:max(0,t+18)/5,facing:defender.facing,away:true)
            } else {
                draw(11+j,defender,paired:k.partner.contains(j),down:model.motion[j].down,away:true)
            }
        }
        if !dead && !replaying {
            if caught { ring(0,runner.pos,highlightRed,48.8,0.65) }
            else { ring(0,runner.pos,highlightWhite,32,0.68) }
        }
        if dead, let i = model.tackler, i < 10 {
            let r = model.coverage[i]
            showTackler(11+i,r,age:recoveryTicks)
        }
        star.isHidden = dead || replaying || model.returnStars > 0
        star.position = (runner.pos+Point(0,40)).cg
        if !dead && !replaying {
            let alpha = CGFloat((sin(Double(model.ticks)/12)+1)/2)
            for i in players.indices {
                let receiving = i < 11
                guard receiving ? i < model.returnStars:i-11 < model.coverageStars else { continue }
                let p = players[i].position
                stars[i].position = CGPoint(x:p.x,y:p.y+39)
                stars[i].color = receiving ? starYellow:starRed
                stars[i].alpha = i == 0 && caught ? 1:alpha
                stars[i].isHidden = false
            }
        }
        marker.isHidden = t <= 0 || caught || dead || replaying
        marker.position = (model.landing-Point(16,0)).cg
        football.isHidden = caught; ballShadow.isHidden = caught
        setPose(football,art.pose(art.ballKey,frame:max(0,t)/4))
        football.position = (k.ball+Point(0,max(1,k.height))).cg
        football.zRotation = CGFloat(max(0,t))*0.22
        ballShadow.position = k.ball.cg
    }

    // begin() installs every lineup. While it waits for the snap the camera
    // and route wobble run above, and only these highlights change on the
    // players. Inputs, resumes, replays and new lineups keep the full render.
    private func pulseLineup() {
        let pulse = CGFloat(0.68+0.32*cos(idle*6))
        for node in stars where !node.isHidden { node.alpha = pulse }
        for node in outlines where !node.isHidden { node.alpha = pulse }
    }
    private func render() {
        guard players.count == 22 else { return }
        let ready = model.phase == .ready, air = model.phase == .inFlight
        readyDirection = ready && contest && !replaying && model.kickoff == nil ? leftward:nil
        let aiming = model.phase == .aiming, dead = model.phase == .dead
        let t = model.ticks
        let homeScored = model.pickSix ? !mirroredKits:mirroredKits
        updateSidelines(celebrating:dead && homeScored && (model.pickSix || model.result == .touchdown))
        for node in stars where !node.isHidden { node.isHidden = true }
        for node in outlines where !node.isHidden { node.isHidden = true }
        callout.isHidden = true
        routes.isHidden = !ready || defending || replaying
        for n in [topLabel,bottomLabel] { n.isHidden = contest }
        for panel in [topPanel,bottomPanel] { panel.isHidden = contest }
        for i in stripes.indices {
            stripes[i].position.x = i == 0 ? model.scrimmage : yardLine
            stripes[i].isHidden = replaying || model.returning || model.interceptor != nil || (i == 1 && yardLine >= 2300)
        }
        for n in rings where !n.isHidden { n.isHidden = true }
        for i in targets.indices {
            targets[i].isHidden = defending || !ready || !contest || !names.indices.contains(i) || names[i].isEmpty
            let scale: CGFloat = leftward ? -1:1
            if targets[i].xScale != scale { targets[i].xScale = scale }
            let align: SKLabelHorizontalAlignmentMode = leftward ? .left:.right
            if targets[i].horizontalAlignmentMode != align { targets[i].horizontalAlignmentMode = align }
            targets[i].showText(names.indices.contains(i) ? names[i] : "")
            targets[i].position = (model.receivers[i].pos + Point(-15,13)).cg
        }
        if let k = model.kickoff { showKickoff(k); return }
        for i in [18,19,20,21] { players[i].isHidden = true; shadows[i].isHidden = true }
        let qb = model.qb.pos
        let mesh = model.phase == .exchange
        let exchangeAge = t-model.exchangeAt
        let settle = dead ? recoveryTicks:0
        let down = (dead && model.result != .touchdown && !model.outOfBounds && model.result != .touchback)
        let spilled = model.spill != nil
        let fallAge = spilled ? t-model.spillAt+settle:settle
        let visibleArt = !replaying
        let highlight = ready && contest && visibleArt && !defending
        let pick = model.interceptionSpot != nil
        if pick && !dead && visibleArt {
            if let k = model.chaser { ring(0,model.pursuer(k).pos,highlightRed,48.8,0.65) }
            else { ring(0,model.ballSpot,highlightRed,48.8,0.65) }
        } else if defending && visibleArt && !dead {
            for i in model.coverage.indices where model.motion[i].down == 0 {
                let selected = ready ? i == 2:model.defender == i
                ring(i,model.coverage[i].pos,selected ? highlightRed:highlightBlue,selected ? 48.8:44,selected ? 0.65:0.32)
            }
        }
        if highlight && !defending { ring(7,model.receivers[4].pos,highlightBlue,44,1) }
        if contest && !air && !dead && !spilled && visibleArt && (!pick || model.chaser != nil) {
            ring(defending ? 7:6,model.ballSpot,highlightWhite,32,0.68)
        }
        // All eleven original offensive players can make the stop, including
        // a lineman after the pocket dissolves. Keep the original uniform.
        func showChase(_ k: Int,_ index: Int) {
            let r = model.pursuer(k), motion = model.chaseMotion[k]
            let bulky = k >= 6 ? "_bulky":""
            if dead && model.returnTackler == k {
                showTackler(index,r,age:settle,away:false,bulky:k >= 6)
            } else if motion.down > 0 {
                showFall(index,r.pos,age:70-motion.down+settle,ball:false,facing:r.facing,away:false)
            } else if motion.dive > 0 {
                showPlayer(index,r.pos,"dive"+bulky,frame:min(2,(23-motion.dive)*8/60),facing:r.facing)
            } else if model.escorts.values.contains(k) && !dead {
                showPlayer(index,r.pos,"wrestle"+bulky,frame:t/15,facing:r.facing)
            } else {
                let key = dead || r.velocity.length < 0.13 ? "stand":"run"
                showPlayer(index,r.pos,key+bulky,frame:r.runFrame,facing:r.facing)
            }
        }
        if pick { showChase(0,0) }
        else if model.carrier == -1 {
            showCarrier(0,model.qb,down:down || spilled,age:fallAge)
        } else if ready {
            showPlayer(0,qb,"stand_ball")
        } else if mesh || exchangeAge < 23 {
            showPlayer(0,qb,"handoff",frame:mesh ? 0:1)
        } else if aiming {
            // The aim strip indexes the selected ball, not elapsed time.
            let set = model.passerSet
            showPlayer(0,qb,set ? "qb_aim":"qb_walk",frame:set ? art.ballIndex : t/10)
        } else if model.result == .sack {
            showFallenCarrier(0,model.qb,age:settle,away:false)
        } else if spilled {
            showPlayer(0,qb,"run",frame:model.qb.runFrame,facing:model.qb.facing)
        } else {
            showPlayer(0,qb,model.flight != nil && t-model.releasedAt < 14 ? "qb_throw":"stand")
        }
        for (i,r) in model.receivers.enumerated() {
            let n = i == 4 ? 19:i+1
            if pick { showChase(i+1,n) }
            else if model.pickup.contains(i) && !spilled {
                showPlayer(n,r.pos,"wrestle",frame:t/15)
            } else if model.carrier == i {
                showCarrier(n,r,down:down || spilled,age:fallAge)
            } else if air && model.leaping(i), let f = model.flight {
                showPlayer(n,r.pos,"jump_catch",frame:f.height > 34 ? 0:1,facing:r.facing)
            } else {
                let pose = ready || r.velocity.length < 0.13 || dead ? "stand":"run"
                showPlayer(n,r.pos,pose,frame:r.runFrame,facing:r.facing)
            }
        }
        for i in 5...8 {
            players[i].isHidden = true
            shadows[i].isHidden = true
        }
        for (i,db) in model.coverage.enumerated() {
            let n = i == 6 ? 18:(i>=4 ? i+16:5+i)
            let motion = model.motion[i]
            if pick && i == model.interceptor {
                showCarrier(n,db,down:down && !model.pickSix,age:settle,away:true)
            } else if (model.wrap?.slot == i || model.blocked(i) || (model.escorts[i] != nil && !dead)) && !spilled {
                showPlayer(n,db.pos,"wrestle",frame:t/15,facing:-1,away:true)
            } else if (dead || spilled) && i == model.tackler {
                showTackler(n,db,age:fallAge)
            } else if motion.down > 0 {
                let remaining = motion.down-settle
                if motion.missedDive && remaining > 30 {
                    showPlayer(n,db.pos,"dive",frame:2,facing:db.facing,away:true)
                } else {
                    showFall(n,db.pos,age:70-remaining,ball:false,facing:db.facing)
                }
            } else if motion.dive > 0 {
                showPlayer(n,db.pos,"dive",frame:min(2,(23-motion.dive)*8/60),facing:db.facing,away:true)
            } else if motion.jump > 0 {
                showPlayer(n,db.pos,"jump",frame:min(2,(23-motion.jump)*8/60),facing:db.facing,away:true)
            } else {
                let backpedal = aiming && i < 2 && i != model.defender
                let look = ready || dead || db.velocity.length < 0.1 ? "stand":(backpedal ? "jockey":"run")
                showPlayer(n,db.pos,look,frame:db.runFrame,facing:ready || backpedal ? -1:db.facing,away:true)
            }
        }
        if contest {
            for (i,pair) in model.front.enumerated() {
                let frame = (t/15+i)%2
                if pick { showChase(i+6,9+i) }
                else if pair.beaten {
                    showFall(9+i,pair.blocker.pos,age:t-pair.release+settle,ball:false,facing:1,away:false)
                } else {
                    let key = ready ? "lineman":(pair.free ? (dead ? "stand_bulky":"run_bulky"):"wrestle_bulky")
                    showPlayer(9+i,pair.blocker.pos,key,frame:ready ? 1:(pair.free ? pair.blocker.runFrame:frame),facing:pair.blocker.facing)
                }
                let r = pair.rusher
                if (model.escorts[i+7] != nil || model.wrap?.slot == i+7) && !dead {
                    showPlayer(14+i,r.pos,"wrestle_bulky",frame:frame,facing:r.facing,away:true)
                } else if model.tackler == i+7 && (dead || spilled) {
                    showFall(14+i,r.pos,age:fallAge,ball:false,facing:r.facing)
                } else {
                    let key = ready ? "lineman":(pair.free ? (dead ? "stand_bulky":"run_bulky"):"wrestle_bulky")
                    showPlayer(14+i,r.pos,key,frame:ready ? 1:(pair.free ? r.runFrame:frame),facing:r.facing,away:true)
                }
            }
            let blocking = model.pickup.contains(5)
            let centerPose = blocking ? "wrestle_bulky":(model.centerBlock.velocity.length > 0.1 && !dead ? "run_bulky":"stand_bulky")
            if pick { showChase(10,13) }
            else { showPlayer(13,model.centerBlock.pos,ready ? "lineman":centerPose,frame:ready ? 1:(blocking ? t/15:model.centerBlock.runFrame)) }
        } else {
            for i in 0..<5 {
                let p = Point(model.scrimmage-12,240+14*Double(i-2))
                showPlayer(9+i,p,ready ? "stand":"wrestle",frame:t/15)
                if live {
                    let rush = aiming && (i == 0 || i == 4) ? max(0,Double(t-model.pressure+110))/110:0
                    let at = p+Point(24,0)
                    showPlayer(14+i,at+(qb-at)*rush,ready ? "stand":(rush > 0 ? "run":"wrestle"),frame:t/15,facing:-1,away:true)
                } else { players[14+i].isHidden = true; shadows[14+i].isHidden = true }
            }
        }
        if highlight || (contest && !dead && visibleArt && !pick) {
            let pulse = CGFloat(0.68+0.32*cos(idle*6))
            for i in players.indices where !players[i].isHidden {
                let p = players[i]
                if highlight {
                    let n = outlines[i]
                    n.position = p.position; n.xScale = p.xScale; n.zPosition = p.zPosition-0.01
                    n.isHidden = false
                    n.alpha = pulse
                }
                let offense = i < 5 || (9...13).contains(i) || i == 19
                stars[i].color = offense == defending ? highlightRed:starYellow
                stars[i].position = CGPoint(x:p.position.x,y:p.position.y+39)
                stars[i].alpha = ready ? pulse:0.92
                stars[i].isHidden = (9...17).contains(i) || (!ready && i == 0 && model.carrier != -1)
            }
        }
        star.position = (model.ballSpot + Point(0,41)).cg
        star.isHidden = air || dead || contest
        if !replaying && !dead {
            let sinceCatch = t-model.caughtAt, sinceTruck = t-model.truckAt
            let age = spilled ? t-model.spillAt:min(sinceTruck,sinceCatch)
            if age < 34 && !pick && turf.childNode(withName:"timeout") == nil {
                callout.isHidden = false
                callout.alpha = CGFloat(min(1,Double(34-age)/18))
                callout.showText(spilled ? "Fumble!" : (sinceTruck < sinceCatch ? "TRUCKED!":"Caught!"))
                // Leave room for the elevated ball and the star over it.
                let high = !spilled && sinceCatch <= sinceTruck && model.catchHigh
                callout.position = (model.ballSpot+Point(0,(high ? 79:47)+Double(age)*0.65)).cg
                callout.xScale = leftward ? -1:1
            }
        }
        for i in dots.indices {
            let visible = aiming && !defending && !replaying && i < model.dots.count
            if dots[i].isHidden == visible { dots[i].isHidden = !visible }
            if dotShadows[i].isHidden == visible { dotShadows[i].isHidden = !visible }
            if visible {
                let f = model.dots[i]
                dotShadows[i].position = (qb + f.ground).cg
                dots[i].position = (qb + f.ground + Point(0, f.height)).cg
            }
        }
        marker.isHidden = !air || replaying || defending
        marker.position = (model.landing - Point(16, 0)).cg
        let visibleBall = model.spill ?? (dead ? model.deadPass(at:settle):model.flight)
        let showBall = spilled || (visibleBall != nil && model.carrier == nil)
        football.isHidden = !showBall
        ballShadow.isHidden = !showBall
        if showBall, let f = visibleBall {
            setPose(football, art.pose(art.ballKey, frame: f.tick / 3))
            football.position = (f.ground + Point(0, max(0, f.height))).cg
            ballShadow.position = f.ground.cg
            football.zRotation = CGFloat(atan2(f.heading.y * f.speed + f.vertical, f.heading.x * f.speed))
            if dead && !spilled { football.zRotation += CGFloat(f.tick)*0.23 }
        }
        if contest {
            // Keep the default passing lane clear of the UIKit pause button.
            topPanel.isHidden = !aiming || defending || replaying || (model.mode == .normal && model.pull?.keeper != true)
            topLabel.isHidden = topPanel.isHidden
            topLabel.showText(model.pull?.keeper == true ? "QB RUN" : model.mode.rawValue)
            return
        }
        let label = PassingDrill.playNames[concept].uppercased()
        let pass = model.mode.rawValue
        let tally = "\(catches)/\(attempts)"
        topLabel.showText("\(label)    •    \(pass)    •    REC  \(tally)")
        let tint: UIColor = model.result == nil ? .white:gold
        if bottomLabel.fontColor != tint { bottomLabel.fontColor = tint }
        if let result = model.result {
            let yards = model.carrier != nil ? "  \(model.gained) YD" : ""
            bottomLabel.showText(result.rawValue + yards + "    •    TAP TO REPEAT")
        } else if ready {
            bottomLabel.showText("PULL LEFT TO SNAP    •    LIFT TO THROW")
        } else if aiming {
            if model.pull?.keeper == true {
                bottomLabel.showText("RELEASE FOR QB RUN")
            } else {
                let strength = Int(min(100, model.pull?.vector.length ?? 0))
                let next = model.mode.cycled(extended: extended).rawValue
                bottomLabel.showText("\(strength)%    •    TAP 2ND FINGER FOR \(next)")
            }
        } else if air {
            bottomLabel.showText("PASS IN FLIGHT")
        } else {
            bottomLabel.showText("DRAG TO RUN")
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard screen == .playing else { return }
        waitingForTouch = false
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            if replaying || (contest && model.phase == .dead) || (model.returning && model.phase == .inFlight) { return }
            if chasing {
                gestureScale = zoom
                let spot = input(touch)*gestureScale
                let viewPoint = Point(touch.location(in:view))
                if model.phase != .ready && taps.paired(touch.timestamp,at:viewPoint) { tackle() }
                if mainTouch != nil { continue }
                if model.phase == .ready {
                    let field = Point(touch.location(in:turf))
                    let positions = model.coverage
                    let i = positions.indices.min { (positions[$0].pos-field).length < (positions[$1].pos-field).length } ?? 0
                    guard (positions[i].pos-field).length < 38 else { continue }
                    model.select(i)
                    model.startCPU(run:cpuRun,context:cpuContext)
                    _ = taps.paired(touch.timestamp,at:viewPoint)
                }
                floated = false
                trackTouch(touch); steerOrigin = spot
                continue
            }
            if model.phase == .dead {
                guard idle > 0.18 else { continue }
                reset()
            }
            if mainTouch == nil {
                let spot = input(touch)
                if contest && model.phase == .ready && (Point(touch.location(in:turf)) - model.receivers[4].pos).length < 34 {
                    model.giveBall()
                }
                if model.phase == .running {
                    gestureScale = zoom
                    runnerStart = spot*gestureScale; runnerTime = touch.timestamp
                    startingHeading = model.drive
                    travel = 0; floated = false
                    trackTouch(touch)
                    steerOrigin = runnerStart
                } else if model.phase == .ready {
                    trackTouch(touch)
                    model.touchDown(spot)
                }
            } else if modeTouch == nil && model.phase != .running {
                modeTouch = touch
            }
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard screen == .playing, let touch = mainTouch, touches.contains(touch) else { return }
        let point = input(touch)
        if let origin = steerOrigin {
            let room = point*gestureScale
            let offset = room-origin
            if !chasing { travel = max(travel,(room-runnerStart).length) }
            if offset.length > SkillMove.stickRadius {
                floated = true
                steerOrigin = room-offset.unit*SkillMove.stickRadius
            }
            if chasing { model.control(offset,floated:floated) }
            else if steerEnabled || !contest { model.steer(offset) }
        } else {
            model.drag(point)
            render()
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard screen == .playing else { return }
        if let secondary = modeTouch, touches.contains(secondary) {
            modeTouch = nil
            if let primary = mainTouch, !touches.contains(primary) {
                model.secondFinger()
                GameDiagnostics.shared.event("INPUT","passMode=\(model.mode) tick=\(model.ticks)")
            }
        }
        if let touch = mainTouch, touches.contains(touch) {
            let action = chasing ? "defense":(steerOrigin == nil ? "pass":"runner")
            let delta = input(touch)-inputStart
            let duration = touch.timestamp-inputBegan
            if chasing {
                if let origin = steerOrigin {
                    let offset = input(touch)*gestureScale-origin
                    model.releaseControl(offset,floated:floated || offset.length > SkillMove.stickRadius)
                    GameDiagnostics.shared.event("STICK","offset=\(offset.debugPair) floated=\(floated) coastTicks=\(model.coast)")
                }
            }
            else if steerOrigin == nil { model.lift(input(touch)) }
            else if contest {
                let flick = input(touch)*gestureScale-runnerStart
                let seconds = touch.timestamp-runnerTime
                let cut = SkillMove.flick(flick.length,seconds,steering:steerEnabled)
                GameDiagnostics.shared.event("STICK","flick=\(flick.debugPair) travel=\(GameDiagnostics.number(travel)) qualifies=\(cut)")
                if cut {
                    model.moveRunner(flick,restore:startingHeading)
                } else if steerEnabled && seconds < 0.16 {
                    if max(travel,flick.length) >= 12 {
                        model.moveRunner(.zero,restore:startingHeading)
                    } else if taps.paired(touch.timestamp) { model.moveRunner(Point(model.interceptor == nil ? 1:-1,0)) }
                }
            }
            // A kneel can end the play synchronously on finger-up. There
            // will be no running update to finish the replay or whistle.
            if contest && model.phase == .dead && !endPlay {
                finalFrame = model; frames.append(model); endPlay = true
                traceState(); tracePerformance()
            }
            GameDiagnostics.shared.event("INPUT","release=\(action) durationMs=\(GameDiagnostics.number(duration*1000)) " +
                "relative=\(delta.debugPair) mode=\(model.mode) \(model.diagnosticState)")
            if model.phase == .inFlight { GameDiagnostics.shared.event("PASS","landing=\(model.landing.debugPair)") }
            mainTouch = nil
            modeTouch = nil
            steerOrigin = nil
        }
        render()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let secondary = modeTouch, touches.contains(secondary) { modeTouch = nil }
        guard let touch = mainTouch, touches.contains(touch) else { return }
        GameDiagnostics.shared.event("INPUT","cancel tick=\(model.ticks) phase=\(model.phase)")
        mainTouch = nil
        modeTouch = nil
        steerOrigin = nil
        taps = TouchSequence()
        if chasing { model.control(.zero) } else { model.cancelGesture() }
        render()
    }
    private func ring(_ i: Int,_ pos: Point,_ color: UIColor,_ w: CGFloat,_ opacity: CGFloat) {
        let n = rings[i]
        n.isHidden = false; n.color = color
        n.size = CGSize(width:w,height:w); n.alpha = opacity; n.position = pos.cg
    }

    private func installCrowd(_ images: [UIImage]) {
        let frames = images.map { image -> SKTexture in
            let texture = SKTexture(image:image)
            texture.filteringMode = .nearest
            return texture
        }
        SKTexture.preload(frames) {}
        crowdNode.removeAllActions()
        crowdNode.texture = frames[0]
        crowdNode.colorBlendFactor = 0 // Lighting already includes the stands.
        crowdNode.run(.repeatForever(.animate(with:frames,timePerFrame:0.34,resize:false,restore:false)))
    }
    // GameMaker draws the field at room y=66, scaled by two. The bench
    // and spirit squads use their own origins and the home uniform palette.
    private static let benches = ArtworkCache(megabytes:2)
    private func setSidelines(_ team: School, uniform: Int) {
        grassNode.removeAllChildren()
        sidelineFrames.removeAll(); sidelinePhase = -1
        let k = team.kits[bound(uniform,0,team.kits.count-1)]
        let shirt = k.count >= 9 ? k[3]:team.color
        let colors = [
            0xff0000:k[0], 0x9e9e9e:k.count >= 9 ? k[1]:0xffffff,
            0x800000:k[2], 0x8080ff:shirt, 0xff00ff:k.count >= 9 ? k[5]:0xffffff,
            0x000080:0xe6e6e6, 0xffff00:0x1a1a1a, 0xdf7126:(shirt>>1 & 0x7f7f7f)+(shirt>>2 & 0x3f3f3f),
            0x00ff00:k.count >= 9 ? k[7]:team.trim, 0x008000:k.count >= 9 ? k[8]:team.trim
        ]
        let sheet = Self.benches.image("\(team.id):\(uniform)") {
            VenueArt.replace(VenueArt.crew,colors:colors)
        }.cgImage!
        var textures = [SKTexture]()
        func sequence(_ y: Int,_ width: Int,_ height: Int,_ count: Int) -> [SKTexture] {
            (0..<count).map { i in
                let crop = box(CGFloat(i*width),CGFloat(y),CGFloat(width),CGFloat(height))
                let t = SKTexture(cgImage:sheet.cropping(to:crop)!)
                textures.append(t)
                t.filteringMode = .nearest
                return t
            }
        }
        func add(_ frames: [SKTexture], _ x: CGFloat,_ top: CGFloat, offset: Double = 0, rest: SKTexture? = nil) {
            let node = SKSpriteNode(texture:frames[0])
            node.anchorPoint = CGPoint(x:0,y:1); node.zPosition = 0.81
            node.position = CGPoint(x:x,y:237-top)
            grassNode.addChild(node)
            if frames.count > 1 { sidelineFrames.append((node,frames,offset,rest)) }
        }
        add(sequence(0,299,29,1),499,0)
        add(sequence(29,734,22,1),341,2)
        let squads = [51,72,93].map { sequence($0,20,21,10) }
        let options = [[0,1],[1,2],[0,2]]
        var dice = Dice(value:UInt64(team.id)+773)
        let lineup = (0..<6).map { options[$0%3][dice.draw(2)] }
        let offsets = [0.0,2.5,0,7.5,5]
        let groups = [[0,2,4,1,3],[1,3,5,0,2],[5,3,1,0,2],[4,2,0,5,3]]
        for g in 0..<4 {
            for j in 0..<5 {
                let x = [140,125,1160,1175][g]+(g < 2 ? -15:15)*j
                let y = g%2 == 0 ? 17+5*(j%2):231-5*(j%2)
                let offset = offsets[j]
                add(squads[lineup[groups[g][j]]],CGFloat(x-10),CGFloat(y-20),offset:offset)
            }
        }
        let rest = sequence(275,12,23,1)[0]
        for (i,x) in [328,364,398,436,346,414,384].enumerated() {
            let y = i < 4 ? 61:(i < 6 ? 66:68)
            add(sequence(114+i*23,12,23,4),CGFloat(x)/2,CGFloat(y)/2-33,rest:i == 1 ? rest:nil)
        }
        SKTexture.preload(textures) {}
        updateSidelines(celebrating:false)
    }

    private func updateSidelines(celebrating: Bool) {
        let phase = celebrating ? recoveryTicks/10 : -1
        if phase == sidelinePhase && phase >= 0 { return }
        if phase < 0 && sidelinePhase == -2 { return }
        sidelinePhase = phase < 0 ? -2:phase
        for (node,frames,offset,rest) in sidelineFrames {
            let index = Int(Double(max(0,phase))*0.5 + offset)%frames.count
            node.texture = phase < 0 ? (rest ?? frames[index]):frames[index]
        }
    }

    func stage(_ x: Double,side: Int) {
        turf.childNode(withName:"timeout")?.removeFromParent()
        updateSidelines(celebrating:false)
        special = true; screen = .menu; mirroredKits = side == 1
        replaying = false; mainTouch = nil; modeTouch = nil; steerOrigin = nil
        for list in [players,shadows,dots,dotShadows,rings,outlines,stars,stripes] {
            for node in list { node.isHidden = true }
        }
        for node in targets { node.isHidden = true }
        for node in [marker,star,football,ballShadow,topPanel,bottomPanel] { node.isHidden = true }
        callout.isHidden = true; topLabel.isHidden = true; bottomLabel.isHidden = true; routes.isHidden = true
        followKick(x)
    }
    // Keep the receiving end in view until the new defensive HUD appears.
    // Subsequent frames follow the normal 60 Hz camera easing to the ball.
    func revealPossession() {
        guard screen == .playing, preSnap, !UIAccessibility.isReduceMotionEnabled else { return }
        followKick(300)
    }
    private func followKick(_ x: Double) {
        zoom = 540 / Double(size.height)
        let span = Double(size.width)*zoom
        cameraOrigin = Point(max(0,min(2600-span,x-span/2)),0)
        positionCamera()
    }
    func kickPoint(_ p: CGPoint) -> Point {
        Point(turf.convert(convertPoint(fromView:p),from:self))
    }
    func kickPixel(_ p: Point) -> CGPoint {
        convertPoint(toView:convert(p.cg,from:turf))
    }
    func specialFrame(_ k: SpecialTeams, updatingPower: Bool = false) {
        let flight = k.phase == .flight || k.phase == .returning || k.phase == .done
        let frame = k.liveTicks*8/60
        let snapped = (k.phase == .snap || k.phase == .direction) && k.puntNotice == nil && !k.holdingPower
        let active = snapped || flight
        let center = k.punt ? k.line-50 : max(k.line,2520-Double(size.width))
        let tracking = k.punt ? k.ball.x+80:max(center,k.ball.x)
        let fraction = min(1,Double(k.flightAge)/56)
        followKick(flight ? (k.phase == .flight ? center+(tracking-center)*fraction:tracking):center)
        // The initial draw positions the entire unit. During the power
        // sweep the players stay still but the ball and camera keep moving.
        if updatingPower && k.phase == .power {
            setPose(football,art.pose(art.ballKey,frame:k.ticks/4))
            return
        }
        for n in rings where !n.isHidden { n.isHidden = true }
        for n in stars where !n.isHidden { n.isHidden = true }
        for n in outlines where !n.isHidden { n.isHidden = true }
        let done = k.phase == .done
        let carrying = k.phase == .returning
        for i in k.unit.indices {
            let pos = k.unit[i], away = i >= 11
            let dir = abs(k.speed[i].x) > 0.1 ? (k.speed[i].x < 0 ? -1.0:1.0):(away ? -1.0:1.0)
            if k.down[i] > 0 {
                showFall(i,pos,age:52-k.down[i],ball:false,facing:dir,away:away)
            } else if k.partner[i] >= 0 {
                let facing = k.unit[k.partner[i]].x < pos.x ? -1.0:1.0
                showPlayer(i,pos,"wrestle",frame:frame+i,facing:facing,away:away)
            } else if i == 0 && (!k.punt || !flight || k.flightAge < 24) {
                if k.reaching {
                    showPlayer(0,pos,"jump",frame:min(2,(k.age-9)/8))
                    players[0].position.y += CGFloat(k.reachHeight)
                } else {
                    let winding = snapped && k.liveTicks >= k.launchTick-12
                    let pose = flight && k.outcome != .blocked ? "kick2":winding ? "kick1":"stand"
                    showPlayer(0,pos,pose,frame:flight ? min(4,k.flightAge/4):max(0,(k.liveTicks-k.launchTick+12)/4))
                }
            } else if i == 21 && k.punt && carrying {
                let pose = k.dive > 0 ? "dive_ball":k.stutter > 0 ? "jockey":"run_ball"
                let f = k.dive > 0 ? (SkillMove.diveTicks-k.dive)*8/60 :
                    k.stutter > 0 ? (SkillMove.stutterTicks-k.stutter)*8/60:k.cpu ? k.carrier.runFrame:frame
                showPlayer(21,k.returner,pose,frame:f,facing:k.cpu ? k.carrier.facing:-1,away:true)
            } else {
                let running = active && !done && k.speed[i].length > 0.06 && (k.punt || k.flightAge < 22)
                let pose = k.diving.contains(i) ? "dive":running ? "run":"stand"
                showPlayer(i,pos,pose,frame:pose == "dive" ? 2:frame+i,facing:dir,away:away)
            }
        }
        if !flight && !k.punt { ring(0,k.unit[0],highlightWhite,32,0.47) }
        if k.punt && flight && !done {
            if k.cpu {
                if carrying { ring(0,k.returner,highlightRed,48.8,0.65) }
                else { ring(0,k.returner,highlightBlue,36,1) }
            } else if k.selected >= 0 { ring(0,k.coverage[k.selected],highlightRed,48.8,0.65) }
        }
        if !flight && !snapped {
            for i in players.indices where !players[i].isHidden && (k.punt || i != 1) {
                let p = players[i]
                stars[i].alpha = 1
                stars[i].color = (i < 11) == k.cpu ? highlightRed:starYellow
                stars[i].position = CGPoint(x:p.position.x,y:p.position.y+37)
                stars[i].isHidden = false
                if !k.punt {
                    let n = outlines[i]
                    n.position = p.position; n.xScale = p.xScale
                    n.zPosition = p.zPosition-0.01; n.isHidden = false
                }
            }
        }
        setPose(football,art.pose(art.ballKey,frame:k.ticks/4))
        football.position = (k.ball+Point(0,max(1,k.height))).cg
        football.zRotation = flight ? CGFloat(k.flightAge)*0.24:0
        ballShadow.position = k.ball.cg
        football.isHidden = k.phase == .returning; ballShadow.isHidden = football.isHidden
    }
    #if DEBUG
    #if targetEnvironment(simulator)
    private struct SpriteSample: Equatable {
        let node: ObjectIdentifier, texture: ObjectIdentifier?
        let position: CGPoint, anchor: CGPoint, size: CGSize
        let x, y, z, rotation, alpha: CGFloat
        let color: UIColor
    }
    private func visibleSprites() -> [SpriteSample] {
        var result = [SpriteSample]()
        for list in [players,shadows,rings,stars,outlines,dots,dotShadows,stripes,[football,ballShadow,marker,star]] {
            for n in list where !n.isHidden {
                result.append(SpriteSample(node:ObjectIdentifier(n),texture:n.texture.map(ObjectIdentifier.init),
                    position:n.position,anchor:n.anchorPoint,size:n.size,x:n.xScale,y:n.yScale,
                    z:n.zPosition,rotation:n.zRotation,alpha:n.alpha,color:n.color))
            }
        }
        return result
    }
    func checkReadyLineup() {
        precondition(readyDirection == leftward && model.phase == .ready)
        let saved = idle
        defer { idle = saved; render() }
        for i in 0..<12 {
            idle = Double(i)/7
            pulseLineup()
            let fast = visibleSprites()
            render()
            precondition(fast == visibleSprites(),"Pre-snap lineup changed")
        }
        let start = CACurrentMediaTime()
        for i in 0..<120 { idle = Double(i)/60; render() }
        let middle = CACurrentMediaTime()
        for i in 0..<120 { idle = Double(i)/60; pulseLineup() }
        let end = CACurrentMediaTime()
        let message = "120 ready lineup updates, defense \(defending), simulator ms full \((middle-start)*1000) pulse \((end-middle)*1000)\n"
        FileHandle.standardError.write(Data(message.utf8))
    }
    func checkPowerFrames(_ original: SpecialTeams) {
        precondition(original.phase == .power)
        defer { specialFrame(original) }
        var k = original
        for _ in 0..<60 {
            k.tick()
            specialFrame(k,updatingPower:true)
            let fast = visibleSprites()
            specialFrame(k)
            precondition(fast == visibleSprites(),"Power sweep changed the field")
        }
    }
    #endif
    func inspectRecovery(ticks: Int) {
        idle = Double(ticks)/60
        render()
    }
    func validateSprites() {
        precondition(VenueArt.validated)
        for n in players where !n.isHidden {
            precondition(abs(n.frame.height - n.texture!.size().height*2) < 0.1)
        }
    }
    #endif
}

// Each job owns its serial queue. take() waits for that job only, and no
// worker calls the scene or the main queue. Inputs are immutable snapshots.
private final class StadiumJob<Value>: @unchecked Sendable {
    private let queue = DispatchQueue(label:"NativePass.stadium",qos:.userInitiated)
    private var result: Value?
    init(_ make: @escaping @Sendable () -> Value) {
        queue.async { self.result = autoreleasepool(invoking:make) }
    }
    func take() -> Value { queue.sync { result! } }
}

private enum StadiumArt {
    // Resolve the palette placeholders on a copy, so the next matchup can use different colors.
    private static func uniformsInImage(_ image: UIImage, primary: Int, secondary: Int) -> UIImage {
        guard let source = image.cgImage else { return image }
        let w = source.width, h = source.height
        let bitmap = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard let context = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
                                      space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:bitmap),
              let data = context.data?.assumingMemoryBound(to:UInt8.self) else { return image }
        context.draw(source,in:box(0,0,CGFloat(w),CGFloat(h)))
        for i in stride(from:0,to:w*h*4,by:4) where data[i+3] == 255 {
            let rgb = Int(data[i])*65536 + Int(data[i+1])*256 + Int(data[i+2])
            if rgb != 0xff00ff && rgb != 0x800080 && rgb != 0x8080ff { continue }
            let color = rgb == 0x8080ff ? secondary:primary
            let shade = rgb == 0x800080 ? 0.67:1.0
            for component in 0...2 {
                let v = (color >> ((2-component)*8)) & 255
                data[i+component] = UInt8((Double(v)*shade).rounded())
            }
        }
        guard let output = context.makeImage() else { return image }
        return UIImage(cgImage:output)
    }
    // Bake the five rows once, preserving the original seat pitch, stairways and shirt masks.
    private final class Crowd {
        let frames: [UIImage]
        init(_ frames: [UIImage]) { self.frames = frames }
    }
    private static let crowds: NSCache<NSArray,Crowd> = {
        let cache = NSCache<NSArray,Crowd>()
        cache.countLimit = 2
        return cache
    }()
    static func fans(_ home: School,visitor: School?,weather: Int) -> [UIImage] {
        let key = [home.id,home.color,visitor?.color ?? home.trim,visitor == nil ? 0:1,weather] as NSArray
        if let found = crowds.object(forKey:key) { return found.frames }
        let frames = drawCrowd(home,visitor:visitor,weather:weather,reuse:true)
        crowds.setObject(Crowd(frames),forKey:key)
        return frames
    }
    private static func drawCrowd(_ home: School,visitor: School?,weather: Int,reuse: Bool) -> [UIImage] {
        let seats = FieldArt.graphic("Stands")
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let r = UIGraphicsImageRenderer(size:seats.size,format:format)
        var atlas = [CGImage]()
        for color in [home.color,visitor?.color ?? home.trim] {
            for key in ["Female_Regular","Male_Regular"] {
                let sprite = FieldArt.graphic(key)
                atlas.append(uniformsInImage(sprite,primary:color,secondary:color).cgImage!)
            }
        }
        var frames = [UIImage]()
        var cells = [Int:UIImage]()
        func sprite(_ index: Int,_ outfit: Int,_ tone: Int,_ row: Int) -> UIImage? {
            let key = ((index*3+outfit)*9+tone)*8+row
            if reuse, let cell = cells[key] { return cell }
            let from = box(CGFloat(1+76*outfit+8*tone),CGFloat(1+14*row),7,13)
            guard let crop = atlas[index].cropping(to:from) else { return nil }
            let cell = UIImage(cgImage:crop)
            if reuse { cells[key] = cell }
            return cell
        }
        for frame in 0..<4 {
            var dice = Dice(value:UInt64(home.id+721))
            let img = r.image { context in
                context.cgContext.interpolationQuality = .none
                seats.draw(at:.zero)
                let sections = [1...161,171...355,365...549,559...743,753...937,947...1131,1141...1300]
                for feet in [5,11,17,23,29] {
                    for span in sections {
                        for x in stride(from:span.lowerBound+1,through:span.upperBound-6,by:8) {
                            let male = dice.draw(100) < 65, tone = dice.draw(9), roll = dice.draw(100)
                            let second = visitor == nil ? dice.draw(100) >= 72:x < 650
                            let sweater = male ? 1:2
                            let outfit: Int
                            if weather == 2 { outfit = sweater }
                            else if weather == 1 { outfit = roll < 70 ? sweater:sweater-1 }
                            else if male { outfit = roll < 20 ? 1:0 }
                            else { outfit = roll < 35 ? 0:(roll < 85 ? 1:2) }
                            let longHair = dice.draw(100) < 30
                            let look = (frame+dice.draw(16))%16
                            let up = (frame+dice.draw(36))%36 < 2
                            var row = look < 2 ? 1:(look < 4 ? 2:0)
                            if male && longHair { row += 3 }
                            if up { row = male ? (longHair ? 7:6):3 }
                            let sheet = (second ? 2:0)+(male ? 1:0)
                            sprite(sheet,outfit,tone,row)?.draw(at:CGPoint(x:x,y:feet-13))
                        }
                    }
                }
            }
            frames.append(img)
        }
        return frames
    }

    #if DEBUG && targetEnvironment(simulator)
    static func checkCrowds() {
        let home = Campus.team(35)
        for weather in 0...2 {
            let visitor = weather == 0 ? nil:Campus.team(141)
            let original = drawCrowd(home,visitor:visitor,weather:weather,reuse:false)
            let cached = StadiumJob { fans(home,visitor:visitor,weather:weather) }.take()
            precondition(original.count == 4 && cached.count == 4)
            for i in original.indices {
                precondition(FieldArt.rgba(original[i]) == FieldArt.rgba(cached[i]),"Crowd frame changed")
            }
        }
    }
    #endif
}

// Asset IDs are independent of saved venue indices. The index maps the
// captured lookup.csv filenames to standalone designs in the field manifest.
// Each resource starts with "NativePass fields v1" followed by one decimal
// asset ID, a space, and one base64 lossless WebP or PNG per line.
enum VenueArt {
    static let bounds = box(0,0,1300,237)
    private static let campuses: [Int] = [
        174,176,177,178,179,180,181,182,183,184,187,189,188,190,195,162,197,164,165,185,
        168,169,170,171,204,194,198,200,199,291,201,202,296,203,206,207,208,209,210,212,
        211,213,214,215,216,218,219,220,224,161,226,163,274,276,230,166,277,167,279,172,
        258,173,234,229,160,193,232,235,236,248,237,238,239,240,241,242,243,244,255,245,
        247,249,250,260,261,262,251,252,253,264,256,257,266,259,192,191,175,196,217,263,
        186,221,222,205,223,267,282,283,284,285,286,287,288,289,290,292,293,294,295,297,
        268,269,270,271,272,275,281,278,265,280,273,420,421,422,227,228,423,298,299,301,
        300,303,302,304,305,306,246,308,310,320,321,311,313,327,362,319,225,322,323,324,
        326,328,373,330,331,374,375,334,335,336,337,338,339,340,341,342,343,344,346,345,
        347,348,349,231,351,254,352,354,353,355,318,356,357,358,359,333,329,363,364,365,
        312,314,350,315,316,392,317,366,367,368,369,370,371,372,376,377,378,379,380,381,
        382,384,383,385,386,387,393,388,389,390,391,395,396,394,398,399,400,401,402,403,
        404,397,407,408,411,412,414,415,409,410,413,416,417,418,419,233,307,405,424,309,
        325,360,426,361,406,332,425,7,8,9,10,11,12,13,14,15,16,17,71,72,
        73,74,75,76,77,78,79,90,91,92,93,94,95,96,97,112,113,114,115,116,
        117,118,119,120,121,122,123,124,125,126,0,1,2,3,4,5,6,137,138,139,
        140,141,142,143,144,145,146,147,148,149,150,151,152,153,154,155,156,157,158,159,
        57,58,59,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,
        47,48,49,50,51,52,53,54,55,56,98,99,100,101,102,103,105,104,106,107,
        108,109,110,111,18,19,20,21,22,23,24,25,26,27,28,29,61,62,63,64,
        65,66,67,68,69,70,80,81,82,83,84,85,86,87,88,89,127,128,130,131,
        132,129,133,134,135,136,60,
    ]
    private enum Style { case original, joined, bowl, playoff, music, rose, title }
    private static let venues: [String:(Int,Style)] = [
        "68 Ventures Bowl":(427,.bowl),
        "Alamo Bowl":(430,.bowl),
        "Arizona Bowl":(431,.original),
        "Armed Forces Bowl":(432,.original),
        "Army vs Navy (neutral-site rivalry)":(479,.original),
        "Army-Navy Game":(479,.original),
        "Atlantic Coast Conference Championship Game":(429,.joined),
        "Bahamas Bowl":(433,.original),
        "Big 12 Conference Championship Game":(434,.joined),
        "Big Ten Conference Championship Game":(435,.joined),
        "Birmingham Bowl":(436,.original),
        "Boca Raton Bowl":(437,.original),
        "Cactus Bowl":(438,.bowl),
        "Camellia Bowl":(478,.original),
        "Celebration Bowl":(439,.joined),
        "Cheez-It Bowl":(440,.bowl),
        "Citrus Bowl":(440,.bowl),
        "College Football Playoff National Championship":(461,.title),
        "Cotton Bowl Classic":(441,.playoff),
        "Cure Bowl":(442,.original),
        "Duke's Mayo Bowl":(443,.bowl),
        "Famous Idaho Potato Bowl":(469,.original),
        "Fenway Bowl":(444,.bowl),
        "Fiesta Bowl":(445,.playoff),
        "First Responder Bowl":(446,.bowl),
        "Florida vs Georgia (neutral-site rivalry)":(480,.original),
        "Frisco Bowl":(447,.bowl),
        "Frisco Football Classic":(447,.bowl),
        "Gasparilla Bowl":(448,.original),
        "Gator Bowl":(449,.original),
        "Guaranteed Rate Bowl":(438,.bowl),
        "Hawaii Bowl":(450,.original),
        "Holiday Bowl":(451,.original),
        "Independence Bowl":(452,.original),
        "LA Bowl":(453,.original),
        "Las Vegas Bowl":(454,.original),
        "LendingTree Bowl":(455,.bowl),
        "Liberty Bowl":(456,.original),
        "Mid-American Conference Championship Game":(457,.joined),
        "Military Bowl":(458,.bowl),
        "Music City Bowl":(459,.music),
        "Myrtle Beach Bowl":(460,.original),
        "Neutral Site":(500,.joined),
        "New Mexico Bowl":(462,.original),
        "New Orleans Bowl":(463,.bowl),
        "Oklahoma vs Texas (Red River Rivalry)":(481,.original),
        "Orange Bowl":(464,.playoff),
        "Peach Bowl":(465,.playoff),
        "Pinstripe Bowl":(466,.bowl),
        "Poinsettia Bowl":(467,.bowl),
        "Pop-Tarts Bowl":(468,.bowl),
        "Puerto Rico Bowl":(472,.original),
        "Quick Lane Bowl":(470,.bowl),
        "ReliaQuest Bowl":(471,.bowl),
        "Rose Bowl Game":(473,.rose),
        "Southeastern Conference Championship Game":(474,.joined),
        "Sugar Bowl":(475,.playoff),
        "Sun Bowl":(477,.bowl),
        "Texas Bowl":(476,.bowl),
    ]
    private static let locations: [Int] = [
        0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,1,1,
        1,1,1,1,1,1,2,2,2,2,2,2,2,2,2,2,2,3,3,3,
        3,3,3,3,3,3,3,3,3,3,3,3,4,4,4,4,4,4,4,4,
        4,4,4,4,4,4,4,4,4,4,5,5,5,5,5,5,5,5,5,5,
        5,5,5,5,5,5,5,5,6,6,6,6,6,6,6,6,6,6,6,6,
        6,6,6,6,6,7,7,7,7,7,7,7,7,7,7,7,7,7,7,7,
        7,7,7,7,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,8,
        8,8,8,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,9,
        10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,10,
        10,10,10,10,10,10,10,10,10,10,10,10,11,11,11,11,11,11,11,11,
        11,11,11,11,11,11,11,11,11,11,12,12,12,12,12,12,12,12,12,12,
        12,12,12,12,12,12,12,12,12,12,12,12,12,12,12,12,13,13,13,13,
        13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,13,
        13,13,13,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,14,
        14,14,14,14,14,14,14,14,15,15,15,15,15,15,15,15,15,15,15,15,
        15,15,15,15,15,15,15,15,15,15,15,15,15,15,16,16,16,16,16,16,
        16,16,16,16,16,16,16,16,16,16,16,16,16,16,16,16,16,16,16,16,
        16,16,16,17,17,17,17,17,17,17,17,17,17,17,17,17,17,17,17,17,
        17,17,17,17,17,17,17,17,17,18,18,18,18,18,18,18,18,18,18,18,
        18,18,18,18,18,18,18,18,18,18,18,18,18,18,18,18,18,18,18,18,
        19,19,19,19,19,19,19,19,19,19,19,19,19,19,19,19,19,19,19,19,
        19,19,19,19,19,19,19,19,19,19,20,20,20,20,20,20,20,20,20,20,
        20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,20,
        21,21,21,21,21,21,21,21,21,21,21,21,21,21,21,21,21,21,21,21,
        21,21,21,21,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        21,22,22,22,22,22,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,22,22,22,22,22,22,22,22,
        22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,
        22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,
        22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,
        22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,
        22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,
        22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,22,
        22,22,22,-1,-1,-1,22,22,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,22,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,22,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,22,-1,22,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,
        -1,-1,-1,-1,-1,-1,-1,22,
    ]
    private static let rain = 482, snow = 483
    // Only the byte ranges survive a lookup. The 23 mapped files can be
    // released immediately, and an evicted index is cheap to rebuild.
    private final class FieldIndex {
        let ranges: [Int:Range<Int>]
        init(_ bytes: Data) {
            var index = [Int:Range<Int>]()
            bytes.withUnsafeBytes { (buffer: UnsafeRawBufferPointer) in
                guard let base = buffer.baseAddress else { return }
                var start = 0
                while start < buffer.count {
                    let end = memchr(base+start,10,buffer.count-start).map { UnsafeRawPointer($0)-base } ?? buffer.count
                    if let space = buffer[start..<end].firstIndex(of:32),
                       let id = Int(String(decoding:buffer[start..<space],as:UTF8.self)) {
                        index[id] = (space+1)..<end
                    }
                    start = end+1
                }
            }
            ranges = index
        }
    }
    private static let indexes = NSCache<NSNumber,FieldIndex>()
    private static let decoded: NSCache<NSNumber,UIImage> = {
        let cache = NSCache<NSNumber,UIImage>()
        cache.totalCostLimit = 8*1024*1024
        cache.countLimit = 32
        return cache
    }()
    private static func data(_ n: Int) -> Data? {
        guard locations.indices.contains(n), locations[n] >= 0 else { return nil }
        let file = String(format:"Field%02d",locations[n])
        guard let url = Bundle.main.url(forResource:file,withExtension:"npf"),
              let bytes = try? Data(contentsOf:url,options:.mappedIfSafe) else { return nil }
        let number = locations[n] as NSNumber
        let index: FieldIndex
        if let cached = indexes.object(forKey:number) { index = cached }
        else {
            index = FieldIndex(bytes)
            indexes.setObject(index,forKey:number)
        }
        guard let range = index.ranges[n] else { return nil }
        return Data(base64Encoded:bytes[range])
    }
    private static func image(_ n: Int) -> UIImage? {
        if let found = decoded.object(forKey:n as NSNumber) { return found }
        guard let bytes = data(n), let result = UIImage(data:bytes,scale:1) else { return nil }
        if let cg = result.cgImage {
            decoded.setObject(result,forKey:n as NSNumber,cost:cg.bytesPerRow*cg.height)
        }
        return result
    }
    static func campus(_ team: School) -> Int {
        if team.high { return team.state == "SC" && team.name.localizedCaseInsensitiveContains("Byrnes") ? 502:501 }
        return campuses.indices.contains(team.id-32) ? campuses[team.id-32]:500
    }
    static func selection(_ venue: School, title: String?, home: School, away: School, rivalry: Bool) -> String? {
        if let title { return title }
        if rivalry && !venue.high {
            switch (min(home.id,away.id),max(home.id,away.id)) {
            case (50,96): return "Army vs Navy (neutral-site rivalry)"
            case (61,64): return "Oklahoma vs Texas (Red River Rivalry)"
            case (141,142): return "Florida vs Georgia (neutral-site rivalry)"
            default: break
            }
        }
        return nil
    }
    // Recolor only the exact placeholder colors. Working in straight sRGB
    // avoids changing other tones in helmet, sign and end-zone artwork.
    static func replace(_ source: UIImage, colors: [Int:Int]) -> UIImage {
        guard let cg = source.cgImage else { return source }
        let w = cg.width, h = cg.height
        let mode = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard let context = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
                                      space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:mode),
              let buffer = context.data else { return source }
        context.interpolationQuality = .none
        context.draw(cg,in:box(0,0,CGFloat(w),CGFloat(h)))
        if colors.count == 2 {
            // End zones have two opaque keys. Compare the full RGBA words,
            // including alpha, instead of hashing every pixel on the turf.
            let words = colors.map { (from: (UInt32($0.key) << 8 | 255).bigEndian,
                                      to: (UInt32($0.value) << 8 | 255).bigEndian) }
            let a = words[0], b = words[1]
            let pixels = buffer.assumingMemoryBound(to:UInt32.self)
            for i in 0..<(w*h) {
                if pixels[i] == a.from { pixels[i] = a.to }
                else if pixels[i] == b.from { pixels[i] = b.to }
            }
        } else {
            let rgba = buffer.assumingMemoryBound(to:UInt8.self)
            for p in stride(from:0,to:w*h*4,by:4) where rgba[p+3] == 255 {
                let value = Int(rgba[p])*65536+Int(rgba[p+1])*256+Int(rgba[p+2])
                guard let rgb = colors[value] else { continue }
                rgba[p] = UInt8((rgb>>16)&255); rgba[p+1] = UInt8((rgb>>8)&255); rgba[p+2] = UInt8(rgb&255)
            }
        }
        return context.makeImage().map { UIImage(cgImage:$0) } ?? source
    }
    private static func lettering(_ school: School, _ x: CGFloat, _ direction: CGFloat,
                                  playoff: Bool, context: CGContext) {
        guard let logo = image(1000+school.id) else { return }
        let length: CGFloat = playoff ? 143:163
        let width = min(40,logo.size.height)
        context.saveGState()
        context.translateBy(x:x,y:118)
        context.rotate(by:direction * .pi/2)
        logo.draw(in:box(-length/2-(playoff ? direction*10:0),-width/2,length,width))
        if playoff, let mark = image(503) {
            mark.draw(in:box(direction*73-8,-12,16,24))
        }
        context.restoreGState()
    }
    static func field(_ venue: School, title: String?, home: School, away: School,
                      weather: Int, rivalry: Bool) -> UIImage? {
        if venue.nfl {
            return NFLArt.field(venue.id,home:home.id,away:away.id,championship:title == "Super Bowl",weather:weather)
        }
        let name = selection(venue,title:title,home:home,away:away,rivalry:rivalry)
        let (id,style) = name.flatMap { venues[$0] } ?? (campus(venue),Style.original)
        guard var base = image(id) ?? image(500) else { return nil }
        let joined = style == .joined
        let custom = style != .original && !joined
        let playoff = style == .title || style == .playoff || style == .rose
        let colors = [0x17c823:style == .title ? 0:home.color,0xba07aa:style == .title ? 0:away.color]
        if custom && style != .music { base = replace(base,colors:colors) }
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        let surface = UIGraphicsImageRenderer(size:bounds.size,format:format).image { ctx in
            let c = ctx.cgContext
            c.setShouldAntialias(false); c.interpolationQuality = .none
            base.draw(in:bounds)
            if joined {
                for (x,school) in [(CGFloat(51),home),(CGFloat(1152),away)] {
                    let rect = box(x,33,100,169)
                    if let crop = image(campus(school))?.cgImage?.cropping(to:rect) {
                        UIImage(cgImage:crop).draw(in:rect)
                    }
                }
            } else if style == .music, let art = image(504) {
                for (x,school) in [(CGFloat(0),home),(CGFloat(650),away)] {
                    if let part = art.cgImage?.cropping(to:box(x,0,650,237)) {
                        let colors = [0xff00ff:school.color,0x00ff00:school.trim]
                        replace(UIImage(cgImage:part),colors:colors).draw(at:CGPoint(x:x,y:0))
                    }
                }
            } else if custom {
                if style == .rose, let art = image(505) {
                    replace(art,colors:colors).draw(in:bounds)
                }
                lettering(home,102,-1,playoff:playoff,context:c)
                lettering(away,1203,1,playoff:playoff,context:c)
            }
            if weather == 1 || weather == 2 {
                image(weather == 1 ? rain:snow)?.draw(in:bounds)
            }
        }
        return surface
    }

    #if DEBUG
    static let validated: Bool = {
        #if targetEnvironment(simulator)
        StadiumArt.checkCrowds()
        for id in [441,461,473,504,505] {
            let source = image(id)!
            var colors = id == 504 ? [0xff00ff:0x1050dd,0x00ff00:0xffd23f]:[0x17c823:0,0xba07aa:0x91213d]
            let fast = replace(source,colors:colors)
            colors[-1] = 0 // Unreachable RGB value forces the original per-byte path.
            let original = replace(source,colors:colors)
            precondition(FieldArt.rgba(original) == FieldArt.rgba(fast),"End zone colors changed")
        }
        #endif
        precondition(campuses.count == 427 && Set(campuses).count == 427)
        precondition(campus(Campus.team(35)) == 178 && campus(Campus.team(141)) == 285)
        // Saint Francis and the generic site both list _basic.png, but only
        // the campus takes the standalone Saint Francis design.
        precondition(venues.count == 59 && venues["Neutral Site"]?.0 == 500)
        precondition(campus(Campus.team(229)) == 363)
        // Validate every image through the iOS decoder without retaining an
        // entire season of stadiums. Do this only once in the simulator suite.
        for n in locations.indices where locations[n] >= 0 {
            autoreleasepool {
                guard let img = image(n) else { preconditionFailure("Missing field resource \(n)") }
                if n <= 502 { precondition(img.size == bounds.size) }
            }
        }
        return true
    }()
    #endif
    // The source atlas entries retain their original frame dimensions.
    static let crew = UIImage(data:Data(base64Encoded:"""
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
""",options:.ignoreUnknownCharacters)!)!
}

// The 2600 × 540 game room uses two units per artwork pixel. Render one
// transparent lighting layer per palette step, below the players and HUD.
private struct StadiumLight: Equatable {
    let weather: Int, week: Int, overcast: Bool
    var noon = 0, amber = 0, dusk = 0, night = 0

    init(slot: Int, weather: Int, week: Int, quarter: Int, seconds: Int, duration: Int) {
        // Dusk carries its overcast layer into the second half.
        // Only a kickoff at night skips that layer in the reference.
        overcast = slot != 4 && (weather == 1 || weather == 2)
        self.weather = weather
        self.week = bound(week,1,12)
        let left = Double(bound(seconds,0,duration))/Double(max(1,duration))
        let step = Int(((1-left)*4).rounded())
        switch slot {
        case 2: // An afternoon kickoff starts at noon and ends at dusk.
            switch quarter {
            case 1: noon = 4
            case 2: noon = 4-step; amber = step
            case 3: amber = 4
            case 4: amber = 4-step; dusk = step
            default: dusk = 4
            }
        case 3:
            let fade = quarter == 1 ? 0:(quarter == 2 ? step:4)
            dusk = 4-fade; night = fade
        case 4: night = 4
        default: noon = 4
        }
        if weather == 1 || weather == 2 { noon = 0; amber = 0 }
    }

    func texture() -> SKTexture {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size:CGSize(width:1300,height:270),format:format).image { output in
            let c = output.cgContext
            c.setShouldAntialias(false)
            var mix = 1.0, step = 0.02
            func snap(_ x: Double,_ unit: Int = 2) -> Int {
                Int(floor(x/Double(unit)+0.5))*unit
            }
            func fill(_ x: Int,_ y: Int,_ w: Int,_ h: Int,_ rgb: Int,_ alpha: Double) {
                let a = floor(mix*alpha/step+0.5)*step
                guard a > 0, w > 0, h > 0 else { return }
                c.setFillColor(FieldArt.color(rgb).withAlphaComponent(CGFloat(a)).cgColor)
                c.fill(box(CGFloat(x)/2,CGFloat(y)/2,CGFloat(w)/2,CGFloat(h)/2))
            }
            func band(_ low: Int,_ high: Int,_ a: Double,_ b: Double,_ color: Int) {
                let count = max(1,(high-low+4)/8)
                var y = snap(Double(low))
                for i in 1...count {
                    let next = snap(Double(low)+Double((high-low)*i)/Double(count))
                    fill(0,y,2600,next-y,color,a+(b-a)*(Double(i)-0.5)/Double(count))
                    y = next
                }
            }
            func roof(_ base: Double,_ amp: Double,_ press: Double,_ a: Double,_ rgb: Int) {
                for x in stride(from:0,to:2600,by:8) {
                    let u = Double(x+4-1300)/1300
                    let d = snap(base+amp*(1-u*u)+(abs(x+4-1300) < 240 ? press:0),8)
                    fill(x,66,8,d,rgb,a)
                    fill(x,66+d,8,4,rgb,a*0.45)
                }
            }
            func edges(_ alpha: Double) {
                for i in 0..<4 {
                    let a = alpha*Double(4-i)/4
                    fill(0,24*i,2600,24,0x10183a,a)
                    fill(0,516-24*i,2600,24,0x10183a,a)
                }
            }
            func lamps(_ a: Double) {
                for x in stride(from:200,to:2600,by:440) {
                    for ring in 0..<3 {
                        let ry = 46-ring*13
                        for y in stride(from:0,to:4+ry,by:4) {
                            let dy = Double(y-2)/Double(ry)
                            let r = snap(Double(120-ring*36)*sqrt(max(0,1-dy*dy)),4)
                            fill(x-r,y,r*2,4,0xfff6df,a)
                        }
                    }
                }
            }
            if weather == 1 { fill(0,0,2600,540,0x32465a,0.16) }
            if noon > 0 {
                mix = Double(noon)/4
                band(0,66,0.22,0.14,0x20307a)
                band(132,470,0.09,0.17,0x8ccc1e)
                band(470,600,0.13,0.13,0x8ccc1e)
                let t = Double(week-1)/11
                roof(46+26*t,18+8*t,10+2*t,0.22+0.02*t,0x1c2650)
                edges(0.10)
            }
            step = 0.04
            if amber > 0 {
                mix = Double(amber)/4
                band(0,66,0.28,0.24,0xff7a1a)
                band(66,132,0.20,0.20,0xff9a30)
                band(132,470,0.16,0.16,0xffa83a)
                band(470,600,0.16,0.16,0xff9a30)
                roof(120,56,20,0.34,0x2a2050)
            }
            if dusk > 0 {
                mix = Double(dusk)/4
                band(0,66,0.76,0.68,0x24143e)
                band(66,140,0.60,0.30,0x331a52)
                band(140,470,0.24,0.24,0x331a52)
                band(132,470,0.10,0.10,0xff8a5a)
                band(470,600,0.30,0.66,0x24143e)
                lamps(0.10)
            }
            if night > 0 {
                mix = Double(night)/4; step = 0.08
                let navy = 0x06122a
                band(0,66,0.93,0.88,navy)
                band(66,140,0.85,0.52,navy)
                band(140,175,0.52,0.2,navy)
                band(175,440,0.2,0.2,navy)
                band(440,600,0.24,0.85,navy)
                for i in 0..<13 {
                    let x = snap(100*Double(i)/13)
                    let w = snap(100*Double(i+1)/13)-x
                    let a = 0.05+0.57*(Double(i)+0.5)/13
                    fill(2500+x,175,w,265,navy,a)
                    fill(100-x-w,175,w,265,navy,a)
                }
                band(150,455,0.06,0.06,0xf0d79a)
                lamps(0.11)
            }
            mix = 1; step = 0.04
            if overcast && weather == 1 {
                band(0,66,0.30,0.22,0x2a3658)
                band(66,132,0.18,0.18,0x2e5a26)
                band(132,470,0.16,0.24,0x2e5a26)
                band(470,600,0.18,0.18,0x2e5a26)
                band(0,600,0.08,0.08,0x7a8696)
                edges(0.14)
            } else if overcast && weather == 2 {
                band(0,66,0.28,0.20,0x3a4a78)
                band(66,600,0.16,0.16,0x7a9ad0)
                edges(0.08)
            }
        }
        let texture = SKTexture(image:image)
        texture.filteringMode = .nearest
        return texture
    }
}
