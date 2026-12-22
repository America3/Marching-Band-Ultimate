import Foundation

// A drag is in 270-high GUI units. Football coordinates use the 2600 × 540
// room, 20 units per yard. Y increases up in SpriteKit, down in the web game.
struct Point: Equatable {
    var x: Double
    var y: Double
    init(_ x: Double, _ y: Double) { self.x = x; self.y = y }
    static let zero = Point(0, 0)
    static func + (l: Point, r: Point) -> Point { Point(l.x + r.x, l.y + r.y) }
    static func - (l: Point, r: Point) -> Point { Point(l.x - r.x, l.y - r.y) }
    static func * (p: Point, m: Double) -> Point { Point(p.x * m, p.y * m) }
    var length: Double { hypot(x, y) }
    var unit: Point { length > 0 ? self * (1 / length) : .zero }
    func rotated(degrees: Double) -> Point {
        let a = degrees * .pi / 180
        return Point(x * cos(a) - y * sin(a), x * sin(a) + y * cos(a))
    }
}

enum PassMode: String {
    case normal = "NORMAL", bullet = "BULLET", lob = "LOB"
    func cycled(extended: Bool) -> PassMode {
        switch self {
        case .normal: return .bullet
        case .bullet: return extended ? .lob : .normal
        case .lob: return .normal
        }
    }
}

// Port of the non-kicking movement loop. One tick is exactly 1/60 s.
// The same step advances the visible ball, predicts catches and draws aim dots.
struct Flight {
    var ground: Point
    var heading: Point
    var speed: Double
    var vertical: Double
    var height: Double
    var tick = 0

    mutating func step() {
        speed *= 0.986
        vertical -= 0.08
        height += vertical
        ground = ground + heading * speed
        tick += 1
    }

    // Resolve the down once. Replays and the live whistle animate a copy,
    // so a bounce never creates a second chance to catch a dead pass.
    func afterWhistle(_ age: Int) -> Flight {
        var f = self, bounce = 0
        for frame in 0...max(0,min(100,age)) {
            if frame > 0 { f.step() }
            if f.height <= 1 && f.vertical <= 0 {
                f.height = 1
                f.vertical *= -0.5
                let fraction = SkillMove.roll(tick,bounce,4)
                f.heading = f.heading.rotated(degrees:60*fraction-30)
                f.speed *= 0.30+0.12*fraction
                bounce += 1
                if f.vertical < 0.10 { f.vertical = 0 }
                if f.speed < 0.5 { f.speed = 0 }
                if f.vertical == 0 && f.speed == 0 { break }
            }
        }
        return f
    }

    static func distance(_ speed: Double, _ vz: Double, _ height: Double) -> Double {
        var v = speed, z = vz, h = height, distance = 0.0
        for _ in 0..<300 {
            if h <= 0 { break }
            v *= 0.986
            z -= 0.08
            h += z
            distance += v
        }
        return distance
    }

    var projectedCatch: Point { atCatch.ground }

    // Teammates read the descending catch window. Keep this estimate
    // separate from the later bounce and the offensive route adjustment.
    var defensiveArrival: (spot: Point, frames: Int)? {
        var h = height, vz = vertical
        for frame in 1..<100 {
            h += vz; vz -= 0.08
            if vz <= 0 && h <= 18 {
                let travel = speed*(1-pow(0.986,Double(frame)))/(1-0.986)
                let pos = ground+heading*travel
                // Defenders aim eight units inside the live sidelines.
                // The reference field's 140...460 maps to Swift 80...400.
                return (Point(min(2485,max(115,pos.x)),min(400,max(80,pos.y))),frame)
            }
        }
        return nil
    }

    // Plot once per throw or tip. The receiver steers to the descending
    // pass, not the later bounce. A low trajectory has no leap marker.
    var marks: (leap: Point?, receive: Point, bounce: Flight) {
        var f = self, leap: Point?, receive: Point?
        while f.height > 0 && f.tick < 300 {
            f.step()
            guard f.vertical < 0 else { continue }
            if leap == nil && f.height > 54 && f.height < 60 { leap = f.ground }
            if receive == nil && f.height <= 18 { receive = f.ground }
            if f.height < 12 { break }
        }
        return (leap,receive ?? f.ground,f)
    }

    var atCatch: Flight {
        var f = self
        while f.height > 0 && f.tick < 300 {
            f.step()
            if f.vertical < 0 && f.height < 12 { break }
        }
        return f
    }

    func dots(skill: Int) -> [Flight] {
        var f = self
        var result = [Flight]()
        let limit = -0.15 * Double(skill)
        while f.height > 0 && f.tick < 300 && result.count < 10 + skill {
            f.step()
            if f.vertical <= limit { break }
            if f.tick.isMultiple(of: 3) { result.append(f) }
        }
        return result
    }
}

struct Arm {
    let strength: Int
    let skill: Int
    let fullSpeed: Double
    let maxRange: Double
    let lobRange: Double
    // Standing QB hand position, 7 sprite pixels at 2x.
    static let hand = 14.0

    init(strength: Int, skill: Int = 8) {
        let s = min(10, max(1, strength))
        self.strength = s
        self.skill = min(10, max(1, skill))
        let excess = max(0, Double(s - 6))
        let rating = min(Double(s), 6) + excess / (1 + 0.75 * excess)
        let range = 360 + 360 * (rating - 1) / 6
        let power = Self.solve(distance: range, arc: 0.35, height: 1)
        let cap = min(720, Flight.distance(power, power * 0.35, 1))
        fullSpeed = power
        maxRange = cap
        lobRange = cap + 40 + 60 * Double(s - 1) / 9
    }

    private static func solve(distance: Double, arc: Double, height: Double) -> Double {
        var low = 0.0, high = 30.0
        for _ in 0..<30 {
            let mid = (low + high) / 2
            if Flight.distance(mid, mid * arc, height) > distance { high = mid }
            else { low = mid }
        }
        return low
    }

    func launch(from origin: Point, pull: Point, mode: PassMode, error: Double = 0) -> Flight {
        let drag = min(100, pull.length)
        let speed = drag * (fullSpeed / 100)
        let hand = Self.hand
        var v = speed, z = v * 0.35
        if mode == .bullet {
            v *= 1.2
            z = v * 0.35 * 0.5
        } else if mode == .lob {
            let standard = Flight.distance(speed, speed * 0.35, hand)
            let full = Flight.distance(fullSpeed, fullSpeed * 0.35, hand)
            let ratio = drag >= 100 ? 1 : min(1, standard / max(1, full))
            v = Self.solve(distance: lobRange * ratio, arc: 0.52, height: hand)
            z = v * 0.52
        }
        let cap = mode == .lob ? lobRange : maxRange
        if Flight.distance(v, z, hand) > cap {
            var low = 0.0, high = 1.0
            for _ in 0..<24 {
                let mid = (low + high) / 2
                if Flight.distance(v * mid, z * mid, hand) > cap { high = mid }
                else { low = mid }
            }
            v *= low
            z *= low
        }
        return Flight(ground: origin, heading: pull.unit.rotated(degrees: error),
                      speed: v, vertical: z, height: hand)
    }
}

// Input remains in screen space throughout the dropback and camera pan.
struct Pull {
    let anchor: Point
    private(set) var vector = Point.zero
    private(set) var armed = false
    private(set) var mode = PassMode.normal
    init(at p: Point) { anchor = p }

    mutating func move(_ touch: Point) {
        vector = anchor - touch
        if vector.length > 20 { armed = true }
    }
    mutating func cycle(extended: Bool) {
        if armed { mode = mode.cycled(extended: extended) }
    }
    var keeper: Bool {
        vector.length < 20 || vector.unit.x < cos(100 * Double.pi / 180)
    }
    mutating func lift(_ touch: Point) {
        // When there was no held aim, the lift itself supplies the flick.
        // Otherwise keep the previously held point, even if lift rolled forward.
        if !armed { move(touch) }
    }
}

struct Route {
    var points: [Point]
    var continuesDownfield: Bool
    var name = ""
}

// Only the four named WR/TE routes participate. Keep a target per player
// for the life of the snap, including replay frames. In these coordinates
// positive y points up and the offense always travels toward increasing x.
struct RouteExtension {
    private var lastMove = Point.zero
    private var movedAt = 0
    private var started = 0
    private(set) var phase = 0
    private(set) var target: Point?

    mutating func steer(_ runner: inout Runner, route: Route, tick: Int, slot: Int,
                        formation: Int, line: Double, qb: Point, defenders: [Runner], acceleration: Double) {
        let p = runner.pos, name = route.name
        if target == nil {
            if (p-lastMove).length > 9 { lastMove = p; movedAt = tick }
            let stalled = tick-movedAt > 42
            let quick = name.contains("comeback") || name == "hitch"
            let missing = route.points.count < 2
            if missing && tick <= 270 && !(tick > 84 && stalled) { return }
            runner.advanceCut(route,radius:9)
            let unfinished = runner.waypoint < route.points.count
            if unfinished && !(stalled && tick > (quick ? 90:144)) {
                runner.chase(route.points[runner.waypoint],acceleration:acceleration*0.91)
                return
            }
            if (unfinished || missing) && ["drag","mesh_low","mesh_high","quick_slant","slant","slant2",
                                          "dig1","dig2","dig3","deep_over"].contains(name) {
                let far = (route.points.first?.y ?? p.y) >= 240 ? 104.0:376.0
                if abs(p.y-far) > 20 { phase = -1; target = Point(p.x,far) }
            }
        }
        let inside = p.y >= 240 ? -1.0:1.0
        let deep = (route.continuesDownfield && name != "sluggo") || name == "bender"
        if deep && p.x < 2463 {
            let bend = name == "post" && abs(p.y-240)>24 ? 48*inside:0
            target = Point(min(2485,p.x+115),min(382,max(98,p.y+bend)))
        } else {
            if let mark = target {
                let gap = (mark-p).length
                if gap < 22 || (phase >= 0 && tick-started > 108 && gap < 90) {
                    phase += 1; target = nil
                }
            }
            if target == nil {
                let depth = p.x-line, wide = slot == 0 || slot == 3
                let closest = defenders.min { ($0.pos-p).length < ($1.pos-p).length }?.pos
                let delta = closest.map { p-$0 } ?? Point(999,0)
                let offset: Point
                switch phase%4 {
                case 0:
                    if min(p.y-82,398-p.y) < 52 && ["out1","out2","out3","inout","smash","flat"].contains(name) {
                        let number = [9,8,7,11][slot]
                        offset = (formation*37+number*13)%10 < 5 ? Point(8,inside*105):Point(85,inside*10)
                    } else if ["curl","comeback","short_comeback","hitch"].contains(name) {
                        offset = Point(-16,inside*95)
                    } else if wide && depth > 115 {
                        offset = Point(-min(96,max(45,depth-45)),inside*30)
                    } else { offset = Point(0,inside*96) }
                case 1:
                    let away = delta.y > 0 ? 1.0:-1.0
                    let room = away > 0 ? p.y < 333:p.y > 147
                    let cross = delta.length < 96 && room ? away:inside
                    offset = Point(-6,cross*(wide ? 105:120))
                case 2:
                    offset = Point(depth > 70 ? -72:-25,0.55*min(65,max(-65,qb.y-p.y))+inside*22)
                default:
                    let space = delta.length < 115 ? min(28,max(-28,delta.y)):0
                    offset = Point(5,inside*85+space)
                }
                started = tick
                target = Point(min(2485,max(115,line+18,p.x+offset.x)),min(382,max(98,p.y+offset.y)))
            }
        }
        if let mark = target { runner.chase(mark,acceleration:acceleration*0.85) }
    }
}

// The offense runs toward +X in both camera directions. Reference screen Y
// increases downward, so its first (upper) candidate has positive Y here.
struct CarrierRead {
    let context: PlayContext
    private(set) var lane: Double?
    private var scanAt = 0, expires = 0, slowUntil = 0
    private(set) var brake = false
    init(_ context: PlayContext) { self.context = context }

    mutating func aim(at pos: Point, line: Double, age: Int, defenders: [Runner]) -> Point {
        // Compare integer tick-milliseconds so 245, 390 and 420 ms never
        // round down or depend on the display's refresh rate.
        let now = age*1000
        let protect = context.pace == .protect
        if context.pace == .hurry {
            let blocked = defenders.contains {
                let dx = $0.pos.x-pos.x
                return dx > 0 && dx < 92 && abs($0.pos.y-pos.y) < 36
            }
            let urgent = context.seconds <= 15
            if !blocked {
                lane = pos.y; expires = 0; scanAt = now+245*60
                return Point(1,0)
            }
            if now >= (urgent ? 275:550)*60 && pos.x-line >= (urgent ? 50:80) {
                let side = pos.y > 240 ? 422.0:58.0
                lane = side; expires = now+240*60; scanAt = now+245*60
                return Point(105,max(-75,min(75,side-pos.y))).unit
            }
        }
        if protect && abs(pos.y-240) > 110 {
            let center = min(330,max(150,pos.y))
            lane = center; scanAt = now+245*60; expires = scanAt
            return Point(110,center-pos.y).unit
        }
        if now >= scanAt {
            scanAt = now+245*60
            let threat = defenders.contains {
                let dx = $0.pos.x-pos.x
                return dx > -14 && dx < 100 && abs($0.pos.y-pos.y) < 47
            }
            if threat {
                var best = -Double.infinity, target = pos.y
                for offset in [58.0,0,-58] {
                    let y = max(protect ? 142:103,min(protect ? 338:377,pos.y+offset))
                    var nearest = 125.0
                    for d in defenders {
                        let dy = y-(d.pos.y+d.velocity.y*8)
                        nearest = min(nearest,hypot((pos.x+74-d.pos.x)*0.9,dy))
                    }
                    let stays = lane.map { abs(y-$0) < 12 } ?? false
                    let score = nearest-abs(y-pos.y)*0.18+(stays ? 10:0)
                    if score > best { best = score; target = y }
                }
                if abs(target-pos.y) >= 22 && (lane.map { abs(target-$0) >= 22 } ?? true) {
                    brake = true; slowUntil = now+420*60
                }
                lane = target; expires = now+390*60
            } else if now >= expires { lane = pos.y }
        }
        return Point(120,max(-54,min(54,(lane ?? pos.y)-pos.y))).unit
    }

    mutating func limit(_ v: Point, cap: Double, age: Int) -> Point {
        guard cap > 0 else { return v }
        let vx = brake ? v.x*0.1:v.x
        brake = false
        let f = abs(v.y) <= 0.015 ? 0:min(1,abs(v.y)/(cap*0.55))
        let maxX = cap * (age*1000 < slowUntil ? 0.48:1-0.52*f)
        return Point(max(-maxX,min(maxX,vx*(1-0.05*f))),
                     max(-cap*0.54,min(cap*0.54,v.y*(1-0.08*f))))
    }
}

struct Runner {
    var pos: Point
    var velocity = Point.zero
    var waypoint = 1
    var facing = 1.0
    var stride = 0.0
    init(_ p: Point, facing: Double = 1) { pos = p; self.facing = facing }

    mutating func launchDive(_ v: Point) {
        velocity = v
        if abs(v.x) > 0.1 { facing = v.x > 0 ? 1 : -1 }
    }

    mutating func chase(_ target: Point, acceleration: Double, adjustingToBall: Bool = false) {
        let d = target - pos
        let fraction = adjustingToBall ? min(1, max(0.25, d.length / 40)) : min(1, d.length / 16)
        let force = d.unit * (acceleration * fraction)
        velocity = (velocity + Point(force.x, force.y * 0.75)) * 0.94
        pos = pos + velocity
        updateStride()
    }

    // Run sprites have six frames at 8 fps. GameMaker slows their image
    // clock below walking speed and starts a fresh cycle from a standstill.
    var runFrame: Int { Int(stride * 8 / 60) % 6 }
    mutating func updateStride() {
        let speed = velocity.length
        stride = speed < 0.1 ? 0 : stride + min(1,speed)
        if abs(velocity.x) > 0.1 { facing = velocity.x > 0 ? 1 : -1 }
    }

    // A runner can cross the plane of a cut outside the arrival circle.
    // Turn onto the next leg instead of looping back to a missed dot.
    mutating func advanceCut(_ route: Route, radius: Double) {
        while waypoint < route.points.count {
            let gap = route.points[waypoint]-pos
            let leg = (route.points[waypoint]-route.points[waypoint-1]).unit
            let crossed = gap.x*leg.x+gap.y*leg.y <= 0
            guard gap.length <= radius || (crossed && gap.length < 32) else { break }
            waypoint += 1
            if waypoint < route.points.count {
                let next = (route.points[waypoint]-route.points[waypoint-1]).unit
                let alignment = leg.x*next.x+leg.y*next.y
                if alignment < 0.45 { velocity = velocity*max(0.28,0.53+alignment*0.24) }
            }
        }
    }
    mutating func follow(_ route: Route, acceleration: Double) {
        advanceCut(route,radius:13)
        if waypoint < route.points.count {
            chase(route.points[waypoint], acceleration: acceleration)
        } else if let end = route.points.last {
            chase(route.continuesDownfield ? Point(2440, end.y) : end, acceleration: acceleration)
        }
    }
}

// passConcepts, expandedConceptGroup, formationPoints and customRoutePoints
// in offense-rework.js. Convert the original downward Y axis to SpriteKit.
enum Playbook {
    static let formations = ["Spread Gun","Trips Shotgun","Ace / Singleback","Pistol H-Back",
                             "Spread Empty","Gun Bunch","I-Form Flex","Gun Stack",
                             "Pistol Sniffer","Empty Double Stack"]
    static let templates: [(name:String,group:Int,weight:Int,pattern:String)] = [
        ("Verticals", 2, 7, "streak seam seam streak"),
        ("Post dig", 2, 7, "post dig1 slant flat"),
        ("Flood", 1, 7, "streak out3 flat drag"),
        ("Slants", 0, 7, "quick_slant quick_slant quick_slant quick_slant"),
        ("Drive", 1, 7, "dig2 drag streak flat"),
        ("Stick", 0, 7, "hitch out1 slant flat"),
        ("Bench", 0, 7, "out2 out1 out2 out1"),
        ("Spacing", 0, 7, "spacing_sit spacing_sit spacing_sit flat"),
        ("Mesh", 1, 7, "mesh_low mesh_high out2 corner"),
        ("Quick outs", 0, 2, "out1 out2 slant drag"),
        ("Curl flat", 0, 7, "dig1 flat drag slant"),
        ("Levels", 1, 7, "dig1 dig3 flat drag"),
        ("Comeback", 1, 7, "comeback flat slant drag"),
        ("Vertical mix", 2, 2, "streak post corner dig2"),
        ("Shallow cross", 1, 7, "drag dig2 streak flat"),
        ("Mesh sit", 0, 2, "mesh_low mesh_high hitch out2"),
        ("Slant flat", 0, 7, "quick_slant flat quick_slant hitch"),
        ("Smash", 1, 7, "smash hitch drag flat"),
        ("Scissors", 2, 7, "corner post out1 drag"),
        ("Double move", 1, 2, "sluggo inout drag hitch"),
        ("Snag", 1, 7, "corner short_comeback flat quick_slant"),
        ("Dagger", 2, 7, "seam dig2 drag hitch"),
        ("Whip", 0, 2, "inout quick_slant out1 drag"),
        ("Drive mesh", 1, 2, "mesh_low mesh_high dig1 flat"),
        ("Sail", 1, 7, "streak corner flat drag"),
        ("Quick game", 0, 2, "short_comeback quick_slant out1 drag"),
        ("Quick stick out", 0, 2, "short_comeback out1 flat quick_slant"),
        ("Double speed out", 0, 2, "out1 out1 quick_slant flat"),
        ("Double quick slant", 0, 7, "quick_slant quick_slant out1 drag"),
        ("Short snag", 0, 2, "short_comeback quick_slant out2 flat"),
        ("Slant return", 0, 2, "quick_slant slant inout flat"),
        ("Quick spacing", 0, 7, "spacing_sit spacing_sit spacing_sit out1"),
        ("Angle spacing", 0, 2, "short_comeback angle quick_slant flat"),
        ("Quick cross out", 0, 2, "drag out1 out2 short_comeback"),
        ("Quick cross flat", 0, 2, "drag quick_slant flat dig1"),
        ("Quick drive", 0, 2, "drag slant out1 flat"),
        ("Double flat", 0, 2, "flat flat quick_slant short_comeback"),
        ("Quick bench", 0, 7, "out1 out2 quick_slant flat"),
        ("Quick dig out", 0, 2, "dig1 quick_slant out1 flat"),
        ("Shallow whip", 0, 2, "inout drag flat short_comeback"),
        ("Quick return", 0, 2, "inout short_comeback quick_slant out1"),
        ("Short curl cross", 0, 2, "dig1 short_comeback drag out1"),
        ("Slant out switch", 0, 2, "slant slant2 out1 out2"),
        ("Double short out", 0, 2, "out1 out1 short_comeback drag"),
        ("Quick pivot", 0, 2, "inout out1 flat quick_slant"),
        ("Short cross levels", 0, 2, "drag dig1 short_comeback flat"),
        ("Bench cross", 1, 2, "out2 out3 drag flat"),
        ("Bench return", 1, 2, "out2 out3 short_comeback quick_slant"),
        ("Dig flat", 1, 2, "dig1 dig2 flat short_comeback"),
        ("Dig out", 1, 2, "dig1 dig2 out1 drag"),
        ("Double dig", 1, 2, "dig2 dig2 quick_slant flat"),
        ("Deep levels", 1, 2, "dig3 dig1 dig2 flat"),
        ("Levels cross", 1, 2, "dig2 dig1 drag out2"),
        ("Cross comeback", 1, 2, "comeback drag out1 flat"),
        ("Comeback levels", 1, 2, "comeback dig2 short_comeback flat"),
        ("Curl dig", 1, 2, "dig2 dig1 out2 flat"),
        ("Curl drag", 1, 2, "dig1 dig2 drag out2"),
        ("Corner flat", 1, 2, "corner out1 flat drag"),
        ("Corner curl", 1, 2, "corner dig1 out2 drag"),
        ("Corner slant", 1, 2, "corner slant out2 short_comeback"),
        ("Corner dig", 1, 2, "corner dig1 out1 quick_slant"),
        ("Double corner", 1, 2, "corner corner out1 flat"),
        ("Post flat", 1, 2, "post out2 flat drag"),
        ("Post curl", 1, 2, "post dig1 out1 drag"),
        ("Post cross", 1, 2, "post drag dig1 out2"),
        ("Post out", 1, 2, "post out3 quick_slant flat"),
        ("Sail cross", 1, 2, "corner out3 drag short_comeback"),
        ("Sail return", 1, 2, "smash inout out3 drag"),
        ("Split levels", 1, 2, "dig3 out3 short_comeback drag"),
        ("Split outs", 1, 2, "out3 out2 dig1 quick_slant"),
        ("Return drive", 1, 2, "inout dig1 drag flat"),
        ("Return corner", 1, 2, "inout corner out2 quick_slant"),
        ("Double return", 1, 2, "inout inout dig1 flat"),
        ("Cross switch", 1, 2, "slant2 drag dig2 short_comeback"),
        ("Slant dig switch", 1, 2, "slant2 dig2 out3 flat"),
        ("Staggered cross", 1, 2, "drag dig3 out1 quick_slant"),
        ("Post streak", 2, 2, "post streak out2 flat"),
        ("Deep over", 2, 2, "post dig3 drag flat"),
        ("Deep scissors", 2, 2, "post corner dig1 flat"),
        ("Double post", 2, 7, "post post out2 drag"),
        ("Vertical dig", 2, 2, "streak dig3 out2 short_comeback"),
        ("Vertical out", 2, 2, "streak out3 post flat"),
        ("Sluggo cross", 2, 2, "sluggo dig2 drag flat"),
        ("Sluggo corner", 2, 2, "sluggo corner out1 quick_slant"),
        ("Double move deep", 2, 2, "sluggo corner out2 flat"),
        ("Deep comeback", 2, 2, "streak comeback dig2 drag"),
        ("Y cross", 1, 7, "deep_over streak flat post"),
        ("Yankee", 2, 7, "post deep_over drag flat"),
        ("Hoss", 1, 7, "hitch seam hitch seam"),
        ("Ohio", 1, 7, "streak out2 hitch drag"),
        ("China", 1, 7, "china corner hitch flat"),
        ("Post wheel", 2, 7, "post wheel hitch drag"),
        ("Curl wheel", 1, 7, "dig1 wheel slant flat"),
        ("Slant wheel", 1, 7, "quick_slant wheel hitch drag"),
        ("Switch verts", 2, 7, "switch_inside switch_outside streak seam"),
        ("Divide", 2, 7, "streak bender seam streak"),
        ("Slot fade", 1, 7, "hitch fade quick_slant flat"),
        ("All hitches", 0, 7, "hitch hitch hitch hitch"),
        ("All curls", 0, 7, "dig1 dig2 dig1 dig2"),
        ("Follow", 1, 7, "drag dig1 streak flat"),
        ("Texas", 1, 7, "angle streak out2 hitch"),
        ("Seam comeback", 1, 7, "comeback seam quick_slant flat"),
        ("Hank", 0, 7, "dig1 flat spacing_sit drag"),
    ]

    static func choose(down: Int, need: Int, yard: Int, avoiding: Int = -1,
                       calls: CoverageHistory = CoverageHistory(), level: Int = 1) -> Int {
        let mix: [Int]
        if yard >= 92 { mix = [58,42,0] }
        else if down>=3 && need<=2 { mix = [52,38,10] }
        else if down>=3 && need>=8 { mix = [26,48,26] }
        else if down==2 && need<=3 { mix = [38,43,19] }
        else if need<=4 { mix = [45,42,13] }
        else if need>=12 { mix = [30,46,24] }
        else { mix = [40,45,15] }
        let roll = Int.random(in:0..<100)
        let group = roll < mix[0] ? 0 : (roll < mix[0]+mix[1] ? 1:2)
        let choices = templates.indices.filter { templates[$0].group==group && $0 != avoiding }
        let weights = choices.map { Double(templates[$0].weight)*calls.bias(templates[$0].pattern,level:level) }
        var pick = Double.random(in:0..<weights.reduce(0,+))
        for (i,weight) in zip(choices,weights) {
            pick -= weight
            if pick < 0 { return i }
        }
        return choices[0]
    }

    // Match the three remaining eligibles by minimum lateral cost. Slots
    // 4/5 are outside backers, 2 is the middle backer. Keep this map fixed
    // through the flight even when two routes cross.
    static func underneath(_ starts: [Point], slot: Int, middle: Double) -> [Int] {
        let options = [slot,2,4]
        var best = options, cost = Double.infinity
        for high in options {
            for low in options where low != high {
                let center = slot+6-high-low
                var sum = abs(starts[high].y-middle-76)+abs(starts[low].y-middle+76)
                sum += abs(starts[center].y-middle)
                sum += center == slot ? 24:-12
                if center == 4 { sum -= 28 }
                if sum < cost { cost = sum; best = [high,low,center] }
            }
        }
        return best
    }

    static func alignment(_ set: Int,_ line: Double,_ flipped: Bool) -> (qb:Point,back:Point,eligible:[Point]) {
        func spot(_ depth: Double,_ across: Double) -> Point {
            Point(line-depth,240 + (flipped ? -across:across))
        }
        var qb = spot(80,0), back = spot(120,58)
        var wr = [spot(20,145),spot(20,95),spot(20,-145)]
        var tight = spot(10,46)
        switch set {
        case 0: tight = spot(10,-46)
        case 1:
            wr = [spot(18,78),spot(25,105),spot(32,132)]
            back = spot(120,-52); tight = spot(10,-64)
        case 2,6:
            qb = spot(28,0); back = spot(140,0)
            if set==6 { tight = spot(60,0) }
        case 3,8:
            qb = spot(60,0); back = spot(140,0)
            if set==8 { tight = spot(30,18) }
        case 4: back = spot(120,-52); tight = spot(34,-48)
        case 5:
            wr = [spot(18,78),spot(31,100),spot(18,122)]; tight = spot(42,-60)
        case 7:
            wr = [spot(15,100),spot(35,100),spot(20,-150)]; tight = spot(10,-46)
        case 9:
            wr = [spot(20,-150),spot(17,120),spot(37,120)]
            back = spot(120,-52); tight = spot(34,54)
        default: break
        }
        let low = wr.map { $0.y }.min()!, high = wr.map { $0.y }.max()!
        let shift = max(0,104-low) + min(0,376-high-max(0,104-low))
        for i in wr.indices { wr[i].y += shift }
        return (qb,back,[wr[0],wr[1],tight,wr[2]])
    }

    static func routes(_ index: Int,_ line: Double,_ starts: [Point]) -> [Route] {
        let roles = templates[index].pattern.split(separator:" ").map(String.init)
        var lanes = [Double]()
        return (0..<4).map { i in
            var points = [starts[i]]
            let name = roles[i], y = starts[i].y
            let inside = y>=240 ? -1.0:1.0, far = y>=240 ? 104.0:376.0
            let near = y>=240 ? 383.0:97.0, room = abs(y-near)
            func inward(_ amount: Double) -> Double { y+inside*min(amount,abs(far-y)) }
            func outside(_ amount: Double) -> Double { y-inside*min(amount,room) }
            func add(_ d: Double,_ yy: Double) {
                let p = Point(min(2485,line+max(0.75,d)*20),min(386,max(94,yy)))
                if (p-points.last!).length >= 3 { points.append(p) }
            }
            var vertical = false
            switch name {
            case "deep_over": add(4.5,y); add(7,inward(52)); add(9.5,far)
            case "wheel": add(1.25,outside(38)); add(3,near); add(12,near); vertical = true
            case "switch_inside","switch_outside":
                let yy = name=="switch_inside" ? inward(42):outside(42)
                add(2,yy); add(12,yy); vertical = true
            case "fade": add(2.5,outside(20)); add(13,outside(40)); vertical = true
            case "angle": add(1,outside(25)); add(3.5,inward(48)); add(6,inward(95))
            case "bender": add(4.5,y); add(11,inward(65))
            case "china": add(2.5,y); add(4.5,inward(65)); add(5.5,inward(110))
            case "spacing_sit": add(2.5,y); add(3.25,inward(60))
            case "flat": add(1,outside(18)); add(2,outside(70))
            case "out1","out2","out3":
                let d = name=="out1" ? 2.75:(name=="out2" ? 4.75:7)
                add(d,y); add(d,room<24 ? inward(36):outside(65))
            case "dig1","dig2","dig3":
                let d = name=="dig1" ? 3.75:(name=="dig2" ? 5.75:8)
                add(d,y); add(d,far)
            case "streak","seam": add(name=="seam" ? 12:16,y); vertical = true
            case "post": add(4.5,y); add(12,inward(110)); vertical = true
            case "corner": add(4,y); add(10,room<24 ? inward(40):outside(90))
            case "comeback","short_comeback":
                let short = name=="short_comeback", distance = name=="short_comeback" ? 26.0:30.0
                add(short ? 3.25:5,y); add(short ? 2.25:3.5,room>=12 ? outside(distance):inward(distance))
            case "hitch": add(2.75,y); add(2.25,inward(45))
            case "inout": add(1.75,y); add(3.25,inward(35)); add(3.75,outside(42))
            case "drag": add(1.75,inward(32)); add(1.75,far)
            case "quick_slant","slant","slant2":
                let a = name=="quick_slant" ? 0.75:(name=="slant" ? 1.25:2)
                let b = name=="quick_slant" ? 3.0:(name=="slant" ? 4:5)
                add(a,y); add(b,inward(78)); add(b+2,far)
            case "sluggo": add(0.75,y); add(3,inward(48)); add(12,inward(48)); vertical = true
            case "smash": add(4,y); add(8,room<24 ? inward(42):outside(74))
            case "mesh_low","mesh_high":
                let d = name=="mesh_low" ? 2.5:4.25
                add(d,inward(26)); add(d,far)
            default: preconditionFailure("Unknown pass route")
            }
            if vertical, let last = points.last {
                if lanes.contains(where:{abs($0-last.y)<18}) {
                    points[points.count-1].y = min(386,max(94,last.y+inside*25))
                }
                lanes.append(points.last!.y)
            }
            return Route(points:points,continuesDownfield:vertical,name:name)
        }
    }
}

// catching.js uses one roll per pass. Breakup odds apply only after a
// missed interception. The selected defender has a separate jump window.
struct BallSkills {
    let level: Int
    init(_ level: Int) { self.level = max(0,min(3,level)) }
    func closeEnough(mine: Double, theirs: Double, jumping: Bool) -> Bool {
        let slack = [10.0,8,7,6][level]
        let extra = jumping ? [6.0,6,5,5][level] : 0
        return mine <= theirs + slack + extra
    }
    func result(contested: Bool, jumping: Bool, roll: Double) -> PassingDrill.Outcome? {
        let pick: Double
        let breakup: Double
        if contested {
            pick = jumping ? [0.35,0.30,0.25,0.20][level] : [0.20,0.15,0.12,0.10][level]
            breakup = [0.45,0.42,0.40,0.38][level]
        } else {
            pick = 0.60 * [1.0,0.9,0.75,0.6][level]
            breakup = [1.0,0.95,0.85,0.70][level]
        }
        if roll < pick { return .pick }
        if roll < pick + (1-pick)*breakup { return .breakup }
        return nil
    }
}

// Native kickoff coordinates face toward increasing X for the returner.
// The kick travels from the other team's 35 toward the near end zone.
struct Kickoff {
    static let tee = Point(1600,240)
    let contact: Int
    private(set) var ball = tee
    private(set) var height = 1.0
    private var velocity: Point
    private var vertical: Double
    var blockers = [Runner]()
    // Slot numbers on the two units are independent. A free escort can
    // pursue the same opponent as a teammate until one makes contact.
    static let starts = [Point(1280,360),Point(1280,310),Point(1280,260),Point(1280,180),Point(1280,120),
                         Point(1080,340),Point(1080,220),Point(1080,130),Point(880,340),Point(880,140)]
    static let lanes = [400.0,370,340,310,280,200,170,140,110,80]
    static let offsets = [Point(280,80),Point(320,50),Point(320,0),Point(320,-50),Point(280,-80),
                          Point(220,35),Point(260,0),Point(220,-35),Point(140,10),Point(140,-10)]
    struct Rating {
        var acceleration: Double, power: Double, limit: Double
        init(_ traits: [Int]?, coverage: Bool, slot: Int, edge: Int) {
            let speed = traits.map { 0.78+0.044*Double($0[2]) } ?? 1
            let strength = traits.map { 0.73+0.052*Double($0[1]) } ?? 1
            let skill = traits.map { 0.84+0.025*Double($0[0]) } ?? 1
            acceleration = (coverage ? 0.112:0.105)*speed
            power = (coverage ? 2.6:2.65)*strength
            limit = Double(max(18,min(33,26+(coverage ? 0:edge))))*Double(3+slot%3)*skill
        }
    }
    var escorts = [Rating](), pursuit = [Rating]()
    var reversed = false
    private(set) var partner = [Int](repeating:-1,count:10)
    private(set) var down = [Int](repeating:0,count:10)
    private var closest = [Int](repeating:-1,count:10)
    private var strain = [Double](repeating:0,count:10)
    private var resistance = [Double](repeating:0,count:11)
    var received: Point?
    var leftEndZone = false

    init(strength: Int, skill: Int, power: Int, aim: Int, edge: Int = 0,
         blockers traits: [[Int]] = [], defenders: [[Int]] = []) {
        let rate = 1.4-0.05*Double(max(1,min(10,skill)))
        let target = Double(max(39,min(55,power)))
        // Trigger on crossing the target, even when an increment skips an integer.
        let rise = ceil((target-20)/rate)
        contact = Int(rise)+18
        let speed = (50+min(55,20+rise*rate))*(0.065+0.001235*Double(max(1,min(10,strength))))
        velocity = Point(90-Self.tee.x,Double(aim)).unit*(0.7*speed)
        vertical = 0.4*speed+2.2
        blockers = Self.starts.map { Runner($0) }
        for i in 0..<10 {
            escorts.append(Rating(i < traits.count ? traits[i]:nil,coverage:false,slot:i,edge:edge))
            pursuit.append(Rating(i < defenders.count ? defenders[i]:nil,coverage:true,slot:i,edge:edge))
        }
        pursuit.append(Rating(nil,coverage:true,slot:10,edge:edge))
        pursuit[10].acceleration = 0.085
    }

    mutating func step() {
        velocity = velocity*0.9995
        vertical -= 0.03
        ball = ball+velocity
        height += vertical
    }

    var target: Point {
        var f = self
        repeat { f.step() } while f.height > 24 || f.vertical > 0
        return Point(max(105,f.ball.x),max(74,min(406,f.ball.y)))
    }
    var catchable: Bool { vertical < 0 && height <= 24 }

    func escort(_ slot: Int, _ carrier: Point) -> Point {
        let offset = Self.offsets[slot]
        let factor = carrier.x <= 1100 ? 1.0:(reversed ? -0.35:0)
        return carrier+Point(offset.x*factor,offset.y)
    }

    mutating func cover(_ unit: inout [Runner], motion: inout [DefenderMotion],
                        runner: Runner, landing: Point, ticks: Int, level: Int) {
        let live = received != nil
        // Release both halves of a separated pair before refreshing targets.
        for i in partner.indices where partner[i] >= 0 {
            let j = partner[i]
            if motion[j].down > 0 || (unit[j].pos-blockers[i].pos).length > 20 {
                partner[i] = -1
                closest[i] = -1
            }
        }
        var occupied = Set(partner.filter { $0 >= 0 })
        for i in blockers.indices {
            if down[i] > 0 {
                down[i] -= 1
                blockers[i].velocity = blockers[i].velocity*0.81
                blockers[i].pos = blockers[i].pos+blockers[i].velocity
                continue
            }
            let p = blockers[i].pos
            if partner[i] < 0 {
                if ticks%2 == 0 || closest[i] < 0 || occupied.contains(closest[i]) || motion[closest[i]].down > 0 {
                    closest[i] = -1
                    var best = 100.0
                    for j in unit.indices where !occupied.contains(j) && motion[j].down == 0 {
                        let gap = (unit[j].pos-p).length
                        if gap < best { best = gap; closest[i] = j }
                    }
                }
                let j = closest[i]
                if j >= 0 && (unit[j].pos-p).length < (j == 10 ? 5:10) {
                    partner[i] = j
                    occupied.insert(j)
                    if p.x-unit[j].pos.x > 5 {
                        blockers[i].velocity = blockers[i].velocity*0.5
                        unit[j].velocity = unit[j].velocity*0.5
                    } else {
                        blockers[i].velocity = blockers[i].velocity+unit[j].velocity*(pursuit[j].power/5)
                    }
                } else {
                    let aim = live ? (j >= 0 ? unit[j].pos:escort(i,runner.pos)):landing
                    let force = live ? 1.0:(i >= 8 ? 0.75:min(0.9,max(0.5,(landing-p).length/20)))
                    blockers[i].chase(p+(aim-p).unit*24,acceleration:escorts[i].acceleration*force)
                    blockers[i].pos.y = max(76,min(404,blockers[i].pos.y))
                    continue
                }
            }
            let j = partner[i]
            let direction = p.x <= unit[j].pos.x ? 1.0:-1.0
            blockers[i].facing = direction
            unit[j].facing = -direction
            blockers[i].velocity = blockers[i].velocity*0.846
            unit[j].velocity = unit[j].velocity*0.846
            blockers[i].pos = p+blockers[i].velocity-Point(0.05*direction,0)
            unit[j].pos = unit[j].pos+unit[j].velocity+Point(0.05*direction,0)
            strain[i] += pursuit[j].power
            resistance[j] += escorts[i].power*(level == 3 && live ? 0.23:0.15)*(1+Double(level)/12)
            if strain[i] > escorts[i].power*escorts[i].limit {
                down[i] = 100
                strain[i] = 0
                blockers[i].velocity = Point(-1.5*direction,0)
            } else if resistance[j] > pursuit[j].power*pursuit[j].limit {
                motion[j].down = 100
                resistance[j] = 0
                unit[j].velocity = Point(1.5*direction,0)
            } else { continue }
            partner[i] = -1
            closest[i] = -1
        }
        for j in unit.indices where !occupied.contains(j) && motion[j].down == 0 {
            let p = unit[j].pos
            let lead = min(2,(runner.pos-p).length/130)
            let ahead = runner.pos+runner.velocity*lead
            let aim: Point
            if live { aim = Point(ahead.x,min(400,max(80,ahead.y))) }
            else { aim = Point(p.x-landing.x < 20 ? p.x-400:landing.x,j == 10 ? landing.y:p.y) }
            let force = j == 10 ? 1.1:(live || (2...7).contains(j) ? 1.2:1.1)
            unit[j].chase(aim,acceleration:pursuit[j].acceleration*force)
        }
    }
}

// Inputs are sampled in screen space. Gameplay durations use 60 Hz ticks.
enum FieldCamera {
    // s_update_camera uses separate per-frame gains for zoom and tracking.
    static func zoom(_ current: Double, enabled: Bool, aiming: Bool, furthest: Double,
                     seconds: Double, reset: Bool) -> Double {
        guard enabled, !reset else { return 1 }
        let target = aiming ? min(1,max(0.7,furthest*0.003)) : 0.6
        return current+(target-current)*(1-pow(0.975,max(0,seconds)*60))
    }
    // In the normalized rightward world the holder stays at 35% of the
    // viewport. The field transform mirrors the entire view on left drives.
    static func origin(_ current: Double, focus: Double, span: Double, seconds: Double, reset: Bool) -> Double {
        let target = focus - span*0.35
        let gain = reset ? 1 : 1-pow(0.95,max(0,seconds)*60)
        return max(0,min(2600-span,current+(target-current)*gain))
    }
}

struct TouchSequence {
    private var previous: (time: Double, point: Point)?
    // Defensive presses compare view points, offensive taps compare lifts.
    mutating func paired(_ time: Double, at point: Point = .zero) -> Bool {
        if let last = previous, time >= last.time, time-last.time < 0.320, (point-last.point).length < 60 {
            previous = nil
            return true
        }
        previous = (time,point)
        return false
    }
}

struct SkillMove {
    static let stickRadius = 36.0
    static let deadZone = 6.0
    // A drag-to-run flick restores the old heading. In normal play the
    // native manual gesture checks release displacement regardless of age.
    static func flick(_ distance: Double, _ seconds: Double, steering: Bool) -> Bool {
        distance > 20 && seconds >= 0 && (!steering || seconds < 0.160)
    }
    static func fieldInput(_ screenDelta: Point, leftward: Bool) -> Point {
        Point(leftward ? -screenDelta.x:screenDelta.x,screenDelta.y)
    }
    static let stutterTicks = 30 // spr_jockey, four frames at 8 fps
    static let diveTicks = 23    // spr_dive_ball, three frames at 8 fps
    // RBDefense.applySwipe starts with the sample at t=0. The last
    // sample precedes the timeout, including on 30 and 120 Hz displays.
    static let coastTicks = 38     // 620 ms
    static let pursuitTicks = 47   // 780 ms
    static func pursues(_ input: Point, gap: Point) -> Bool {
        let range = gap.length
        guard range > 0, range < 185, input.length > 0 else { return false }
        return (input.x*gap.x + input.y*gap.y)/(input.length*range) > 0.63
    }
    static func stickForce(_ dir: Point, floated: Bool) -> Point {
        // The floating anchor scales any nonzero reversal to full
        // strength before the original six-unit dead zone is applied.
        guard dir.length >= deadZone || (floated && dir.length > 0) else { return .zero }
        let force = floated ? 1.12 : min(1.12,0.85+dir.length/520)
        return dir.unit*(force*(1+0.20*abs(dir.unit.y)))
    }
    static func passChance(_ down: Int, _ yards: Int) -> Double {
        switch down {
        case 1: return yards <= 3 ? 0.47 : 0.78
        case 2: return yards <= 3 ? 0.37 : yards <= 7 ? 0.80 : 0.87
        case 3: return yards <= 3 ? 0.29 : yards <= 6 ? 0.88 : 0.94
        case 4: return yards <= 3 ? 0.23 : yards <= 6 ? 0.89 : 0.95
        default: return 0.78
        }
    }
    static func truckChance(_ difficulty: Int, _ back: Int, _ tackler: Int) -> Double {
        let base = [0.65,0.55,0.40,0.30][min(3,max(0,difficulty))]
        return min(0.85,max(0.10,base+0.05*Double(back-tackler)))
    }
    static func headOn(_ delta: Point) -> Bool {
        delta.x >= -2 && delta.x <= 30 && abs(delta.y) <= 14
    }
    // defense-rework.js solves |gap + v*t| = speed*t. Use the first
    // future meeting, falling back to a short lead if the back is faster.
    static func pursuit(from p: Point, carrier: Point, velocity v: Point,
                        speed: Double, share: Double) -> Point {
        let gap = carrier-p, distance = gap.length, ahead = gap.x < -5
        let lead = min(ahead ? 7.0:12.0,max(0,(distance-20)/13))
        var aim = carrier+v*lead
        if share > 0 && speed > 0 && distance > 20 && v.length >= 0.3 {
            let a = v.x*v.x+v.y*v.y-speed*speed
            let b = 2*(v.x*gap.x+v.y*gap.y)
            let c = gap.x*gap.x+gap.y*gap.y
            var time = Double.infinity
            if abs(a) < 1e-6 {
                if b < 0 { time = -c/b }
            } else if b*b >= 4*a*c {
                let root = sqrt(b*b-4*a*c)
                let first = (-b-root)/(2*a), second = (-b+root)/(2*a)
                if first > 0 { time = first }
                if second > 0 { time = min(time,second) }
            }
            if time.isFinite {
                var meet = carrier+v*min(90,time)
                meet.y = max(72,min(408,meet.y))
                aim = aim + (meet-aim)*share
            }
        }
        if ahead && distance > 20 {
            let hold = v.x < -0.3 && distance > 40 ? max(8,-gap.x-10) : 8
            aim.x = max(aim.x,carrier.x+hold)
        }
        return aim
    }
    static func roll(_ serial: Int,_ slot: Int,_ salt: Int) -> Double {
        var n = UInt32(serial+1) &* 374761393 ^ UInt32(slot+1) &* 668265263 ^ UInt32(salt) &* 1274126177
        n = (n ^ (n >> 13)) &* 1274126177
        return Double(n ^ (n >> 16))/4294967296
    }
    static func lane(among defenders: [Point]) -> Point? {
        for angle in [0.0,35,-35,60,-60] {
            let dir = Point(1,0).rotated(degrees:angle)
            if defenders.allSatisfy({ p in
                let along = p.x*dir.x+p.y*dir.y
                return along < -6 || along > 90 || abs(p.x*dir.y-p.y*dir.x) > 26
            }) { return dir }
        }
        return nil
    }
    static func lunge(_ motion: Point, toward target: Point, cap: Double) -> Point? {
        var v = motion
        if v.length < 0.3 {
            guard target.length > 0 && target.length <= 45 else { return nil }
            v = target.unit * (0.6*cap)
        } else if target.length > 0 && target.length < 70 &&
                    v.unit.x*target.unit.x + v.unit.y*target.unit.y > 0.64 {
            v = target.unit*v.length
        }
        return Point(v.x*1.9, v.y*1.7)
    }
}

// Native slot order: D7, D8, D10, D11, D5, D6, D9. Y increases
// toward the upper sideline. Only the displayed shell sets initial spots.
struct PassAssignments {
    var primary = [Int](repeating:-1,count:7)
    var sample = [Point]()
    var wide = [Int]()
    var lead = [Double]()
    var help = [Int](repeating:-1,count:7)
    var trailing = [Int](repeating:0,count:7)

    mutating func install(_ spots: [Point], middle: Double, scheme: Int, concept: Int) {
        sample = spots
        wide = [0,1,3].sorted { spots[$0].y > spots[$1].y }
        let slot = wide[1]
        var jobs = Playbook.underneath(spots,slot:slot,middle:middle)
        if scheme == 0 {
            // D10 brings pressure. D9 takes the remaining tight end.
            jobs = spots[slot].y >= spots[4].y ? [slot,4,-1]:[4,slot,-1]
        }
        primary = [wide[0],wide[2],jobs[2],-1,jobs[0],jobs[1],scheme == 0 ? 2:-1]
        if lead.isEmpty {
            lead = Playbook.templates[concept].pattern.split(separator:" ").map { name -> Double in
                let route = String(name)
                if ["streak","post","corner","dig"].contains(where: { route.contains($0) }) { return 16 }
                if ["slant","out","flat","screen","hitch","curl"].contains(where: { route.contains($0) }) { return 9 }
                return 12
            }
            lead.append(12)
        }
    }

    func needsRefresh(_ players: [Runner]) -> Bool {
        sample.indices.contains { abs(players[$0].pos.y-sample[$0].y) >= 18 }
    }

    static func deep(_ i: Int, _ call: Int) -> Bool {
        (i == 3 && call > 0) || (i == 6 && (call == 2 || call == 4))
    }

    func zone(_ i: Int, _ call: Int, _ line: Double) -> (point: Point, width: Double) {
        let depth: Double, y: Double, width: Double
        switch call {
        case 1 where i == 3: (depth,y,width) = (220,240,290)
        case 2:
            depth = [40.0,40,50,170,40,40,170][i]
            y = [380.0,100,240,156,330,150,324][i]
            width = [170.0,170,200,168,180,180,168][i]
        case 3:
            depth = [170.0,170,60,210,50,50,40][i]
            let lane = [0,2,-1,1,-1,-1,-1][i]
            y = lane >= 0 ? sample[wide[lane]].y:[240.0,240,240,240,330,150,240][i]
            width = [150.0,150,200,170,175,175,190][i]
        case 4:
            depth = [250.0,250,90,290,90,90,250][i]
            y = [366.0,114,240,198,330,150,282][i]
            width = [105.0,105,205,105,185,185,105][i]
        default: (depth,y,width) = (50,240,170)
        }
        return (Point(min(2320,line+depth),y),width)
    }

    // Re-evaluate help independently of primary ownership. When both
    // safeties qualify, cover distinct threats. The back is not a deep read.
    mutating func read(_ players: [Runner], call: Int, line: Double) {
        var claimed = -1
        for i in [6,3] where Self.deep(i,call) {
            let anchor = zone(i,call,line)
            var best = -Double.infinity
            help[i] = -1
            for j in 0..<4 where j != claimed {
                let r = players[j], gap = abs(r.pos.y-anchor.point.y)
                let projection = r.pos.x+16*max(0,r.velocity.x)
                guard gap <= anchor.width/2+38, projection >= anchor.point.x-55,
                      r.velocity.x >= 0.04 || r.pos.x >= anchor.point.x-18 else { continue }
                let score = projection-0.65*gap
                if score > best { best = score; help[i] = j }
            }
            claimed = help[i]
        }
    }

    func target(_ i: Int, call: Int, line: Double, pos: Point, players: [Runner]) -> (Point,Double) {
        let j = primary[i]
        let anchor = zone(i,call,line).point
        if Self.deep(i,call) {
            guard help[i] >= 0 else { return (anchor,0.92) }
            let r = players[help[i]]
            let shift = [0.0,75,54,82,36][call]
            let x = r.pos.x+10*max(0,r.velocity.x)+(call == 4 ? 52:42)
            let y = anchor.y+max(-shift,min(shift,0.65*(r.pos.y-anchor.y)))
            return (Point(max(anchor.x,x),y),0.92)
        }
        guard j >= 0 else { return (anchor,0.94) }
        let r = players[j]
        if call <= 1 {
            let outside = i != 4 && i != 5
            let minimum = outside && call == 1 ? 40.0:20.0
            var aim = r.pos+r.velocity*lead[j]
            aim.x = max(aim.x,r.pos.x+minimum)
            if outside && r.pos.x-line < 60 && r.velocity.x >= 0 { aim.x = max(aim.x,pos.x) }
            return (aim,0.94)
        }
        let wr = j != 2 && j != 4
        var aim = r.pos+r.velocity*(wr ? 14:9)
        aim.x += wr ? 18:8
        if line < 2000 { aim.x = max(anchor.x,aim.x) }
        return (aim,0.98)
    }

    static func force(_ distance: Double, cap: Double) -> Double {
        distance < 7 ? 0:min(cap,max(0.22,distance/36))
    }
}

struct DefenderMotion {
    var jump = 0, dive = 0, down = 0
    var missedDive = false
    var underneathAt: Int?
    var confirmed = false
    mutating func leverage(_ r: Runner, tick: Int, goal: Bool) -> Point {
        let vx = r.velocity.x, vy = r.velocity.y
        if vx > 0.14 { underneathAt = nil; confirmed = false }
        if vx < -0.10 {
            if let start = underneathAt { confirmed = tick-start >= 9 }
            else { underneathAt = tick }
        }
        let toward = 240-r.pos.y
        let x: Double, y: Double
        if vx < -0.10 && confirmed {
            x = r.pos.x+vx*5+(goal ? 6:10)
            y = r.pos.y+vy*5+max(-8,min(8,toward))
        } else if vx > 0.14 || vx < -0.10 {
            x = r.pos.x+max(vx*8+(goal ? 18:28),goal ? 24:46)
            y = r.pos.y+vy*8+max(-9,min(9,toward))
        } else {
            x = r.pos.x+(goal ? 16:30)
            y = r.pos.y+vy*6+max(-12,min(12,toward))
        }
        return Point(min(2485,max(115,x)),max(80,min(400,y)))
    }
    var chaseSpeed = 0.0
    var jumpTried = false
    static func runDelay(base: Int, stamina: Double, qb: Bool, roll: Double, scale: Double) -> Int {
        guard base > 0 else { return 0 }
        let fatigue = (10-min(10,max(1,stamina)))*(qb ? 2.3:2)
        return Int(((Double(base)+fatigue+roll*7).rounded()*scale).rounded())
    }
    static func reaction(skill: Double, stamina: Double) -> Int {
        max(24,min(32,Int((33-0.55*skill-0.35*stamina).rounded())))
    }
    mutating func close(_ runner: inout Runner, from start: Point, gap: Point, speed: Double,
                        rating: Double, extreme: Bool, userTeam: Bool) {
        let v = runner.velocity, pace = v.length, high = extreme && userTeam
        guard gap.x >= 3, pace >= 0.1, (v.x*gap.x+v.y*gap.y)/(pace*gap.length) >= 0.55 else {
            chaseSpeed = 0; return
        }
        let ratio = (high ? 1.10:extreme ? 1.04:1.06)+rating*0.006
        let limit = min(high ? 3.45:extreme ? 3.05:3.2,speed*ratio)
        chaseSpeed = min(max(pace,limit),max(pace,chaseSpeed)+(high ? 0.075:0.035))
        runner.velocity = v.unit*chaseSpeed
        runner.pos = start+runner.velocity
    }
    var brake = 0, cooldown = 0, planted = false
    // defense-rework.js tackleBreakdown. A crossing runner forces the
    // plant, otherwise the defender gets one decision per rush.
    mutating func plant(_ runner: inout Runner, gap: Point, velocity: Point, run: Bool,
                        roll: Double, duration: Double) -> Bool {
        let v = runner.velocity, distance = gap.length, speed = v.length
        if run && (distance <= 20 || gap.x >= 0) { brake = 0 }
        if brake > 0 {
            brake -= 1
            runner.velocity = run ? Point(v.x*0.86,v.y*0.90):v*0.82
        } else {
            cooldown = max(0,cooldown-1)
            guard gap.x < -7 else { return false }
            let closing = (v.x*gap.x+v.y*gap.y)/distance
            if run {
                let crossing = abs(gap.y) > 15 && v.x < -0.15 && -gap.x+(v.x-velocity.x)*6 < 6
                guard !planted, speed >= 0.8, distance > 24, distance <= min(65,max(35,speed*15+12)),
                      crossing || (closing >= 0.55 && abs(gap.y) > 15) else { return false }
                planted = true
                guard crossing || roll < 0.50 else { return false }
                brake = 3+Int(duration*4)
                runner.velocity = Point(v.x*0.72,v.y*0.82)
            } else {
                guard speed >= 0.85, closing >= 0.8, abs(gap.y) <= 70,
                      distance <= min(82,max(28,speed*18+8)), cooldown == 0 else { return false }
                brake = 3; cooldown = 18
                runner.velocity = v*0.70
            }
        }
        runner.pos = runner.pos+runner.velocity
        runner.updateStride()
        return true
    }

    var busy: Bool { jump+dive+down > 0 }
}

// Each of the four rushers has his own engagement. Only a released
// rusher can pursue. Positions are shared by hit detection and replay.
// Base ratings are frozen at the snap. The two factors on a lineman's
// resistance are intentional (strength × tackle limit). Only the defender's
// accumulated contact changes, never the underlying roster attributes.
struct PassBlock {
    let resistance: Double, drive: Double
    init(skill: Int, power: Int, defender: ContactRating, level: Int) {
        let hands = FieldRatings.curve(skill), strength = FieldRatings.curve(power)
        let base = (3+0.4*strength)*(0.8+0.04*hands)*0.275
        let limit = (24+2*hands)*2.5
        let index = min(3,max(0,level))
        let boost = [1.40,1.83,2.14,2.03][index]
        let scale = 0.8*(1+(boost-1)*(1+0.05*((hands+strength)/2-5)))
        resistance = base*limit*scale*scale
        // Native four-lane pressure calibration. These rates convert DL
        // contact to wear per simulation tick, not a deadline for the QB.
        drive = defender.force * [0.35,0.68,1.44,2.00][index]
    }
}

struct LineBattle {
    var blocker: Runner
    var rusher: Runner
    let lane: Double
    var release: Int
    var free = false
    var beaten = false
    private var drive = 0.0
    private var runTicks = 0
    private(set) var wear = 0.0
    private let leverage: Double
    init(_ i: Int, _ x: Double, _ y: Double, _ pressure: Int, _ concept: Int) {
        lane = [-28.0,-14,14,28][i]
        blocker = Runner(Point(x-17,y+lane))
        rusher = Runner(Point(x+17,y+lane),facing:-1)
        let first = concept%2 == 0 ? 0 : 3
        leverage = (i == first ? 1.12:0.91) + Double((concept*17+i*7)%11)*0.012
        release = max(58,pressure - (i == first ? 78:12) + (i*7)%13)
    }
    mutating func move(tick: Int, line: Double, center: Double, ball: Point, run: Bool, pass: Bool, rush: Double = 0.116,
                       protection: PassBlock? = nil, noise: Double = 0, lead: Point = .zero) {
        if !free {
            if run { runTicks += 1 }
            let runLimit = (abs(lane)>20 ? 112:134) + (release%34)
            // Carry the pocket forward from the last contact point on a
            // catch or keeper. A change of possession state is not a new snap.
            let shed: Bool
            if let block = protection {
                // Centers begin 34 units apart. Contact starts at the edge
                // of the two bulky sprites, 18 units apart.
                if (rusher.pos-blocker.pos).length <= 18.01 {
                    wear += block.drive*leverage
                }
                shed = wear > block.resistance*(1-0.15*noise)
                if shed { release = tick }
            } else {
                shed = (run && runTicks >= runLimit) || tick >= release
            }
            if shed {
                free = true
                beaten = !run && !pass
                rusher.velocity = (ball-rusher.pos).unit * 1.1
            } else {
                let phase = Double(tick)*Double.pi/15 + lane/13
                let force = (run ? 0.54 : -0.24) * (1 + 0.16*sin(phase))
                drive = min(64,max(-26,drive+force))
                let lean = sin(phase)*min(1,Double(tick)/12)
                let y = center+lane+2*lean
                blocker.pos = Point(line-17+drive+lean,y)
                rusher.pos = Point(blocker.pos.x+max(18,34-Double(tick)*1.4),y)
            }
        }
        if free {
            let ahead = min(8,(ball-rusher.pos).length/30)
            let speed = protection == nil ? rush:max(0.082,rush*1.7)
            rusher.chase(ball+lead*ahead,acceleration:speed)
            if !beaten { blocker.chase(ball-Point(20,0),acceleration:0.085) }
        }
    }
}

// gameplay-ratings.js. Store only the seven coverage players and the
// six backs/receivers in scrimmage order. Replays share these immutable
// arrays, without retaining the season or writing adjusted ratings to a save.
struct FieldRatings {
    let acceleration: [Double], stamina: [Double], defending: [Double]
    let tackle: [Int], rush: [Double], matchup: [Int]
    let protection: [PassBlock]
    let readStamina: [Double]
    let cpuCatching: Bool, qbSpeed: Double
    let offenseContact: [ContactRating], defenseContact: [ContactRating]
    let receiving: [Int], ballSkill: [Int], reaction: [Int], speed: [Double]
    static func curve(_ raw: Int) -> Double {
        let v = Double(min(10,max(1,raw)))
        let extra = max(0,v-6)
        return min(v,6)+extra/(1+0.23*extra)
    }
    static func band(_ position: String,_ raw: Int) -> Double {
        let speed = curve(raw)
        switch position {
        case "QB": return 0.055+0.006*speed
        case "RB": return 0.072+0.009*speed
        case "TE": return 0.065+0.008*speed
        case "MLB","OLB": return 0.060+0.009*speed
        case "DL": return (0.045+0.006*speed)*0.60
        default: return 0.075+0.009*speed
        }
    }
    static func cpuFactor(_ level: Int, secondary: Bool = false) -> Double {
        let n = min(3,max(0,level))
        let factor = [0.75,1,1.25,1.28][n]
        return secondary ? factor * [1.12,1,0.92,0.953][n]:factor
    }
}

// Play-call probabilities and deadlines are relative to the team in possession.
// A clock snapshot stays fixed during the play, including a replay.
struct PlayContext {
    enum Pace { case normal, hurry, protect }
    var down = 1, need = 10, yard = 25, quarter = 1, seconds = 120, margin = 0
    var calls = CoverageHistory()
    var halfEnding: Bool { quarter == 2 || quarter == 4 }
    var pace: Pace {
        guard halfEnding && seconds > 0 else { return .normal }
        if margin > 0 && seconds <= 60 { return .protect }
        if (margin <= -9 && seconds <= 150) || (margin <= 0 && seconds <= 60) { return .hurry }
        return .normal
    }
    var passChance: Double {
        let base = SkillMove.passChance(down,need)
        switch pace {
        case .normal: return base
        case .protect: return down >= 3 ? 0.16:0.08
        case .hurry: return max(base,need <= 3 ? 0.76:0.94)
        }
    }
    // defense-rework.js classify, chooseCoverage and the Cover 2 rotation.
    enum Situation: Int {
        case first10, firstLong, secondShort, secondMedium, secondLong
        case thirdShort, thirdMedium, thirdLong, goalLine, twoMinute
    }
    var situation: Situation {
        if down == 6 { return .goalLine }
        if halfEnding && (0...120).contains(seconds) { return .twoMinute }
        if yard >= 95 { return .goalLine }
        if down == 1 { return need >= 11 ? .firstLong:.first10 }
        if down == 2 { return need <= 3 ? .secondShort:need <= 6 ? .secondMedium:.secondLong }
        return need <= 3 ? .thirdShort:need <= 6 ? .thirdMedium:.thirdLong
    }
    private static let weights = [
        [0,20,50,30,0], [10,15,35,40,0], [15,45,30,10,0], [0,25,55,20,0], [15,20,30,35,0],
        [35,35,20,10,0], [20,25,40,15,0], [25,10,20,45,0], [40,40,20,0,0], [10,10,15,45,20]
    ]
    func coverage(roll: Double = .random(in:0..<1), rotate: Double = .random(in:0..<1),
                  replacement: Double = .random(in:0..<1)) -> Int {
        var row = Self.weights[situation.rawValue]
        if down >= 3 && down <= 4 && need <= 3 { row = Self.weights[Situation.thirdShort.rawValue] }
        if !(halfEnding && (0...60).contains(seconds)) { row[4] = 0 }
        var ticket = min(0.999999999,max(0,roll))*Double(row.reduce(0,+))
        for (i,weight) in row.enumerated() {
            ticket -= Double(weight)
            if ticket < 0 {
                if i == 2 && rotate < 0.38 { return replacement < 0.65 ? 1:3 }
                return i
            }
        }
        return 2
    }
}

// One sample per completed snap, bucketed by down and distance and by team.
// The real coverage feeds history. The disguise affects only the current read.
struct CoverageHistory: Codable {
    private var counts = [0,0,0,0,0]
    mutating func record(_ scheme: Int) {
        guard counts.count == 5, counts.indices.contains(scheme) else { return }
        counts[scheme] += 1
    }
    var total: Int { counts.reduce(0,+) }
    var blitzShare: Double { total >= 3 && counts.count == 5 ? Double(counts[0])/Double(total):0 }
    private static let beats: [Set<String>] = [
        ["mesh_low","mesh_high","drag","quick_slant","slant","slant2","deep_over","angle","inout","sluggo","switch_inside","switch_outside","wheel","china","hitch","flat"],
        ["mesh_low","mesh_high","drag","quick_slant","slant","slant2","deep_over","angle","inout","sluggo","switch_inside","switch_outside","wheel","china","bender"],
        ["streak","seam","fade","smash","corner","post","dig2","dig3"],
        ["flat","out3","curl","dig1","hitch","seam","comeback","spacing_sit","short_comeback"],
        ["hitch","spacing_sit","flat","drag","out1","dig1","curl","short_comeback"]
    ]
    func bias(_ routes: String, level: Int) -> Double {
        guard total >= 3, counts.count == 5 else { return 1 }
        let names = routes.components(separatedBy:" ")
        var edge = 0.0
        for c in counts.indices {
            let over = (Double(counts[c])+0.5)/(Double(total)+2.5)-0.2
            guard over > 0 else { continue }
            let wins = names.filter { Self.beats[c].contains($0) }.count
            edge += over*Double(wins)/Double(names.count)
        }
        return 1+2.5*Double(max(1,min(4,level+1)))/4*edge
    }
}

struct ReceiverRead {
    let slot: Int, distance: Double, depth: Double, projectedGain: Double
    let separation: Double, future: Double, risk: Double
    let dangerous: Bool, open: Bool
    var gain: Double { depth+min(15,projectedGain) }
}

// RBDefense.qbDecisionMatrix and defense-cpu.js. Times are milliseconds
// since the snap, measured on the 60 Hz game clock, never display frames.
struct QuarterbackRead {
    let context: PlayContext
    let level: Int
    let accuracy: Double, arm: Double, range: Double
    let recognized: Bool, fooled: Bool, shots: Bool
    init(_ context: PlayContext, arm passer: Arm, level: Int, shown: Int, scheme: Int, roll: Double) {
        self.context = context
        self.level = min(3,max(0,level))
        let boost = [-1.0,0,2.25,1.75][self.level]
        accuracy = max(1,min(10,Double(passer.skill)+boost))
        arm = max(1,min(10,Double(passer.strength)+boost))
        range = passer.maxRange
        let chance = [0.60,0.65,0.75,0.85][self.level]+0.4*context.calls.blitzShare
        recognized = shown == 0 && roll < min(0.95,chance)
        fooled = shown == 0 && scheme != 0
        shots = shown == 0 && scheme == 0
    }
    func aimChance(forced: Bool) -> Double {
        let native = 0.59+(accuracy-1)*(0.29/9)
        let clean = max(0.65,min(0.97,native*0.92+(level >= 2 ? 0.09:0)))
        return forced ? clean*(level >= 2 ? 0.98:0.92):clean
    }
    func earliest(_ pressure: Double) -> Double {
        var time = [770.0,770,690,575][level]
        if context.pace == .hurry { time -= 95 }
        if pressure < 55 { time -= 120 }
        return max(350,time+max(-75,min(90,(6-accuracy)*18)))
    }
    func deadline(_ pressure: Double) -> Double {
        let time = [2150.0,2150,1630,1280][level] - (context.pace == .hurry ? 230:0)
        return pressure < 17 ? min(time,820):pressure < 55 ? min(time,1160):time
    }
    var hotAt: Double { [520.0,490,450,420][level] }
    func hotScore(_ r: ReceiverRead, ms: Double) -> Double? {
        guard recognized && ms >= hotAt && (!r.dangerous || fooled) else { return nil }
        if r.depth <= 9 && r.separation >= (fooled ? 6:12) && r.future >= (fooled ? 12:22) {
            return r.future+r.depth*0.6
        }
        if shots && r.depth >= 12 && r.separation >= 22 && r.future >= 26 {
            return r.future+r.depth*1.2
        }
        return nil
    }
    func score(_ r: ReceiverRead, ms: Double, pressure: Double) -> Double? {
        let late = context.down >= 3, need = Double(context.need), back = r.slot == 4
        guard !r.dangerous && r.future >= 31 else { return nil }
        if back && !(late && need <= 4) && !(pressure < 25 && ms >= 650) && ms < 1550 { return nil }
        let tolerance = max(-5,min(6,(accuracy-5)*1.3))
        let cover = max(0,37-r.separation-tolerance)*0.75 + max(0,32-r.future)*1.35 + r.risk*1.65
        let depth = r.gain
        var value = 0.9*depth+min(depth,need)*(late ? 1.25:1)
        if depth >= need { value += 7 }
        if depth >= 20 { value += min(20,(arm-3)*3) }
        if late && depth < need { value -= min(26,(need-depth)*3.5) }
        if late && need <= 3 && depth >= need && depth <= 11 { value += 80 }
        if context.down == 4 && depth < need { value -= 18 }
        if context.pace == .hurry { value += depth*0.65+(depth >= 12 ? 8:0) }
        if context.pace == .protect { value -= max(0,depth-8)*0.45 }
        value += min(85,r.separation)*0.30+min(95,r.future)*0.52-cover
        value -= max(0,r.distance-range*0.87)*0.10
        if pressure < 36 { value -= max(0,depth-12)*0.48 }
        if depth >= 15 && r.separation < 35 { value += (accuracy-5)*1.45 }
        if back && !late && need > 4 { value -= 42 }
        if !back && depth >= 8 { value += 10 }
        if level == 3 && depth >= 17 { value += 12 }
        return value
    }
    func release(_ r: ReceiverRead, ms: Double, pressure: Double) -> Bool {
        let start = earliest(pressure), need = Double(context.need)
        guard ms >= start && r.separation >= 17 && r.future >= 31 && !r.dangerous else { return false }
        let preferred = need <= 3 ? max(1.2,need*0.82):max(3.2,min(16,need*0.85))
        if pressure >= 58 && ms < 1120 && r.gain < preferred { return false }
        let secure = r.open || (r.separation >= 38 && r.future >= 45 && r.risk < 39)
        let deep = r.depth >= 14 && arm >= 4.3 && r.risk < 32 && ms >= start+55
        return secure || deep || pressure < 55 || ms >= deadline(pressure)
    }
}

// gameplay-ratings.js applies these multipliers to runtime values only.
// The carrier's limit is strength × resistance. Pressure must exceed it.
struct ContactRating {
    let force: Double, limit: Double, reach: Double
    init(_ position: String, _ strength: Int, _ skill: Int, factor: Double = 1) {
        let power = FieldRatings.curve(strength), handling = FieldRatings.curve(skill)
        let back = position == "RB", tight = position == "TE"
        let linebacker = position == "MLB" || position == "OLB"
        var hit = position == "DL" ? 0.9+0.32*power:0.7+0.2*power
        hit *= (0.8+0.04*handling)*factor
        var resistance = 3+power*0.5+handling*0.25
        if tight { resistance = (15+handling)*4 }
        if position == "QB" { resistance = 6+power }
        if back { resistance = (8+power*0.8)*1.2*0.4 }
        if back || tight || position == "WR" || position == "QB" { hit *= 0.55 }
        if back { hit *= 1.1*0.4 }
        limit = hit*resistance*factor
        // LBs have both a ratings boost and a tackle-strength modifier.
        force = linebacker ? hit*1.25*1.25:hit
        reach = position == "WR" ? 2.5:5
    }
    // Half-open sprite bounds at 2x, relative to the feet in the original
    // Y-down space. Thin and bulky variants use the same boxes.
    enum Pose: CaseIterable {
        case run, catchHigh, walk, aim
        var bounds: (left: Int, right: Int, top: Int, bottom: Int) {
            switch self {
            case .run: return (-6,10,-6,8) // also jockey and stiff arm
            case .catchHigh: return (2,18,-30,-16)
            case .walk: return (-12,10,-14,6)
            case .aim: return (-10,12,-14,6)
            }
        }
    }
    static func diveHits(_ diver: Runner, carrier: Runner, pose: Pose) -> Bool {
        let delta = diver.pos-carrier.pos
        guard diver.velocity.length > 0.1, abs(delta.y) < 10, abs(delta.x) <= 40 else { return false }
        // place_meeting rejects overlaps smaller than a rounded pixel.
        // Round the two world origins separately, including on mirrored drives.
        func pixel(_ x: Double) -> Int { Int(floor(x+0.5)) }
        let dx = pixel(diver.pos.x)-pixel(carrier.pos.x)
        let dy = pixel(-diver.pos.y)-pixel(-carrier.pos.y)
        let box = pose.bounds
        let left = carrier.facing > 0 ? box.left : -box.right
        let right = carrier.facing > 0 ? box.right : -box.left
        // spr_dive is 28 by 10 with eight extra units in front.
        let x = dx + (diver.facing > 0 ? -10 : -18)
        return x < right && x+28 > left && dy-10 < box.bottom && dy > box.top
    }
}

// A successful dive has two clocks. The dive starts at launch, the
// ball-carrying fall starts at impact. Keep both world origins intact.
// Replay and live rendering integrate the same 60 Hz slide analytically.
struct DiveImpact {
    let launchAge: Int
    let velocity: Point
    init(_ diver: Runner, remaining: Int) {
        launchAge = max(0,23-remaining)
        velocity = diver.velocity*0.75
    }
    func offset(_ age: Int) -> Point {
        velocity * (0.94*(1-pow(0.94,Double(max(0,age))))/0.06)
    }
    func frame(_ age: Int) -> Int { min(2,(launchAge+max(0,age))*8/60) }
    func facing(_ fallback: Double) -> Double {
        abs(velocity.x) > 0.1 ? (velocity.x > 0 ? 1:-1):fallback
    }
    static func rearLaunch(_ pursuer: Runner, runner: Runner) -> Point? {
        let d = runner.pos-pursuer.pos
        let v = pursuer.velocity
        guard abs(v.x) > 0.05, d.x*runner.facing > 5, abs(d.y) < 5 else { return nil }
        // Running bounds extend 10 room units in front and 6 behind.
        let edge = d.x*pursuer.facing > 0 ? 10.0:6.0
        guard abs(d.x)-edge < 20 else { return nil }
        return Point(v.x*1.9,v.y*1.7)
    }
}

struct Wrap {
    let slot: Int, limit: Double, force: Double
    private(set) var pressure = 0.0
    private(set) var age = 0
    mutating func advance() -> Bool {
        age += 1
        pressure += force
        return pressure > limit
    }
}

// Native collision first checks distance, then animation height, rating
// and difficulty. Team ownership matters even after a switch.
struct CatchWindow {
    let level: Int
    static func canLeap(_ runner: Runner, skill: Int, ball: Point, marker: Point?) -> Bool {
        guard let mark = marker, skill >= 4, runner.velocity.length >= 0.13 else { return false }
        return (runner.pos-ball).length < 60 && (runner.pos-mark).length < 12
    }
    static func inReach(height: Double, leaping: Bool) -> Bool { height <= (leaping ? 60:30) }
    private var radius: Double { [12.0/15,7.0/15,0,0][level] }
    func receiver(skill: Int, cpu: Bool, assisted: Bool) -> Double {
        if cpu && assisted { return 28 }
        let fraction = level >= 2 ? Double(skill)/11:radius
        return min(20,15+5*fraction)*(cpu ? 1.25:1)
    }
    func defender(skill: Int, humanTeam: Bool, selected: Bool, jump: Bool) -> Double {
        let base = level >= 2 ? 0.95-0.15*radius:0.9-0.4*radius
        let bonus = humanTeam ? 0.96+0.034*Double(skill):1
        let factor = !humanTeam ? 0.85:!selected ? 0.85*0.55:jump ? 1:0.85
        return 20*min(1,base*bonus)*factor
    }
    func low(skill: Int, bullet: Bool) -> Double {
        (bullet ? 35.0:30)*((level >= 2 ? 0.55:0.5)-0.01*FieldRatings.curve(skill))
    }
}

struct Deflections {
    private(set) var count = 0
    private(set) var playableAt = 0
    mutating func tip(_ flight: inout Flight, toward: Point, turn: Double, speed: Double,
                      lift: Double, delay: Int) {
        count += 1
        playableAt = flight.tick+delay
        flight.heading = toward.unit.rotated(degrees:turn)
        flight.speed = speed
        flight.vertical = min(2,max(0.1,lift))
        if count >= 2 {
            flight.vertical = min(flight.vertical,-0.35)
            flight.speed *= 0.72
        }
    }
}

struct PassingDrill {
    enum Phase { case ready, aiming, exchange, inFlight, running, loose, dead }
    enum Outcome: String {
        case complete = "COMPLETE", touchdown = "TOUCHDOWN", pick = "INTERCEPTED", breakup = "BROKEN UP"
        case fumble = "FUMBLE", recovered = "RECOVERED"
        case touchback = "TOUCHBACK", kickOut = "KICK OUT OF BOUNDS"
        case miss = "INCOMPLETE", sack = "SACK", keeper = "QB RUN", out = "OUT OF BOUNDS"
    }
    static let playNames = Playbook.templates.map { $0.name }
    static let line = 1800.0
    static let snap = Point(1740, 240)
    static let goal = 2300.0
    static let step = 1.0 / 60
    static let routeSpeeds = [0.147, 0.138, 0.124, 0.147, 0.142]
    let scrimmage: Double
    let pressure: Int
    let pace: Double
    let contested: Bool
    let scheme: Int
    private let ballSkills: BallSkills
    private var challenged = false
    var defender: Int?
    private var manual = Point.zero
    private var readAt: Int?
    private var lastRead: Int?
    private var lateDown = false
    private var yardsNeeded = 10
    private var dive = 0, evade = 0
    private(set) var coast = 0
    private var trackingHolder = false
    private var lastJump = -39, lastDive = -39
    private var cycle = [Int](), lastSwitch = -2.0
    private(set) var motion = [DefenderMotion](repeating:DefenderMotion(),count:11)
    private(set) var front = [LineBattle]()
    private(set) var interceptor: Int?
    private(set) var tackler: Int?
    private(set) var impact: DiveImpact?
    private(set) var diveLaunch = -1
    var crowdStrength = 0.0
    private(set) var crowdDrop = false
    private(set) var centerBlock = Runner(.zero)
    private(set) var pickup = [Int](repeating:-1,count:7)
    private var hold = [Int](repeating:0,count:7)
    var blockRating = 5
    func blocked(_ i: Int) -> Bool {
        if let k = kickoff { return k.partner.contains(i) }
        return i < hold.count && hold[i] > 0
    }
    private(set) var stutter = 0, truck = 0, trucksUsed = 0, truckAt = -100
    private(set) var caughtAt = -100, exchangeAt = -100
    private(set) var spill: Flight?
    private(set) var spillAt = -100
    private(set) var catchHigh = false
    var strengths = [Int](repeating:5,count:6)
    var defenseStrength = 5
    private(set) var athletes: FieldRatings?
    mutating func configure(_ values: FieldRatings) {
        guard phase == .ready, contested, !returning, receivers.count == 5, front.count == 4 else { return }
        athletes = values
        for i in front.indices {
            front[i].release = max(58,front[i].release+values.matchup[i])
        }
    }
    func routeAcceleration(_ i: Int) -> Double {
        athletes?.acceleration[i+1] ?? Self.routeSpeeds[i]*pace
    }
    func coverAcceleration(_ i: Int) -> Double {
        if let rates = athletes?.defending, rates.indices.contains(i) { return rates[i] }
        return i == 2 ? 0.103:0.127
    }
    private func tacklePower(_ i: Int) -> Int {
        if let skills = athletes?.tackle, skills.indices.contains(i) { return skills[i] }
        return defenseStrength
    }
    private func cap(for i: Int?) -> Double {
        let base: Double
        if athletes != nil, let i = i {
            base = coverAcceleration(i)*0.94/0.06
        } else {
            base = 1.58 + Double(max(1,min(10,defenseStrength))-1)*(0.40/9)
        }
        return base*(level == 0 ? 1:1.15)*(1+0.15*assistance)*burst
    }
    var carryStrength: Int { strengths[(carrier ?? -1)+1] }
    let level: Int
    let shownCall: Int
    private(set) var assignments = PassAssignments()
    var drive: Point { runHeading }
    var diveFrame: Int { min(2,(SkillMove.diveTicks-dive)*8/60) }
    var caught: Bool { !handoff && (carrier ?? -1) >= 0 }
    private var sidestep = 2.1
    private(set) var cutTick = -1
    var handoff = false
    private(set) var kickoff: Kickoff?
    var escortTraits = [[Int]](), pursuitTraits = [[Int]]()
    var returning: Bool { kickoff != nil }
    var returnStars = 0, coverageStars = 0
    var returnAcceleration: Double?
    // Match messages use a 100-tick alarm. In-bounds contact leaves
    // time for the get-up sequence and a late timeout before the next snap.
    var whistleDuration: Double {
        // The score strip clears after 100 ticks. The players remain on
        // the field through the end of the celebration.
        if result == .touchdown || pickSix { return 3 }
        if outOfBounds || pickTouchback || returnSafety { return 100.0/60 }
        switch result {
        case .keeper, .complete, .pick, .sack, .recovered: return 2.5
        default: return 100.0/60
        }
    }
    var liveTicks: Int { max(0,ticks-(kickoff?.contact ?? 0)) }
    var clockSeconds: Int {
        let interval = returning ? 60:42
        if phase == .dead { return max(1,(liveTicks+interval/2)/interval) }
        return liveTicks/interval
    }
    var returnYards: Int {
        guard let caught = kickoff?.received else { return 0 }
        return Int(((min(Self.goal,ballSpot.x)-caught.x)/20).rounded())
    }
    var outOfBounds = false
    var tackling: Bool { defender.map { motion[$0].dive > 0 } ?? false }
    var diving: Bool { dive > 0 }
    var jumping: Bool { defender.map { motion[$0].jump > 0 } ?? false }
    let takeoff: Point
    let formation: Int
    let shortYardage: Bool

    let arm: Arm
    let live: Bool
    let extended: Bool
    let concept: Int
    let routes: [Route]
    private(set) var phase = Phase.ready
    private(set) var result: Outcome?
    private(set) var qb = Runner(PassingDrill.snap)
    private(set) var receivers: [Runner]
    private(set) var coverage: [Runner]
    private(set) var pull: Pull?
    private(set) var flight: Flight?
    func deadPass(at age: Int) -> Flight? {
        guard phase == .dead, carrier == nil, !returning,
              result == .miss || result == .breakup || result == .out else { return nil }
        return flight?.afterWhistle(age)
    }
    private(set) var aim: Flight?
    private(set) var dots = [Flight]()
    private(set) var landing = Point.zero
    private var marker: Point?
    private var arrival = Point.zero
    private var bounceTick = 0
    private var leaps = [Int](repeating:-100,count:5)
    func leaping(_ i: Int) -> Bool { ticks-leaps[i] < 23 }
    private mutating func plot(_ f: Flight) {
        let marks = f.marks
        flight = f; landing = marks.bounce.ground; bounceTick = marks.bounce.tick
        arrival = marks.receive; marker = marks.leap
        leaps = [Int](repeating:-100,count:5)
    }
    private(set) var extensions = [RouteExtension](repeating:RouteExtension(),count:4)
    private(set) var ticks = 0
    private(set) var releasedAt = 0
    private(set) var carrier: Int? // -1 is the quarterback, 0...3 are eligible receivers.
    private(set) var gained = 0
    private(set) var exactGain = 0.0
    private var runAge = 0
    private var runHeading = Point(1, 0)
    private var carrierRead: CarrierRead?
    private var leftover = 0.0
    private var cachedVector = Point.zero
    private var cachedMode = PassMode.normal
    var mode: PassMode { pull?.mode ?? .normal }
    var ballSpot: Point {
        if let i = interceptor, interceptionSpot != nil { return coverage[i].pos }
        if let f = spill { return f.ground }
        if let c = carrier { return c == -1 ? qb.pos : receivers[c].pos }
        return kickoff?.ball ?? flight?.ground ?? qb.pos
    }

    init(concept: Int = 0, strength: Int = 8, live: Bool = false, extended: Bool = false,
         yard: Int = 75, contest: Bool = false, difficulty: Int = 1, scheme: Int = 2, showing: Int = -1,
         accuracy: Int = 8, speed: Int = 7, edge: Int = 0, formation: Int = 0, flipped: Bool = false, hash: Double = 0,
         fraction: Double = 0, shortYardage: Bool = false) {
        self.shortYardage = shortYardage
        self.live = live
        self.extended = extended
        self.contested = contest
        self.scheme = scheme
        level = max(0,min(3,difficulty))
        shownCall = (0...4).contains(showing) ? showing:min(4,max(0,scheme))
        // The model receives the offensive difficulty. When the player is
        // defending, Desk.snap has already inverted the user's setting.
        ballSkills = BallSkills(3-difficulty)
        let line = 300 + 20 * (Double(yard)+fraction)
        scrimmage = line
        self.formation = formation
        var set = Playbook.alignment(formation, line, flipped)
        let offset = min(60,max(-60,hash))
        set.qb.y += offset; set.back.y += offset
        for i in set.eligible.indices {
            let shift = i == 2 ? offset:offset*0.5
            set.eligible[i].y = min(396,max(84,set.eligible[i].y+shift))
        }
        takeoff = contest ? set.qb : Point(line-60,240)
        qb = Runner(takeoff)
        pressure = contest ? max(124, 325 - difficulty*32 - (scheme == 0 ? 60 : 0) + edge*6) : 300
        pace = contest ? 0.88 + Double(speed)*0.018 : 1
        arm = Arm(strength: strength, skill: accuracy)
        self.concept = concept
        let starts = contest ? set.eligible : [Point(line-12,365),Point(line-33,300),Point(line-33,187),Point(line-12,115)]
        var paths = Playbook.routes(concept,line,starts)
        if contest {
            // The exchange chases the QB independently. The blue path
            // is the actual pass release, including its sideline turn.
            let side = set.back.y == set.qb.y ? (flipped ? 1.0:-1.0):(set.back.y > set.qb.y ? 1.0:-1.0)
            let outside = side > 0 ? 374.0:106.0
            let wheel = set.back.y != set.qb.y || paths.contains { $0.name == "wheel" }
            if wheel {
                let lane = min(378,max(102,set.back.y+side*48))
                let bend = Point(line-48,lane)
                let turn = Point(line+22,outside)
                paths.append(Route(points:[set.back,bend,turn,Point(min(2485,line+214),outside)],
                                   continuesDownfield:true,name:"wheel"))
            } else {
                let lane = set.qb.y+side*54
                paths.append(Route(points:[set.back,Point(line-44,lane),Point(line+52,lane)],
                                   continuesDownfield:true,name:"release"))
            }
        }
        routes = paths
        receivers = paths.map { Runner($0.points[0]) }
        coverage = live ? [Runner(Point(line+90,352), facing: -1), Runner(Point(line+90,129), facing: -1),
                           Runner(Point(line+180,242), facing: -1), Runner(Point(line+310,280), facing: -1)] : []
        if contest && live {
            // Four rushers and seven eligible defenders. Set the initial
            // shell independently of the real coverage for a disguised call.
            let shell = shownCall
            let mid = takeoff.y
            // Even a two-minute shell must contest the sticks on a
            // conversion down. Keep the safety high behind the corner.
            let cushion = [20.0,40,20,100,210][shell]
            let dbDepth = min(cushion,shortYardage ? 44:112)
            let high = [40.0,220,170,210,280][shell]
            let backer = max(line-set.qb.x <= 35 ? 80.0:40.0,[40.0,40,40,40,70][shell])
            func align(_ depth: Double,_ lane: Double) -> Runner {
                Runner(Point(min(2320,line+depth),max(80,min(400,lane))),facing:-1)
            }
            let spots = starts+[set.back]
            assignments.install(spots,middle:mid,scheme:scheme,concept:concept)
            var shown = assignments
            if shell != scheme { shown.install(spots,middle:mid,scheme:shell,concept:concept) }
            func corner(_ index: Int, _ bias: Double) -> Runner {
                let r = spots[shown.primary[index]]
                return align(max(12,dbDepth+max(-38,min(12,r.x-line))),r.y+bias)
            }
            let slot: Runner
            switch shell {
            case 0: slot = corner(6,0)
            case 2: slot = align(170,340)
            case 4: slot = align(210,mid)
            default: slot = align(90,352)
            }
            let lane = shell == 3 ? spots[shown.wide[1]].y:(shell == 2 ? 156.0:(shell == 0 ? 140:240))
            let safety = align(high,lane)
            let center = shell == 0 ? align(26,mid):align(backer,spots[shown.primary[2]].y)
            coverage = [corner(0,8),corner(1,-8),center,safety,
                        align(backer,spots[shown.primary[4]].y+9),align(backer,spots[shown.primary[5]].y-9),slot]
            // Preserve seven separate touch targets in trips and at the goal line.
            for i in coverage.indices {
                let p = coverage[i].pos
                var best = p, cost = Double.infinity
                for dx in [0.0,12,24,36,48,60,72,84,-12,-24,-36] {
                    if cost == 0 { break }
                    for dy in [0.0,6,-6,12,-12,18,-18,24,-24,30,-30,36,-36,48,-48,84,-84,126,-126] {
                        let candidate = Point(max(line+12,min(2320,p.x+dx)),max(76,min(404,p.y+dy)))
                        let penalty = abs(candidate.x-p.x)+1.7*abs(candidate.y-p.y)+(dx < 0 ? 8:0)
                        if penalty >= cost { continue }
                        if coverage[..<i].allSatisfy({ ($0.pos-candidate).length >= 36 }) {
                            best = candidate; cost = penalty
                            if cost == 0 { break }
                        }
                    }
                }
                if !cost.isFinite {
                    // Inside the two, all depths may clamp to the same X.
                    // Spread the entire shell in lane order instead of
                    // leaving the final DB inside another touch target.
                    let ordered = coverage.indices.sorted { coverage[$0].pos.y < coverage[$1].pos.y }
                    for (slot,j) in ordered.enumerated() { coverage[j].pos.y = 96+48*Double(slot) }
                    break
                }
                coverage[i].pos = best
            }
            centerBlock = Runner(Point(line-17,mid))
            for i in 0..<4 { front.append(LineBattle(i,line,mid,pressure,concept)) }
        }
    }

    mutating func giveBall() {
        guard phase == .ready, receivers.count == 5 else { return }
        handoff = true
        phase = .exchange
    }

    mutating func receiveKick(strength: Int, skill: Int, power: Int, aim: Int, edge: Int = 0, reversed: Bool = false) {
        guard phase == .ready, contested, live, receivers.count == 5 else { return }
        var k = Kickoff(strength:strength,skill:skill,power:power,aim:aim,edge:edge,
                        blockers:escortTraits,defenders:pursuitTraits)
        k.reversed = reversed
        kickoff = k; landing = k.target
        receivers[4] = Runner(Point(280,240))
        coverage = Kickoff.lanes.map { Runner(Point(1610,$0),facing:-1) }
        coverage.append(Runner(Point(1640,240),facing:-1))
        phase = .inFlight
    }

    private(set) var tookKnee = false
    var canKneel: Bool {
        guard phase == .running, interceptor == nil, wrap == nil else { return false }
        if let k = kickoff {
            return !k.leftEndZone && ballSpot.x+2 < 300 && (72...408).contains(ballSpot.y)
        }
        return contested && carrier == -1 && !handoff && defender == nil && passer == nil &&
            ballSpot.x < scrimmage-30 && Self.goal-ballSpot.x > 100
    }
    mutating func kneel() {
        guard canKneel else { return }
        tookKnee = true
        runnerVelocity(runnerMotion*0.1)
        let held = ballSpot+Point(2,-4)
        if returning { end(.touchback) } else { end(.keeper,at:held) }
    }

    private mutating func returnTick() {
        guard var k = kickoff else { return }
        if ticks <= k.contact {
            coverage[10].pos.x = Kickoff.tee.x+40*min(1,Double(k.contact-ticks)/18)
            return
        }
        if phase == .inFlight {
            k.step()
            receivers[4].chase(landing,acceleration:0.149,adjustingToBall:true)
            if k.ball.x < 100 { end(.touchback) }
            else if abs(k.ball.y-240) >= 168 { end(k.ball.x < 300 ? .touchback:.kickOut) }
            else if k.catchable && ((receivers[4].pos-k.ball).length <= 24 || k.height <= 1) {
                if k.height <= 1 && k.ball.x < 300 { end(.touchback) }
                else {
                    receivers[4] = Runner(k.ball); k.received = k.ball
                    k.leftEndZone = k.ball.x > 300
                    carrier = 4; handoff = true; phase = .running
                }
            }
        } else {
            if ballSpot.x > 300 { k.leftEndZone = true }
        }
        for j in coverage.indices where motion[j].down > 0 { _ = advanceMotion(j) }
        k.cover(&coverage,motion:&motion,runner:receivers[4],landing:landing,ticks:ticks,level:level)
        kickoff = k
    }

    mutating func select(_ i: Int) {
        guard coverage.indices.contains(i), motion[i].down == 0 else { return }
        defender = i
        control(.zero); cycle = []
    }
    // Keep all positions in the original pass coordinate system. The camera
    // mirrors that space once, even after possession changes in mid-play.
    private(set) var interceptionSpot: Point?
    private(set) var returnTackler: Int?
    private(set) var chaser: Int?
    private(set) var chaseMotion = [DefenderMotion]()
    private(set) var escorts = [Int:Int]() // escort slot -> former offensive player
    private var leftEndZone = false
    var pickSix: Bool { result == .pick && ballSpot.x <= 300 }
    var pickTouchback: Bool { result == .pick && !leftEndZone && ballSpot.x >= Self.goal }
    var returnSafety: Bool { result == .pick && leftEndZone && ballSpot.x >= Self.goal }
    var pickYards: Int {
        guard let spot = interceptionSpot else { return 0 }
        return Int(((min(spot.x,Self.goal)-max(300,min(Self.goal,ballSpot.x)))/20).rounded())
    }
    // QB, five eligible receivers, four guards/tackles, center. These are
    // the existing bodies and velocities, never a replacement kick unit.
    func pursuer(_ slot: Int) -> Runner {
        switch slot {
        case 0: return qb
        case 1...5: return receivers[slot-1]
        case 6...9: return front[slot-6].blocker
        default: return centerBlock
        }
    }
    private mutating func putPursuer(_ p: Runner, _ slot: Int) {
        switch slot {
        case 0: qb = p
        case 1...5: receivers[slot-1] = p
        case 6...9: front[slot-6].blocker = p
        default: centerBlock = p
        }
    }
    private func closestChasers() -> [Int] {
        let focus = ballSpot
        return chaseMotion.indices.filter { chaseMotion[$0].down == 0 }.sorted {
            let a = (pursuer($0).pos-focus).length, b = (pursuer($1).pos-focus).length
            return a == b ? $0 < $1 : a < b
        }
    }
    // Enter these drills directly at the event the player wants to repeat.
    mutating func practiceInterception() {
        select(3)
        releaseCPU(Self.cpuFlight(from:qb.pos,to:coverage[3].pos,arc:0.4).ball)
        beginInterception(by:3,at:Point(scrimmage+280,240))
    }
    mutating func practiceMiss() {
        // A short, wide throw landing behind the receivers.
        let ground = Point(scrimmage-52,104)
        releaseCPU(Flight(ground:ground+Point(-22,16),heading:Point(1,-0.35).unit,
                          speed:3,vertical:-1.95,height:31))
    }

    mutating func beginInterception(by i: Int, at spot: Point) {
        guard phase == .inFlight, !returning, coverage.indices.contains(i) else { return }
        interceptor = i
        guard contested else { end(.pick,at:spot); return }
        interceptionSpot = spot
        leftEndZone = spot.x < Self.goal
        catchHigh = (flight?.height ?? 0) > 19 || motion[i].jump > 0
        caughtAt = ticks
        flight = nil; carrier = nil; dots = []
        coverage[i].pos = spot
        coverage[i].velocity = coverage[i].velocity*0.5
        coverage[i].facing = -1
        motion[i] = DefenderMotion()
        runHeading = Point(-1,0)
        phase = .running
        pickup = Array(repeating:-1,count:7)
        hold = Array(repeating:0,count:7)
        chaseMotion = Array(repeating:DefenderMotion(),count:11)
        for j in front.indices {
            front[j].free = true
            if front[j].beaten { chaseMotion[6+j].down = max(0,70-(ticks-front[j].release)) }
            front[j].beaten = false
        }
        control(.zero); cycle.removeAll(); lastDive = -39
        if defender != nil { defender = i }
        else { chaser = closestChasers().first }
        if spot.x <= 300 { end(.pick,at:spot) }
    }
    private mutating func chaseDive(_ slot: Int) {
        var p = pursuer(slot)
        guard !chaseMotion[slot].busy, ticks-lastDive >= 39,
              let v = SkillMove.lunge(p.velocity,toward:ballSpot+runnerMotion*4-p.pos,cap:2) else { return }
        lastDive = ticks
        chaseMotion[slot].dive = 23; diveLaunch = ticks
        p.launchDive(v)
        putPursuer(p,slot)
    }
    private mutating func returnInterception(_ i: Int) {
        let old = ballSpot
        let braking = stutter > 0 || dive > 0 || cutTick == ticks-1
        let aim = braking ? old : old+runHeading*170
        let rate = coverAcceleration(i)
        coverage[i].chase(aim,acceleration:rate)
        let pos = ballSpot, velocity = runnerMotion
        if stutter > 0 { stutter -= 1 }
        let landed = dive == 1
        if dive > 0 { dive -= 1 }
        if pos.x < Self.goal { leftEndZone = true }
        outOfBounds = pos.y < 72 || pos.y > 408
        if pos.x <= 300 || pos.x >= 2500 || landed || outOfBounds || runAge >= 1200 {
            end(.pick,at:pos); return
        }

        // defense-rework.js sends the other ten players 85 units ahead.
        // One escort can slow one pursuer, only while they are in contact.
        escorts.removeAll(keepingCapacity:true)
        for j in 0..<11 where j != i {
            if j < 7 && advanceMotion(j) { continue }
            var helper = j < 7 ? coverage[j]:front[j-7].rusher
            let lane = pos.y+max(-65,min(65,helper.pos.y-pos.y))
            let lead = Point(pos.x-85,max(80,min(400,lane)))
            let accel = j < 7 ? coverAcceleration(j):(athletes?.rush[j-7] ?? 0.116)
            helper.chase(lead,acceleration:accel*0.9)
            var reach = 18.0
            for k in chaseMotion.indices where !chaseMotion[k].busy && !escorts.values.contains(k) {
                let gap = (pursuer(k).pos-helper.pos).length
                if gap < reach { reach = gap; escorts[j] = k }
            }
            if escorts[j] != nil { helper.velocity = helper.velocity*0.65 }
            if j < 7 { coverage[j] = helper } else { front[j-7].rusher = helper }
        }
        // Mirror pursuit into the normal +X attack frame for the lead
        // calculation only. Touch input already uses the camera's axes.
        func flip(_ p: Point) -> Point { Point(-p.x,p.y) }
        let stick = defenderInput()
        for k in chaseMotion.indices {
            var p = pursuer(k)
            let lunging = chaseMotion[k].dive > 0
            let blocked = escorts.values.contains(k)
            if chaseMotion[k].down > 0 {
                chaseMotion[k].down -= 1
                continue
            } else if lunging {
                chaseMotion[k].dive -= 1
                p.velocity = p.velocity*0.94
                p.pos = p.pos+p.velocity
                if chaseMotion[k].dive == 0 { chaseMotion[k].down = 40 }
            } else if blocked || runAge <= 7 {
                p.velocity = p.velocity*(blocked ? 0.56:0.92)
                p.pos = p.pos+p.velocity
                p.updateStride()
            } else {
                let speed = k == 0 ? (athletes?.acceleration[0] ?? 0.107):(k <= 5 ? routeAcceleration(k-1):0.085)
                let target = flip(SkillMove.pursuit(from:flip(p.pos),carrier:flip(pos),velocity:flip(velocity),
                                                    speed:speed*0.94/0.06,share:0.62))
                if k == chaser && stick != .zero {
                    p.chase(p.pos+stick*100,acceleration:speed*stick.length)
                } else { p.chase(target,acceleration:speed) }
            }
            putPursuer(p,k)
            let reach = 17.0
            let hit = lunging ? ContactRating.diveHits(p,carrier:coverage[i],pose:carryPose):(p.pos-pos).length < reach
            if runAge > 7 && evade == 0 && !diving && !blocked && hit {
                returnTackler = k
                if lunging { impact = DiveImpact(p,remaining:chaseMotion[k].dive) }
                end(.pick,at:pos); return
            }
            if !lunging && !blocked && runAge > 7 && k != chaser && !diving,
               let launch = DiveImpact.rearLaunch(p,runner:coverage[i]) {
                chaseMotion[k].dive = 23; diveLaunch = ticks
                p.launchDive(launch); putPursuer(p,k)
            }
        }
    }

    mutating func switchPlayer(now: Double? = nil) {
        if interceptor != nil {
            guard let old = chaser, phase == .running else { return }
            let stamp = now ?? Double(ticks)/60
            if cycle.isEmpty || stamp-lastSwitch >= 1.2 || stamp < lastSwitch {
                cycle = closestChasers().filter { $0 != old } + [old]
            }
            guard let j = cycle.firstIndex(where:{ $0 != old && chaseMotion[$0].down == 0 }) else { return }
            chaser = cycle[j]; lastSwitch = stamp
            cycle = Array(cycle.dropFirst(j+1)) + Array(cycle.prefix(j+1))
            if coast > 0 { control(.zero) }
            return
        }
        guard let old = defender, phase != .ready, phase != .dead else { return }
        let stamp = now ?? Double(ticks)/60
        if cycle.isEmpty || stamp - lastSwitch >= 1.2 || stamp < lastSwitch {
            let focus = phase == .inFlight ? landing:ballSpot
            cycle = coverage.indices.filter { $0 != old && motion[$0].down == 0 }
            let positions = coverage
            cycle.sort { a,b in
                let da = (positions[a].pos-focus).length
                let db = (positions[b].pos-focus).length
                return da == db ? a < b : da < db
            }
            cycle.append(old)
        }
        guard let i = cycle.firstIndex(where:{ $0 != old && motion[$0].down == 0 }) else { return }
        let next = cycle[i]
        cycle = Array(cycle.dropFirst(i+1)) + Array(cycle.prefix(i+1))
        defender = next; lastSwitch = stamp
        if coast > 0 { control(.zero) }
    }
    private var holderGap: Point? {
        if let k = chaser { return ballSpot-pursuer(k).pos }
        guard let i = defender, phase == .running || phase == .aiming else { return nil }
        return ballSpot - coverage[i].pos
    }
    mutating func control(_ dir: Point, floated: Bool = false) {
        coast = 0
        trackingHolder = false
        manual = SkillMove.stickForce(dir,floated:floated)
    }
    mutating func releaseControl(_ dir: Point, floated: Bool = false) {
        let input = SkillMove.stickForce(dir,floated:floated)
        guard input != .zero else {
            // Ignore a tap during a previous swipe, but never strand
            // a held direction if the last sample returned to center.
            if coast == 0 { control(.zero) }
            return
        }
        manual = input
        trackingHolder = holderGap.map { SkillMove.pursues(dir,gap:$0) } ?? false
        // The reference stopOnRelease and noPursuit debug toggles default off.
        coast = trackingHolder ? SkillMove.pursuitTicks : SkillMove.coastTicks
    }
    private mutating func defenderInput() -> Point {
        guard let gap = holderGap, gap.length > 0 else { return manual }
        if coast == 0 {
            // A held stick is sampled again each frame. Keep the input
            // vector so that steering away immediately leaves pursuit.
            return SkillMove.pursues(manual,gap:gap) ? gap.unit*manual.length : manual
        }
        // Only the release sample can latch pursuit. When the ball is
        // airborne, keep the last direction instead of following the pass.
        if trackingHolder { manual = gap.unit*manual.length }
        return manual
    }
    mutating func tackle() {
        if interceptor != nil {
            if phase == .running, let k = chaser { chaseDive(k) }
            return
        }
        guard let i = defender, wrap?.slot != i, !motion[i].busy, !blocked(i) else { return }
        if phase == .inFlight && flight != nil {
            guard ticks-lastJump >= 39 else { return }
            motion[i].jump = 23; lastJump = ticks
        } else if phase == .running || phase == .aiming || phase == .exchange {
            guard ticks-lastDive >= 39, let v = diveVector(i) else { return }
            motion[i].dive = 23; diveLaunch = ticks; lastDive = ticks
            coverage[i].launchDive(v)
        }
    }
    // Difficulty is inverted for the CPU offense. Apply the selected
    // player's help from scratch, so switches never accumulate bonuses.
    private var assistance: Double { Double(3-level)/3 }
    private var burst: Double { phase == .inFlight && !returning ? 1+0.25*assistance : 1 }
    var playerSpeedCap: Double { cap(for:defender) }
    private func diveVector(_ i: Int) -> Point? {
        let runner = carrier.flatMap { $0 >= 0 ? receivers[$0] : nil } ?? qb
        let lead = runner.pos + runner.velocity*4 - coverage[i].pos
        return SkillMove.lunge(coverage[i].velocity,toward:lead,cap:cap(for:i))
    }
    private mutating func runnerVelocity(_ v: Point) {
        if let i = interceptor { coverage[i].velocity = v; return }
        guard let i = carrier else { return }
        if i < 0 { qb.velocity = v }
        else { receivers[i].velocity = v }
    }
    var runnerMotion: Point {
        if let i = interceptor { return coverage[i].velocity }
        if let i = carrier, i >= 0 { return receivers[i].velocity }
        return qb.velocity
    }
    mutating func moveRunner(_ flick: Point, restore: Point? = nil) {
        guard phase == .running, wrap == nil, dive == 0, truck == 0, stutter == 0 else { return }
        if let restore = restore { runHeading = restore }
        guard flick.length > 0 else { return }
        let v = runnerMotion
        if abs(flick.y) > 0.85*abs(flick.x) {
            // s_check_human_control brakes longitudinal motion before drag.
            runnerVelocity(Point(v.x*0.1, flick.y < 0 ? -sidestep : sidestep))
            if contested { sidestep *= 0.925 }
            cutTick = ticks; evade = 9
        } else if interceptor == nil ? flick.x > 0 : flick.x < 0 {
            if canKneel { kneel(); return }
            let limit = carryStrength >= 8 ? 2:1
            if contested && !returning && interceptor == nil && defender == nil && trucksUsed < limit &&
                coverage.indices.contains(where: { motion[$0].down == 0 && !blocked($0) && SkillMove.headOn(coverage[$0].pos-ballSpot) }) {
                truck = 20; trucksUsed += 1
            } else {
                dive = SkillMove.diveTicks
                runnerVelocity(Point(v.x*1.9,v.y*1.7))
            }
        } else {
            if returning && canKneel { kneel(); return }
            stutter = SkillMove.stutterTicks
            runnerVelocity(Point(v.x*0.1,v.y))
        }
    }

    // A wrap, dive or knockdown is kept on the player that started it,
    // even if the user switches to a teammate before contact.
    private mutating func advanceMotion(_ i: Int) -> Bool {
        if motion[i].jump > 0 { motion[i].jump -= 1 }
        if motion[i].down > 0 {
            motion[i].down -= 1
            coverage[i].velocity = coverage[i].velocity*0.81
            coverage[i].pos = coverage[i].pos+coverage[i].velocity
            return true
        }
        if motion[i].dive > 0 {
            motion[i].dive -= 1
            coverage[i].velocity = coverage[i].velocity*0.94
            coverage[i].pos = coverage[i].pos+coverage[i].velocity
            if motion[i].dive == 0 { motion[i].down = 40; motion[i].missedDive = true }
            return true
        }
        return false
    }
    var carryPose: ContactRating.Pose {
        if catchHigh && ticks-caughtAt < 23 && stutter == 0 && truck == 0 && ticks-truckAt >= 15 {
            return .catchHigh
        }
        return .run
    }
    var passerSet: Bool { ticks > 30 && qb.velocity.length < 0.3 }
    private(set) var wrap: Wrap?
    private mutating func contact(at pos: Point) -> Bool {
        if var hold = wrap {
            if hold.advance() { tackler = hold.slot; wrap = nil; return true }
            wrap = hold
            return false
        }
        guard runAge > 7 && evade == 0 && !diving else { return false }
        let slot = (carrier ?? -1)+1
        let body = slot == 0 ? qb : receivers[slot-1]
        let role = ["QB","WR","WR","TE","WR","RB"][slot]
        let runner = athletes?.offenseContact[slot] ?? ContactRating(role,carryStrength,5)
        var closest = Double.infinity, near = 0, who: Int?
        for i in coverage.indices where motion[i].down == 0 && !blocked(i) {
            let delta = coverage[i].pos-pos
            let d = delta.length
            if d <= 24 { near += 1 }
            let bonus = i == defender ? 5+3*assistance:0
            let reach = returning || !contested ? 17:runner.reach+bonus
            if motion[i].dive == 23 { continue } // contact precedes a new AI launch
            let hit = motion[i].dive > 0 ? ContactRating.diveHits(coverage[i],carrier:body,pose:carryPose) : d < reach
            if hit && d < closest { closest = d; who = i }
        }
        if contested && !returning {
            for i in front.indices where front[i].free {
                let d = (front[i].rusher.pos-pos).length
                if d <= 24 { near += 1 }
                if d < runner.reach && d < closest { who = 7+i; closest = d }
            }
        }
        guard let i = who else { return false }
        if truck > 0 && i < coverage.count {
            truck = 0
            let relative = coverage[i].pos-pos
            let chance = SkillMove.truckChance(level,carryStrength,tacklePower(i))
            if relative.x >= 0 && abs(relative.y) <= 14 && near == 1 && Double.random(in:0..<1) < chance {
                motion[i] = DefenderMotion(down:52)
                coverage[i].velocity = Point(1.2,relative.y < 0 ? -1.3:1.3)
                runnerVelocity(runnerMotion*0.6); truckAt = ticks
                return false
            }
        }
        if i < coverage.count && motion[i].dive > 0 {
            impact = DiveImpact(coverage[i],remaining:motion[i].dive)
        }
        if !contested || returning || carrier == -1 || impact != nil {
            tackler = i
            return true
        }
        let position = i >= 7 ? "DL":([2,4,5].contains(i) ? "MLB":"DB")
        let opponent = athletes?.defenseContact[i] ?? ContactRating(position,tacklePower(i),5)
        let bonus = i == defender ? 1.25*(1+0.25*assistance):1
        var grapple = Wrap(slot:i,limit:runner.limit,force:opponent.force*bonus)
        if grapple.advance() { tackler = i; return true }
        // Preserve the contact spot through the wrestle. Other players
        // continue to move, but this defender cannot be picked up by a block.
        wrap = grapple
        runnerVelocity(.zero)
        if i < coverage.count { coverage[i].velocity = .zero }
        else { front[i-7].rusher.velocity = .zero }
        return false
    }

    mutating func snapCPU(run: Bool, release: Int? = nil, need: Int = 10, down: Int = 1) {
        yardsNeeded = max(1,need)
        lateDown = down >= 3
        readAt = run ? nil : release
        lastRead = readAt.map { $0+38 }
        if run { giveBall(); return }
        touchDown(Point(300,140))
        drag(Point(245,140))
    }
    // Frame of arrival matters only to the decision. Physical contact is
    // resolved separately. A retreating defender cannot hurry a throw.
    private var pocketDistance: Double { threat.pressure }
    var underPressure: Bool { pocketDistance < 45 }
    private var threat: (pressure: Double, arrival: Double) {
        var nearest = 9999.0, arrival = Double.infinity
        func measure(_ d: Runner) {
            let u = d.pos-qb.pos, v = d.velocity-qb.velocity
            let dist = max(0.001,u.length)
            nearest = min(nearest,dist)
            let closing = -(u.x*v.x+u.y*v.y)/dist
            if closing > 0.15 {
                let eta = max(0,(dist-16)/closing)
                arrival = min(arrival,eta)
                if eta < 9 { nearest = min(nearest,17) }
                else if eta < 18 { nearest = min(nearest,44) }
            }
        }
        for i in coverage.indices where motion[i].down == 0 && !blocked(i) { measure(coverage[i]) }
        for pair in front where pair.free { measure(pair.rusher) }
        return (nearest,arrival)
    }

    // RBDefense.flight, speedForDistance and cpuArcClear. CPU passes
    // target an 18-unit catch height. Human aim still starts at the hand.
    static func cpuFlight(from origin: Point, to target: Point, arc: Double) -> (ball: Flight, ticks: Int) {
        let delta = target-origin, distance = delta.length
        var lo = 1.05, hi = 18.5
        func solve(_ speed: Double) -> (Flight, Int, Double) {
            let launch = Flight(ground:origin,heading:delta.unit,speed:speed,vertical:max(1.85,speed*arc),height:1)
            var f = launch
            repeat { f.step() } while f.tick < 150 && (f.vertical >= 0 || f.height > 18)
            return (launch,f.tick,(f.ground-origin).length)
        }
        for _ in 0..<24 {
            let mid = (lo+hi)/2
            if solve(mid).2 < distance { lo = mid } else { hi = mid }
        }
        let result = solve((lo+hi)/2)
        return (result.0,result.1)
    }
    static func clears(_ f: Flight, distance: Double, defender: Point) -> Bool {
        let p = defender-f.ground
        let along = p.x*f.heading.x+p.y*f.heading.y
        if along < 8 || along > min(160,distance*0.65) { return true }
        let cross = abs(p.x*f.heading.y-p.y*f.heading.x)
        if cross >= 18 && (cross >= 25 || along >= 48) { return true }
        let remaining = 1-along*0.014/(f.speed*0.986)
        if remaining <= 0 { return true }
        let t = log(remaining)/log(0.986)
        return f.height+t*f.vertical-0.04*t*(t+1) >= 38
    }
    private func safeArc(to target: Point, preferred: Double) -> Flight? {
        let distance = (target-qb.pos).length
        guard distance >= 24 else { return nil }
        let arcs = distance > 630 ? [max(0.40,preferred),0.46,0.50]:[max(distance > 260 ? 0.44:0.35,preferred),0.47,0.53,0.59]
        for ratio in arcs {
            let f = Self.cpuFlight(from:qb.pos,to:target,arc:ratio).ball
            func blocks(_ pos: Point) -> Bool { !Self.clears(f,distance:distance,defender:pos) }
            if coverage.indices.contains(where:{ motion[$0].down == 0 && blocks(coverage[$0].pos) }) { continue }
            if front.contains(where:{ $0.free && blocks($0.rusher.pos) }) { continue }
            return f
        }
        return nil
    }
    private mutating func releaseCPU(_ f: Flight) {
        dots = []; aim = nil; pull = nil; readAt = nil
        plot(f); releasedAt = ticks; phase = .inFlight
    }
    private mutating func abandonPass(scramble: Bool) {
        // A throwaway still flies through the game. Try the other sideline
        // before tucking the ball if a free rusher can reach the near arc.
        if !scramble {
            let targets = qb.pos.y >= 240 ? [438.0,42.0]:[42.0,438.0]
            for y in targets {
                if let f = safeArc(to:Point(qb.pos.x+75,y),preferred:0.43) {
                    threwAway = true; releaseCPU(f); return
                }
            }
        }
        readAt = nil
        drag(Point(300,140)); lift(Point(300,140))
        releasedAt = 0
    }
    // Production snaps scan the routes once per simulation tick. The explicit
    // snapCPU release override is reserved for drills and scripted replays.
    private var earlyRun = false
    private var speedRating: Double { athletes?.qbSpeed ?? 5 }
    private var runScale: Double { [0.60,0.80,1,1.1][3-level] }
    private func openLane() -> Point? {
        var offsets = [Point]()
        for i in coverage.indices where motion[i].down == 0 { offsets.append(coverage[i].pos-qb.pos) }
        offsets.append(contentsOf:front.map { $0.rusher.pos-qb.pos })
        return SkillMove.lane(among:offsets)
    }
    private mutating func tuck(_ lane: Point) {
        abandonPass(scramble:true)
        runHeading = lane
    }
    private var passer: QuarterbackRead?
    mutating func startCPU(run: Bool, context: PlayContext, recognition: Double = .random(in:0..<1),
                           runRoll: Double = .random(in:0..<1)) {
        guard phase == .ready else { return }
        carrierRead = CarrierRead(context)
        if run && speedRating >= 5 && runRoll < (speedRating-4)*0.07*runScale {
            carrier = -1; phase = .running; return
        }
        earlyRun = speedRating >= 5 && runRoll < (speedRating-4)*0.12*runScale
        snapCPU(run:run,need:context.need,down:context.down)
        if !run {
            passer = QuarterbackRead(context,arm:arm,level:3-level,shown:shownCall,scheme:scheme,roll:recognition)
        }
    }
    // Use the current velocity to evaluate space. Only the nominated pass
    // needs the costlier iterative flight calculation.
    private func scan(_ i: Int) -> ReceiverRead? {
        let r = receivers[i], distance = (r.pos-qb.pos).length
        guard r.pos.x-qb.pos.x >= 18, distance >= 30, distance <= arm.maxRange else { return nil }
        let frames = max(24,min(86,18+distance*0.145))
        let cap = min(3.3,max(0.7,routeAcceleration(i)*0.94/0.06))
        let v = r.velocity.length > cap ? r.velocity.unit*cap:r.velocity
        let target = Point(max(165,min(2435,r.pos.x+v.x*frames*0.88)),
                           max(95,min(385,r.pos.y+v.y*frames*0.81)))
        let aim = target-qb.pos, len = max(1,aim.length)
        var now = 250.0, future = 250.0, lane = 250.0
        var frontThreat = 0.0, catchThreat = 0.0
        func consider(_ db: Runner) {
            let offset = db.pos-r.pos
            let velocity = Point(max(-4,min(4,db.velocity.x)),max(-4,min(4,db.velocity.y)))
            let gap = (target-(db.pos+velocity*(frames*0.85))).length
            now = min(now,offset.length)
            future = min(future,gap)
            if offset.x >= -10 && offset.x < 95 && abs(offset.y) < 44 && gap < 68 {
                frontThreat = max(frontThreat,(1-abs(offset.y)/44)*(1-max(0,offset.x-48)/110))
            }
            catchThreat = max(catchThreat,1-gap/46)
            let p = db.pos-qb.pos
            let along = (p.x*aim.x+p.y*aim.y)/(len*len)
            if along > 0.52 && along < 1.12 {
                let cross = abs(p.x*aim.y-p.y*aim.x)/len
                lane = min(lane,cross)
                if cross < 31 && gap < 62 { catchThreat = max(catchThreat,(31-cross)/31*0.65) }
            }
        }
        for j in coverage.indices where motion[j].down == 0 { consider(coverage[j]) }
        for pair in front { consider(pair.rusher) }
        let safe = distance > 540 ? 46.0 : distance > 340 ? 39 : distance > 200 ? 33 : 27
        let danger = (frontThreat > 0.42 && future < 43) || future < 25 || (future < 36 && now < 29) || catchThreat > 0.68
        let open = !danger && now >= safe && future >= 34 && (lane >= 18 || future >= 52)
        let risk = min(130,max(0,50-future)*1.9+max(0,32-now)*0.8+frontThreat*58+catchThreat*62)
        return ReceiverRead(slot:i,distance:distance,depth:max(0,(r.pos.x-scrimmage)/20),
                            projectedGain:max(0,v.x)*min(45,frames)*0.75/20,
                            separation:now,future:future,risk:risk,dangerous:danger,open:open)
    }
    // defense-performance.js extrapolates from observed motion. The QB
    // cannot look into the route table and know the receiver's next cut.
    private func lead(_ i: Int, checkArc: Bool) -> Flight? {
        let runner = receivers[i], pos = runner.pos
        let ratio = (pos-qb.pos).length > 310 ? 0.44:0.35
        let cap = min(3.5,max(0.5,routeAcceleration(i)*0.94/0.06))
        let v = runner.velocity.length > cap ? runner.velocity.unit*cap:runner.velocity
        let runway = v.x > 0.35 && !coverage.indices.contains { j in
            let d = coverage[j].pos-pos
            return motion[j].down == 0 && d.x > 0 && d.x < 95 && abs(d.y) < 30
        }
        let factor = v.x > 0.35 ? (runway ? 1.0:0.88):0.86
        var target = pos
        for _ in 0..<4 {
            let t = Double(min(85,Self.cpuFlight(from:qb.pos,to:target,arc:ratio).ticks))
            let extra = runway ? min(10,max(2,v.x*t*0.09)):0
            target.x = min(2435,max(165,pos.x+v.x*t*factor+extra))
            target.y = min(385,max(95,pos.y+v.y*t*min(factor,0.91)))
        }
        guard target.x > qb.pos.x+20 else { return nil }
        if !checkArc { return Self.cpuFlight(from:qb.pos,to:target,arc:ratio).ball }
        if (target-qb.pos).length > arm.maxRange { target = qb.pos+(target-qb.pos).unit*(arm.maxRange*0.97) }
        if let f = safeArc(to:target,preferred:ratio) { return f }
        for fraction in runway ? [0.94,0.84,0.76]:[0.80,0.65,0.50] {
            let retry = pos+(target-pos)*fraction
            if retry.x >= qb.pos.x+22, let f = safeArc(to:retry,preferred:ratio) { return f }
        }
        return nil
    }
    private mutating func deliver(_ launch: Flight, errorOverride: Double? = nil) {
        var f = launch
        let miss = live && Double.random(in:0..<1) < 0.08
        let error = errorOverride ?? (miss ? (Bool.random() ? 1.0 : -1.0)*Double.random(in:1.2...2.8):0)
        f.heading = f.heading.rotated(degrees:error)
        releaseCPU(f)
    }
    private func projectedDefense(_ point: Point, receiver: Point, frames: Double) -> (gap: Double, front: Bool) {
        var gap = 9999.0, fronted = false
        func sample(_ player: Runner) {
            let velocity = Point(max(-4,min(4,player.velocity.x)),max(-4,min(4,player.velocity.y)))
            let d = (player.pos+velocity*(frames*0.85)-point).length, delta = player.pos-receiver
            gap = min(gap,d)
            if delta.x >= -8 && delta.x < 90 && abs(delta.y) < 31 && d < 43 { fronted = true }
        }
        for j in coverage.indices where motion[j].down == 0 { sample(coverage[j]) }
        for pair in front { sample(pair.rusher) }
        return (gap,fronted)
    }
    private(set) var intended: Int?
    private(set) var accurate = false
    private mutating func attempt(_ r: ReceiverRead, plan: QuarterbackRead, hot: Bool) -> Bool {
        let i = r.slot
        guard let candidate = lead(i,checkArc:true) else { return false }
        var at = candidate
        repeat { at.step() } while at.tick < 150 && (at.vertical >= 0 || at.height > 18)
        let pos = receivers[i].pos
        let final = projectedDefense(at.ground,receiver:pos,frames:Double(min(95,at.tick)))
        guard final.gap >= 27 && !final.front else { return false }
        let onTarget = Double.random(in:0..<1) < plan.aimChance(forced:!hot && !r.open)*(1-0.03*crowdStrength)
        var launch = candidate
        if !onTarget {
            // Perpendicular miss on the less crowded side. Validate the
            // new arc too, so the miss cannot pass through a free rusher.
            let dir = candidate.heading
            let spread = 17+(10-plan.accuracy)*1.55+Double.random(in:0..<11)
            let delta = Point(-dir.y,dir.x)*spread
            let horizon = min(85,max(24,18+(at.ground-qb.pos).length*0.145))
            func option(_ p: Point) -> (point: Point, gap: Double) {
                let point = Point(min(2435,max(qb.pos.x+22,p.x)),max(90,min(390,p.y)))
                return (point,projectedDefense(point,receiver:pos,frames:horizon).gap)
            }
            let a = option(at.ground+delta), b = option(at.ground-delta)
            let target = a.gap >= b.gap ? a.point:b.point
            guard let adjusted = safeArc(to:target,preferred:candidate.vertical/candidate.speed) else { return false }
            launch = adjusted
        }
        intended = i
        accurate = onTarget
        releaseCPU(launch)
        return true
    }
    private mutating func decide(_ plan: QuarterbackRead) {
        let ms = Double(ticks)*1000/60, pressure = pocketDistance
        let regular = ms >= plan.earliest(pressure)
        guard regular || (plan.recognized && ms >= plan.hotAt) else { return }
        let reads = receivers.indices.compactMap { scan($0) }
        let outOfTime = ms >= plan.deadline(pressure)
        func ranked(_ value: (ReceiverRead) -> Double?) -> [ReceiverRead] {
            reads.compactMap { read in value(read).map { (read,$0) } }
                .sorted { $0.1 > $1.1 }.map { $0.0 }
        }
        if regular {
            for r in ranked({ plan.score($0,ms:ms,pressure:pressure) }) {
                if !plan.release(r,ms:ms,pressure:pressure) {
                    if outOfTime { continue }
                    break
                }
                if attempt(r,plan:plan,hot:false) { return }
            }
        }
        if plan.recognized && ms >= plan.hotAt {
            for r in ranked({ plan.hotScore($0,ms:ms) }) {
                if attempt(r,plan:plan,hot:true) { return }
            }
        }
        if outOfTime {
            // No catchable lane. The ball still has to clear the rush on a throwaway.
            let keep = min(0.62,max(0.10,0.10+0.072*(speedRating-1)))
            if Double.random(in:0..<1) < keep, let lane = openLane() { tuck(lane) }
            else { abandonPass(scramble:false) }
        }
    }

    // Forced release for the passing drills and explicit timing fixtures.
    mutating func throwCPU(errorOverride: Double? = nil) {
        guard phase == .aiming else { return }
        let scheduled = readAt != nil, pressure = pocketDistance
        var best = -Double.infinity, choice: Flight?
        for i in receivers.indices {
            if scheduled && i == 4 && ticks < 93 && !(lateDown && yardsNeeded <= 4) &&
                !(pressure < 25 && ticks >= 39) { continue }
            let read = scan(i)
            if scheduled { guard let read = read, read.future >= 27, !read.dangerous else { continue } }
            let score = read.map { r -> Double in
                let bonus = r.open ? 1000.0:0
                return bonus+r.separation*0.38+min(r.future,100)*0.7-r.risk*1.75+2.85*min(r.gain,Double(yardsNeeded))
            } ?? -10000
            if score > best, let f = lead(i,checkArc:scheduled) { choice = f; best = score }
        }
        if let f = choice { deliver(f,errorOverride:errorOverride) }
        else if let limit = lastRead, ticks < limit && pressure >= 22 { readAt = min(limit,ticks+6) }
        else { abandonPass(scramble:pressure < 22 && Double.random(in:0..<1) < 0.40) }
    }

    mutating func touchDown(_ point: Point) {
        guard phase == .ready else { return }
        pull = Pull(at: point)
    }

    mutating func drag(_ point: Point) {
        guard phase == .ready || phase == .aiming else { return }
        pull?.move(point)
        if pull?.armed == true { phase = .aiming; refreshGuide() }
    }

    mutating func secondFinger() {
        guard phase == .aiming else { return }
        pull?.cycle(extended: extended)
        refreshGuide()
    }

    private mutating func refreshGuide() {
        guard let p = pull, p.vector.length >= 20 else {
            aim = nil; dots = []; return
        }
        if aim != nil && p.vector == cachedVector && p.mode == cachedMode { return }
        cachedVector = p.vector
        cachedMode = p.mode
        let f = arm.launch(from: .zero, pull: p.vector, mode: p.mode)
        aim = f
        // Dot positions are relative to the QB, so the dropback moves the arc.
        dots = f.dots(skill: arm.skill)
    }

    mutating func lift(_ point: Point, errorOverride: Double? = nil) {
        guard phase == .ready || phase == .aiming, var p = pull else { return }
        p.lift(point)
        guard p.armed else { pull = nil; return }
        pull = p
        dots = []
        aim = nil
        releasedAt = ticks
        if p.keeper {
            carrier = -1
            phase = .running
            qb.velocity = .zero
            return
        }
        var error = 0.0
        if let specified = errorOverride {
            error = specified
        } else if live && Double.random(in: 0..<1) < (p.mode == .lob ? 0.31 : 0.08) {
            error = (Bool.random() ? 1.0 : -1.0) * Double.random(in: 1.2...2.8)
        }
        if errorOverride == nil && crowdStrength > 0 && Double.random(in:0..<1) < 0.06*crowdStrength {
            error += (Bool.random() ? 1.0:-1.0)*Double.random(in:1...2.4)
        }
        let f = arm.launch(from: qb.pos, pull: p.vector, mode: p.mode, error: error)
        plot(f)
        phase = .inFlight
    }

    mutating func steer(_ direction: Point) {
        if phase == .running && direction.length >= SkillMove.deadZone { runHeading = direction.unit }
    }

    mutating func cancelGesture() {
        guard phase == .aiming || phase == .ready else { return }
        if contested {
            pull = nil
            dots = []
            aim = nil
            if phase == .aiming { carrier = -1; phase = .running }
        } else {
            self = PassingDrill(concept: concept, strength: arm.strength, live: live, extended: extended)
        }
    }

    mutating func advance(_ dt: Double) {
        guard dt.isFinite && dt > 0 && phase != .ready && phase != .dead else { return }
        leftover += dt
        while leftover + 1e-10 >= Self.step && phase != .dead {
            leftover -= Self.step
            tick()
        }
    }

    private mutating func tick() {
        ticks += 1
        defer {
            if coast > 0 {
                coast -= 1
                if coast == 0 { control(.zero) }
            }
        }
        if phase == .loose { chaseSpill(); return }
        if phase == .exchange {
            let gap = receivers[4].pos-qb.pos
            qb.chase(takeoff+Point(-34,0),acceleration:athletes?.acceleration[0] ?? 0.104)
            qb.facing = 1
            receivers[4].chase(qb.pos,acceleration:athletes?.acceleration[5] ?? 0.154)
            if gap.length < 40 || ticks >= 78 {
                carrier = 4; exchangeAt = ticks; phase = .running
                runHeading = Point(1,0)
            }
        } else if phase == .aiming {
            qb.chase(Point(takeoff.x - 64, takeoff.y), acceleration: athletes?.acceleration[0] ?? 0.104)
            qb.facing = 1
            if live && !contested && ticks >= pressure { end(.sack, at: qb.pos); return }
        }
        if phase == .running {
            runAge += 1
            if sidestep < 2.1 { sidestep = min(2.1,sidestep+0.003) }
            if evade > 0 { evade -= 1 }
            if let i = interceptor { returnInterception(i); return }
            if passer != nil && carrier == -1 && qb.pos.x >= scrimmage { runHeading = Point(1,0) }
            if truck > 0 {
                truck -= 1
                if truck == 0 { runnerVelocity(runnerMotion*0.5); stutter = 8 }
            }
            if let i = carrier, wrap == nil {
                let braking = stutter > 0 || dive > 0 || cutTick == ticks-1
                if var read = carrierRead, !braking && truck == 0 && !returning {
                    // Include engaged defenders. They still occupy a lane.
                    var defenders = coverage.indices.compactMap { motion[$0].down == 0 ? coverage[$0]:nil }
                    for pair in front { defenders.append(pair.rusher) }
                    let pos = ballSpot
                    runHeading = read.aim(at:pos,line:scrimmage,age:runAge-1,defenders:defenders)
                    carrierRead = read
                }
                let origin = ballSpot
                let destination = braking ? origin : origin + runHeading * 100
                if i == -1 { qb.chase(destination, acceleration: athletes?.acceleration[0] ?? 0.107) }
                else {
                    // Long sprints gradually lose pace. Recovery on a new
                    // possession resets the cost, including returns.
                    let fresh = athletes.map { 65+Int(10*$0.stamina[i+1]) } ?? 125
                    let cost = contested && !returning ? max(0,runAge-fresh) : 0
                    let stamina = 1-min(0.25,Double(cost)*0.00095)
                    let skill = athletes?.acceleration[i+1] ?? (0.138*pace)
                    let accel = returning ? (returnAcceleration ?? skill):skill
                    receivers[i].chase(destination, acceleration: accel*stamina)
                }
                if var read = carrierRead, !braking && truck == 0 && !returning {
                    // Runner.chase integrated acceleration and drag. Replace
                    // that step with the cut-adjusted displacement once.
                    let accel = athletes?.acceleration[i+1] ?? (i < 0 ? 0.107:0.138*pace)
                    let v = read.limit(runnerMotion,cap:accel*0.94/0.06,age:runAge-1)
                    carrierRead = read
                    runnerVelocity(v)
                    if i < 0 { qb.pos = origin+v } else { receivers[i].pos = origin+v }
                }
            }
        }
        let air = phase == .inFlight
        if returning {
            returnTick()
            if phase != .running { return }
        } else {
            moveUnits(air:air)
            if phase == .dead { return }
            // Make the decision on the simulation clock, after contact and
            // before the first airborne tick. A real closing rush can hurry it.
            if phase == .aiming, let plan = passer {
                decide(plan)
                if phase == .aiming && earlyRun && ticks >= 39 {
                    let rush = threat
                    if rush.pressure < 60 || rush.arrival < 24, let lane = openLane() { tuck(lane) }
                }
            }
            else if phase == .aiming, let scheduled = readAt {
                let danger = ticks >= 26 && pocketDistance < 38
                if ticks >= scheduled || danger { throwCPU() }
            }
        }
        // Resolve the play after the runners and coverage have both moved.

        if phase == .running {
            // The last frame of each gesture still integrates velocity and
            // checks the line, boundary and contact before spotting the ball.
            if stutter > 0 { stutter -= 1 }
            let landingDive = dive == 1
            if dive > 0 { dive -= 1 }
            let pos = ballSpot
            if pos.x >= Self.goal { end(.touchdown, at: pos); return }
            let tackled = !landingDive && contact(at:pos)
            if tackled && contested && !returning && !diving && pos.x > 320 && pos.x < 2280 &&
                abs(pos.y-240) < 163 && Double.random(in:0..<1) < (0.019-Double(carryStrength)*0.001) {
                spillBall(sign:Bool.random() ? 1:-1)
                return
            }
            outOfBounds = pos.y < 72 || pos.y > 408
            if landingDive || pos.y < 72 || pos.y > 408 || tackled || pos.x < 110 || runAge >= (contested ? 1200 : (live ? 300 : 66)) {
                end(stoppedRun(at:pos.x, tackled:tackled), at:pos)
            }
            return
        }
        guard air, var f = flight else { return }
        f.step()
        flight = f
        let ball = f.ground
        if ball.y < 72 || ball.y > 408 || ball.x > 2500 { end(.out); return }
        if f.height <= 0 || f.tick >= 300 {
            end(deflections.count == 0 ? .miss:.breakup); return
        }
        guard f.tick >= deflections.playableAt else { return }
        let humanDefense = defender != nil || athletes?.cpuCatching == true
        let window = CatchWindow(level:humanDefense ? 3-level:level)
        var target: Int?
        var separation = Double.infinity
        if f.vertical < 0 && f.height <= 60 {
            for i in receivers.indices {
                let skill = athletes?.receiving[i] ?? 5
                if contested && leaps[i] < 0 && CatchWindow.canLeap(receivers[i],skill:skill,ball:ball,marker:marker) {
                    leaps[i] = ticks
                }
                guard CatchWindow.inReach(height:f.height,leaping:leaping(i)) else { continue }
                let pos = receivers[i].pos
                guard (72...408).contains(pos.y) else { continue }
                let distance = (pos-ball).length
                let reach = contested ? window.receiver(skill:athletes?.receiving[i] ?? 5,cpu:humanDefense,
                                                         assisted:accurate && intended == i && deflections.count == 0):19
                if distance <= reach && distance < separation && (pos-landing).length <= 100 {
                    target = i; separation = distance
                }
            }
        }
        if deflections.count < 2 {
            let selectedGap = accurate && target == intended && deflections.count == 0 ? min(14,separation):separation
            if let i = defender, !challenged, !blocked(i), motion[i].down == 0 && motion[i].dive == 0,
               (72...408).contains(coverage[i].pos.y) {
                let mine = (coverage[i].pos-ball).length
                let jumping = motion[i].jump > 0
                let contest = target != nil && selectedGap <= 25 &&
                    ballSkills.closeEnough(mine:mine,theirs:selectedGap,jumping:jumping)
                let radius = window.defender(skill:athletes?.ballSkill[i] ?? 5,humanTeam:true,selected:true,jump:jumping)
                let contact = mine <= radius && f.height <= (jumping ? 60.0:30.0) && (coverage[i].pos-qb.pos).length >= 100
                if contest || (target == nil && contact) {
                    challenged = true
                    if let outcome = ballSkills.result(contested:contest,jumping:jumping,roll:Double.random(in:0..<1)) {
                        if outcome == .pick { beginInterception(by:i,at:ball) }
                        else { deflector = i; deflect(f,by:coverage[i]) }
                        return
                    }
                }
            }
            var nearest = Double.infinity, closest: Int?
            for i in coverage.indices where i != defender && !attempted.contains(i) && !blocked(i) && motion[i].down == 0 {
                let db = coverage[i], distance = (db.pos-ball).length
                let height = motion[i].jump > 0 ? 60.0:motion[i].dive > 0 ? 15.0:30.0
                guard f.height <= height && distance < nearest && (72...408).contains(db.pos.y),
                      (db.pos-qb.pos).length >= 100 else { continue }
                let reach = window.defender(skill:athletes?.ballSkill[i] ?? 5,humanTeam:humanDefense,
                                            selected:false,jump:false)
                if distance <= reach { nearest = distance; closest = i }
            }
            if let i = closest {
                let db = coverage[i]
                let low = window.low(skill:athletes?.ballSkill[i] ?? 5,bullet:mode == .bullet)
                let effective = nearest/(humanDefense ? 0.85*0.55:0.85)
                if contested && motion[i].dive == 0 &&
                    ((motion[i].jump == 0 && f.height < low) || separation-5 < effective) {
                    deflector = i; deflect(f,by:db); return
                }
                attempted.insert(i)
                if !humanDefense || Double.random(in:0..<1) < 0.60 {
                    beginInterception(by:i,at:ball); return
                }
            }
        }
        if let i = target {
            if contested && !leaping(i) && f.height < window.low(skill:athletes?.receiving[i] ?? 5,bullet:mode == .bullet) {
                deflect(f,by:receivers[i]); return
            }
            if deflections.count == 0 && crowdStrength > 0 && Double.random(in:0..<1) < 0.04*crowdStrength {
                crowdDrop = true; end(.miss); return
            }
            carrier = i; caughtAt = ticks; catchHigh = leaping(i)
            let pos = receivers[i].pos
            if pos.x >= Self.goal { end(.touchdown, at: pos) }
            else { phase = .running }
            return
        }
        if f.height <= 1 { end(deflections.count == 0 ? .miss:.breakup) }
    }

    // The flight can be redirected by either side. Keep the cause for the
    // booth instead of inferring a swat or a throwaway from the final bounce.
    private(set) var deflector: Int?
    var defenseTip: Bool { deflector != nil }
    private(set) var threwAway = false
    var missedPick: Bool { !attempted.isEmpty && interceptor == nil }
    private var attempted = Set<Int>()
    private(set) var deflections = Deflections()
    private mutating func deflect(_ ball: Flight, by player: Runner) {
        var f = ball
        let heading = player.velocity.length > 0.1 ? player.velocity:Point(player.facing,0)
        deflections.tip(&f,toward:heading,turn:Double.random(in:-20...20),speed:Double.random(in:1.1...2),
                        lift:Double.random(in:0...ball.height*0.1),delay:Int.random(in:30...45))
        plot(f)
    }


    // blocking.js re-engages a free defender within 70 room units.
    // Advance the center and eligible receivers into their lanes. Each
    // player can tie up one pursuer, and either side can run past the pair.
    private mutating func runBlocks() -> Set<Int> {
        var assigned = Set<Int>()
        let active = handoff || carrier == -1
        let point = ballSpot
        let rating = 1+Double(blockRating-5)*0.05
        let gain = [1.0,1.2,1.38,1.35][level]
        let drive = max(0,Double(ticks-5))*0.90
        let middle = Point(scrimmage-17+min(drive,132),takeoff.y)
        for i in coverage.indices where hold[i] > 0 {
            hold[i] -= 1
            if hold[i] == 0 {
                pickup[i] = -1
                hold[i] = -1
                continue
            }
            let offset = i%2 == 0 ? 0.21 : -0.21
            let push = Point(0.55*rating,offset)
            let spot = coverage[i].pos + push
            coverage[i].pos = spot; coverage[i].velocity = push
            coverage[i].facing = -1
            let blocker = pickup[i]
            let at = spot-Point(17,0)
            var player = blocker == 5 ? centerBlock : receivers[blocker]
            let gap = at-player.pos
            player.velocity = gap.unit*min(2.25,gap.length)
            player.pos = player.pos+player.velocity
            player.facing = 1
            if blocker == 5 { centerBlock = player } else { receivers[blocker] = player }
        }
        for b in [5,2,0,1,3] where b != carrier && !pickup.contains(b) {
            let start = b == 5 ? centerBlock.pos:receivers[b].pos
            if start.x < point.x-32 || (b == 5 && !active) { continue }
            var choice: Int?
            var best = 70.0
            for i in coverage.indices where hold[i] == 0 && !motion[i].busy && wrap?.slot != i {
                let pos = coverage[i].pos
                if pos.x < point.x-6 || pos.x < start.x-20 { continue }
                let gap = (start-pos).length
                if gap < best { choice = i; best = gap }
            }
            guard let i = choice else { continue }
            assigned.insert(b)
            if best <= (i == defender ? 19:28) {
                pickup[i] = b
                let length = 64 + (concept*13 + i*7 + b*23)%39
                hold[i] = Int(Double(length)*gain*rating*(i == defender ? 0.46:1))
            } else {
                let aim = coverage[i].pos-Point(12,0)
                if b == 5 { centerBlock.chase(aim,acceleration:0.15) }
                else { receivers[b].chase(aim,acceleration:0.15) }
            }
        }
        if !pickup.contains(5) && !assigned.contains(5) { centerBlock.chase(middle,acceleration:0.155) }
        return assigned
    }

    private func breakOnPass(_ i: Int, at mark: Point, remaining: Double) -> Bool {
        guard let flight = flight, flight.tick >= (athletes?.reaction[i] ?? 29),
              [0,1,3,6].contains(i) else { return false }
        let safety = i == 3 || i == 6
        let deep = PassAssignments.deep(i,scheme)
        let zone = assignments.zone(i,scheme,scrimmage)
        if deep && mark.x < zone.point.x-45 { return false }
        func near(_ r: Runner,_ frames: Double,_ range: Double) -> Bool {
            (r.pos+r.velocity*min(frames,remaining)-mark).length < range
        }
        let distance = (mark-coverage[i].pos).length
        let j = assignments.primary[i]
        if j >= 0 && near(receivers[j],14,145) && distance <= 310 { return true }
        guard abs(mark.y-zone.point.y) <= zone.width/2+32, abs(mark.x-zone.point.x) < (deep ? 290:185),
              (safety && scheme > 0 && distance <= 235) || (scheme >= 2 && distance < 125) else { return false }
        return receivers.contains { near($0,12,115) }
    }

    private mutating func tryJump(_ i: Int, at mark: Point, remaining: Double) {
        guard let f = flight, !motion[i].busy, !motion[i].jumpTried,
              f.tick >= (athletes?.reaction[i] ?? 29), f.vertical < 0, (16...60).contains(f.height),
              remaining <= 9, (coverage[i].pos-mark).length <= 32,
              (coverage[i].pos-f.ground).length <= 62 else { return }
        motion[i].jumpTried = true
        let base = i < 2 ? 0.065:(i == 3 || i == 6 ? 0.055:0.035)
        let skill = FieldRatings.curve(athletes?.ballSkill[i] ?? 5)
        if Double.random(in:0..<1) < base+0.006*skill { motion[i].jump = 23 }
    }

    // Four tackle/guard matchups leave the center available to pick
    // up an extra rusher. Identify a blitz by motion, never by selection.
    private(set) var centerMark: Int?
    private var centerWear = 0.0
    private var centerBeaten = false
    private mutating func protectInside() {
        guard !centerBeaten else { return }
        if let i = centerMark {
            let strength = Double(athletes?.tackle[i] ?? 5)
            centerWear += (0.7+strength*0.06)*(1+crowdStrength*0.15)
            if centerWear >= 54+Double(blockRating)*7 {
                hold[i] = 0; pickup[i] = -1; centerMark = nil; centerBeaten = true
                return
            }
            let drive = (qb.pos-centerBlock.pos).unit*0.17
            centerBlock.pos = centerBlock.pos+drive
            coverage[i].pos = coverage[i].pos+drive
            return
        }
        var candidate: Int?, best = 138.0
        for i in coverage.indices where motion[i].down == 0 && !blocked(i) {
            let r = coverage[i], gap = r.pos-centerBlock.pos
            guard gap.x >= -25 && gap.x <= 130 && abs(gap.y) <= 78 else { continue }
            let blitz = (scheme == 0 && i == 2) || r.velocity.x < -0.32 || motion[i].dive > 0
            guard blitz && (r.pos.x < scrimmage+35 || r.velocity.x < -0.6) else { continue }
            let cost = gap.length+abs(gap.y)*0.18
            if cost < best { best = cost; candidate = i }
        }
        guard let i = candidate else {
            centerBlock.chase(Point(scrimmage-26,takeoff.y),acceleration:0.06)
            return
        }
        let rush = coverage[i].pos
        centerBlock.chase(rush-Point(12,0),acceleration:0.09)
        guard (rush-centerBlock.pos).length < 18 else { return }
        centerMark = i; pickup[i] = 5; hold[i] = 1
        motion[i].dive = 0
        centerBlock.velocity = .zero; coverage[i].velocity = .zero
    }

    private mutating func moveUnits(air: Bool) {
        let remaining: Double
        if air, let f = flight { remaining = Double(max(0,bounceTick-f.tick)) }
        else { remaining = 0 }
        if contested {
            let holding = phase == .aiming && athletes != nil
            if holding { protectInside() }
            else if let i = centerMark {
                pickup[i] = -1; hold[i] = 0; centerMark = nil
            }
            for i in front.indices where wrap?.slot != i+7 {
                front[i].move(tick:ticks,line:scrimmage,center:takeoff.y,ball:ballSpot,
                              run:phase == .running || phase == .exchange,pass:air,rush:athletes?.rush[i] ?? 0.116,
                              protection:holding ? athletes?.protection[i]:nil,noise:crowdStrength,
                              lead:holding ? qb.velocity:.zero)
                if front[i].free && phase == .aiming && (front[i].rusher.pos-qb.pos).length < 5 {
                    tackler = i+7; end(.sack,at:qb.pos); return
                }
            }
        }
        let blocking = contested && (phase == .running || phase == .exchange)
        let pursuing = blocking ? runBlocks() : Set<Int>()
        for i in receivers.indices where carrier != i {
            if blocking && (pickup.contains(i) || pursuing.contains(i)) { continue }
            if phase == .exchange && i == 4 { continue }
            let mark = contested && i != 4 ? arrival:landing
            let d = (mark-receivers[i].pos).length
            let projected = receivers[i].pos+receivers[i].velocity*min(14,remaining)
            let nearPass = d < 220 && (mark.x >= Self.goal || (projected-mark).length < 135)
            if air && contested && i != 4 && nearPass {
                let effort = mark.x >= Self.goal ? min(0.96,d/24):0.96
                receivers[i].chase(mark,acceleration:routeAcceleration(i)*effort)
            } else if air && d < 100 && (i == 4 || !contested) {
                receivers[i].chase(landing, acceleration: routeAcceleration(i), adjustingToBall: true)
            } else if contested && i < 4 && phase == .aiming && defender == nil &&
                        passer == nil && athletes?.cpuCatching != true {
                // Human passing only. CPU progression reads predict the
                // original cuts and retain their own timing.
                let speed = routeAcceleration(i)
                extensions[i].steer(&receivers[i],route:routes[i],tick:ticks,slot:i,formation:formation,
                                    line:scrimmage,qb:qb.pos,defenders:coverage,acceleration:speed)
            } else if air && i < 4, let target = extensions[i].target {
                receivers[i].chase(target,acceleration:routeAcceleration(i)*0.85)
            } else {
                receivers[i].follow(routes[i], acceleration: routeAcceleration(i))
            }
        }
        let read = air && contested ? flight?.defensiveArrival:nil
        if contested && !blocking {
            if !air && assignments.needsRefresh(receivers) {
                let previous = assignments.primary
                assignments.install(receivers.map { $0.pos },middle:takeoff.y,scheme:scheme,concept:concept)
                for i in previous.indices where previous[i] != assignments.primary[i] {
                    motion[i].underneathAt = nil
                    motion[i].confirmed = false
                    assignments.trailing[i] = 0
                }
            }
            assignments.read(receivers,call:scheme,line:scrimmage)
        }
        for i in coverage.indices {
            let pos = coverage[i].pos
            var target: Point, effort = 1.0
            if blocked(i) || wrap?.slot == i { continue }
            if advanceMotion(i) {
                if phase == .aiming && motion[i].dive > 0 &&
                    ContactRating.diveHits(coverage[i],carrier:qb,pose:passerSet ? .aim : .walk) {
                    impact = DiveImpact(coverage[i],remaining:motion[i].dive)
                    tackler = i; end(.sack,at:qb.pos); return
                }
                continue
            }
            if let read, defender != i { tryJump(i,at:read.spot,remaining:Double(read.frames)) }
            if defender == i && manual.length > 0.01 {
                target = pos + defenderInput() * 70
            } else if phase == .running {
                let delta = ballSpot-pos
                let run = handoff || carrier == -1
                if contested && run && i != defender {
                    let rushing = scheme == 0 && i == 2
                    let lb = i == 2 || i == 4 || i == 5
                    let base = handoff ? (lb || rushing ? 14:22):(rushing ? 0:lb ? 22:32)
                    let slot = [7,8,5,11,6,10,9][i]
                    let factor = defender == nil && carrierRead == nil ? [0.10,0.15,0.75,1.0][level]:1
                    let delay = DefenderMotion.runDelay(base:base,stamina:athletes?.readStamina[i] ?? 5,
                        qb:!handoff,roll:SkillMove.roll(concept*10+formation,slot,1),scale:factor)
                    if delta.length > 15 && runAge < delay {
                        coverage[i].velocity = coverage[i].velocity*0.96
                        coverage[i].pos = pos+coverage[i].velocity
                        continue
                    }
                }
                let mix = run && defender == nil && carrierRead == nil ? [0.7,0.5,0.35,0][level]:0.5
                let speed = coverAcceleration(i)*0.94/0.06
                target = contested ? SkillMove.pursuit(from:pos,carrier:ballSpot,velocity:runnerMotion,
                                                       speed:speed,share:mix):ballSpot
                // A second-level defender must go around an occupied
                // gap. Reopen it when the guard loses his block.
                if handoff && !returning && i != defender && (i == 2 || i == 4 || i == 5) {
                    let dir = pos.y > takeoff.y ? 1.0 : -1.0
                    let guardIndex = dir > 0 ? 2 : 1
                    let pair = front[guardIndex]
                    let edge = pair.blocker.pos.x+24
                    let spacing = [52.0,43,27,18][level]
                    if !pair.free && ballSpot.x < edge && abs(pos.y-takeoff.y) < spacing &&
                        pos.x >= edge-[28.0,25,20,13][level] && pos.x < edge+[76.0,63,46,29][level] {
                        target = Point(edge+4,takeoff.y+dir*(spacing+10))
                    }
                }
                if contested && i != defender && wrap == nil {
                    // Close to the body the native AI maintains full force.
                    // A dive needs lateral alignment, not a periodic timer.
                    if delta.length <= 20 && delta.length > 0 { target = pos+delta.unit*20 }
                    let holder = carrier.flatMap { $0 >= 0 ? receivers[$0]:nil } ?? qb
                    if runAge > 7 && !diving && !motion[i].busy,
                       let launch = DiveImpact.rearLaunch(coverage[i],runner:holder) {
                        motion[i].dive = 23; diveLaunch = ticks
                        coverage[i].launchDive(launch)
                        continue
                    }
                    if delta.length < 20 && abs(delta.y) < 5 && abs(coverage[i].velocity.x) > 0.05 &&
                        (delta.x*holder.facing > 5 || carrier == -1 || scheme == 0 || scrimmage > 2100 || (!handoff && carrier == 4)),
                       let v = diveVector(i) {
                        motion[i].dive = 23; diveLaunch = ticks; coverage[i].launchDive(v)
                        continue
                    }
                    let relative = coverage[i].velocity.x-runnerMotion.x
                    if run && delta.length > 20 && delta.length <= 68 && delta.x < 0 && abs(delta.y) > 15 &&
                        coverage[i].velocity.x < -0.15 && relative < 0 && -delta.x+relative*6 < 6 {
                        let floor = min(0,runnerMotion.x-max(0,-delta.x-6)/6)
                        let v = coverage[i].velocity.x
                        if v < floor { coverage[i].velocity.x = max(v*0.65,floor) }
                    }
                    let seed = concept*10+formation
                    if motion[i].plant(&coverage[i],gap:delta,velocity:runnerMotion,run:run,
                                       roll:SkillMove.roll(seed,i,2),duration:SkillMove.roll(seed,i,3)) { continue }
                }
            }
            else if let read, defender != i && breakOnPass(i,at:read.spot,remaining:Double(read.frames)) {
                target = read.spot
            } else if air && !contested && (landing-pos).length < 148 { target = landing }
            else if contested && scheme == 0 && i == 2 {
                target = qb.pos
            } else if contested {
                let slot = assignments.primary[i]
                if i < 2 {
                    target = motion[i].leverage(receivers[slot],tick:ticks,goal:scrimmage >= 2000)
                    if shortYardage && receivers[slot].pos.x < scrimmage+62 {
                        let r = receivers[slot]
                        target.x = min(target.x,r.pos.x+18+max(0,r.velocity.x)*6)
                        target.y = r.pos.y+r.velocity.y*6
                    }
                    effort = shortYardage ? 0.96:0.82
                } else {
                    (target,effort) = assignments.target(i,call:scheme,line:scrimmage,pos:pos,players:receivers)
                }
                if slot >= 0 {
                    let r = receivers[slot], gap = (r.pos-pos).length
                    if r.pos.x > pos.x+25 && gap > 52 {
                        assignments.trailing[i] += 1
                        let stamina = max(1,min(10,athletes?.readStamina[i] ?? 5))
                        if assignments.trailing[i] >= Int((13-0.9*stamina).rounded()) {
                            let lead = max(3,min(i < 2 ? 8:12,gap/(i < 2 ? 34:24)))
                            target = r.pos+r.velocity*lead
                            effort = i < 2 ? 0.85:1.08
                        }
                    } else { assignments.trailing[i] = 0 }
                }
                target.x = min(2485,max(115,target.x))
                target.y = min(400,max(80,target.y))
                // Runner.chase already tapers inside 16. Pass a unit heading
                // so only the coverage curve reduces force near the target.
                let delta = target-pos
                effort = PassAssignments.force(delta.length,cap:effort)
                target = pos+delta.unit*24
            } else if i < 2 {
                let receiver = receivers[i == 0 ? 0 : 3].pos
                target = Point(max(scrimmage + 52, receiver.x + 25), receiver.y + (i == 0 ? -19 : 19))
            } else if i == 2 {
                target = Point(scrimmage + 130 + 20 * sin(Double(ticks) / 48), 240 + 45 * sin(Double(ticks) / 42))
            } else {
                target = Point(scrimmage + 310 + min(180, Double(ticks) * 0.65), 252 + 59 * cos(Double(ticks) / 60))
            }
            let base = coverAcceleration(i)
            let stick = manual.length > 0.01 ? manual.length : 1
            // The CPU multiplier is already included in rated acceleration.
            let cpuBoost = athletes == nil && contested ? min(1.2,0.80+60/Double(pressure)):1
            let boost = defender == i ? (1+0.3*assistance)*burst*stick : cpuBoost
            let scale = athletes == nil && handoff && defender == nil ? [0.75+0.25*min(1,Double(runAge)/60),1,1.25,1.28][level] : 1.0
            coverage[i].chase(target, acceleration: base*boost*scale*effort)
            if contested && phase == .running && i != defender && wrap == nil &&
                (handoff || carrier == -1 || ballSpot.x-scrimmage >= 160) {
                let extreme = defender == nil ? level == 3:level == 0
                motion[i].close(&coverage[i],from:pos,gap:ballSpot-pos,speed:runnerMotion.length,
                                rating:athletes?.speed[i] ?? 5,extreme:extreme,userTeam:defender != nil)
            }
            if defender == i && coverage[i].velocity.length > playerSpeedCap {
                let v = coverage[i].velocity.unit*playerSpeedCap
                coverage[i].velocity = v; coverage[i].pos = pos+v
            }
            coverage[i].pos.y = max(69,min(411,coverage[i].pos.y))
            if contested && phase == .aiming && (coverage[i].pos-qb.pos).length < 5 {
                tackler = i; end(.sack,at:qb.pos); return
            }
        }
    }

    // A loose ball remains live until a recovery or the sideline. Never
    // feed its bounce into the passing or interception paths.
    mutating func spillBall(sign: Double) {
        guard phase == .running && contested && !returning else { return }
        spillAt = ticks
        spill = Flight(ground:ballSpot,heading:Point(0.65,sign).unit,speed:2.6,vertical:0.95,height:9)
        phase = .loose
    }
    private mutating func chaseSpill() {
        guard var f = spill else { return }
        if f.height > 0 { f.step(); f.height = max(0,f.height); spill = f }
        let p = f.ground
        if abs(p.y-240) >= 168 || p.x >= Self.goal {
            outOfBounds = true
            end(.recovered,at:Point(min(Self.goal-20,p.x),p.y))
            return
        }
        var nearest = Double.infinity
        var lost = false
        for i in receivers.indices where i != carrier {
            receivers[i].chase(p,acceleration:0.14)
            nearest = min(nearest,(receivers[i].pos-p).length)
        }
        if carrier != -1 {
            qb.chase(p,acceleration:0.108)
            nearest = min(nearest,(qb.pos-p).length)
        }
        for i in coverage.indices where i != tackler {
            if advanceMotion(i) { continue }
            let aim = i == defender && manual.length > 0.01 ? coverage[i].pos+manual*60:p
            coverage[i].chase(aim,acceleration:0.13)
            let gap = (coverage[i].pos-p).length
            if gap < nearest { lost = true; nearest = gap }
        }
        if (ticks-spillAt >= 17 && f.height <= 12 && nearest < 17) || ticks-spillAt > 130 {
            end(lost ? .fumble:.recovered,at:p)
        }
    }

    // The ball-down event tests the holder and the unrounded spot even
    // after the QB has tucked the ball. Both drive directions use +x here.
    // Fumbles, touchdowns and interceptions resolve before this path.
    func stoppedRun(at x: Double, tackled: Bool) -> Outcome {
        if carrier == -1 && !handoff && !returning && tackled && !outOfBounds && x < scrimmage {
            return .sack
        }
        return handoff || carrier == -1 ? .keeper : .complete
    }

    private mutating func end(_ outcome: Outcome, at pos: Point? = nil) {
        wrap = nil
        phase = .dead
        if let k = kickoff, let p = pos, !k.leftEndZone && p.x <= 300 {
            result = .touchback
        } else { result = outcome }
        if let p = pos {
            exactGain = (min(Self.goal,p.x)-scrimmage)/20
            gained = Int(contested && exactGain > 0 && outcome != .touchdown ? exactGain : exactGain.rounded())
        }
        dots = []
    }
}

#if DEBUG
extension PassingDrill {
    static func scrambleSack() -> PassingDrill {
        var play = PassingDrill(live:true,yard:32,contest:true,formation:2)
        play.select(2)
        play.snapCPU(run:false)
        play.advance(0.8)
        play.tuck(Point(1,0))
        play.runAge = 18
        play.coverage[2] = Runner(play.qb.pos+Point(8,0),facing:-1)
        let spot = play.ballSpot
        let hit = play.contact(at:spot)
        precondition(hit && play.carrier == -1 && spot.x < play.scrimmage)
        play.end(play.stoppedRun(at:spot.x,tackled:hit),at:spot)
        return play
    }

    // Deterministic simulator fixture. Use the same bounds, impact, whistle
    // and replay data as a live play with a diving defender at the runner's heels.
    static func trailingHit() -> PassingDrill {
        var play = PassingDrill(live:true,yard:32,contest:true,formation:2)
        play.ticks = 100; play.runAge = 45; play.carrier = 4
        play.phase = .running
        let carrier = Point(play.scrimmage+190,240)
        play.receivers[4] = Runner(carrier)
        play.coverage[2] = Runner(carrier-Point(19,1))
        play.coverage[2].launchDive(Point(3.8,0.09))
        play.motion[2].dive = 16
        precondition(play.contact(at:carrier) && play.impact != nil)
        play.end(.complete,at:carrier)
        return play
    }
}
#endif
