import Foundation
import CoreGraphics
import CoreText
import ImageIO

@main
enum OfflineChecks {
    // The release-mode Swift runtime can terminate on a precondition without
    // printing a stack. Keep the failing fixture location in the Actions log.
    static func precondition(_ passed: Bool, _ message: String = "", line: Int = #line) {
        if !passed {
            let note = "Offline.swift:\(line) failed \(message)\n"
            FileHandle.standardError.write(Data(note.utf8))
            fatalError(note)
        }
    }

    static func checkBallSkills() {
        // Midpoint sampling covers the shipped tables without random failures.
        let expected = [
            [(2000,3600),(3500,2925),(6000,4000)],
            [(1500,3570),(3000,2940),(5400,4370)],
            [(1200,3520),(2500,3000),(4500,4675)],
            [(1000,3420),(2000,3040),(3600,4480)]
        ]
        for level in 0..<4 {
            let rules = BallSkills(level)
            let slack = [10.0,8,7,6][level]
            let extra = [6.0,6,5,5][level]
            for jump in [false,true] {
                let edge = 12 + slack + (jump ? extra:0)
                precondition(rules.closeEnough(mine:edge,theirs:12,jumping:jump))
                precondition(!rules.closeEnough(mine:edge+0.001,theirs:12,jumping:jump))
            }
            for kind in 0..<3 {
                var picks = 0, breakups = 0
                for i in 0..<10000 {
                    let result = rules.result(contested:kind != 2,jumping:kind == 1,roll:(Double(i)+0.5)/10000)
                    if result == .pick { picks += 1 }
                    if result == .breakup { breakups += 1 }
                }
                precondition(picks == expected[level][kind].0 && breakups == expected[level][kind].1)
            }
        }
        print("Checked 120000 defender outcomes and 16 contest boundaries")
    }
    static func specialTeams() {
        var choice = Match()
        choice.series(47); choice.quarter = 2; choice.clock = 1
        precondition(choice.kickChoice == nil)
        choice.downs = 4; precondition(choice.kickChoice == .punt)
        choice.series(48); choice.clock = 21; precondition(choice.kickChoice == nil)
        choice.clock = 20; precondition(choice.kickChoice == .goal)
        choice.quarter = 3; precondition(choice.kickChoice == nil)
        choice.quarter = 4; choice.downs = 2; precondition(choice.kickChoice == .goal)
        choice.quarter = 5; precondition(choice.kickChoice == nil)
        choice.otHalf = 1; precondition(choice.kickChoice == .goal)
        choice.score[1] = 4; precondition(choice.kickChoice == nil)
        choice.touchdown(); precondition(choice.kickChoice == .extraPoint)
        var snow = Wind.weather(2); snow.change(0); precondition(snow.speed == 0)
        var cross = Wind(speed:4,direction:2)
        cross.change(2); precondition(cross.direction == 3)
        cross.change(3); precondition(abs(cross.vector(left:true).y-1) < 0.001)
        var fg = SpecialTeams(punt:false,yard:75,skill:8,strength:9,difficulty:1)
        precondition(fg.phase == .power)
        for _ in 0..<35 { fg.tick() }
        precondition(fg.power >= 50)
        fg.tap(); precondition(fg.phase == .direction); fg.tap()
        var windy = fg
        windy.wind = cross
        for _ in 0..<300 { fg.tick(); windy.tick() }
        precondition(windy.windForce > 0.5 && windy.ball.y > fg.ball.y+20)
        precondition(windy.outcome != .good)
        precondition(fg.outcome == .good)
        precondition(SpecialTeams.atPosts(offset:0,height:59) == .low)
        precondition(SpecialTeams.atPosts(offset:0,height:60) == .good)
        precondition(SpecialTeams.atPosts(offset:34,height:108) == .post)
        precondition(SpecialTeams.atPosts(offset:37,height:160) == .wide)
        var match = Match()
        match.series(75); match.resolveKick(fg)
        precondition(match.side == 1 && match.stage == .receive && match.score == [3,0])
        var low = SpecialTeams(punt:false,yard:58,skill:8,strength:4,difficulty:1)
        for _ in 0..<46 { low.tick() }
        precondition(low.power == 0)
        low.tap(); precondition(low.phase == .snap)
        for _ in 0..<300 { low.tick() }
        precondition(low.outcome == .short)
        for strength in 1...10 {
            var p = SpecialTeams(punt:true,yard:20,skill:10,strength:strength,difficulty:1)
            precondition(p.phase == .power)
            for _ in 0..<39 { p.tick() }
            precondition(p.power == 55)
            p.tap(); precondition(p.phase == .direction)
            p.tap()
            for _ in 0..<39 { p.tick() }
            p.tap(p.coverage[strength%3])
            precondition(p.selected == strength%3)
            let expected = 35+Double(strength-1)*20/9
            precondition(abs((p.landing.x-p.line)/20-expected) < 0.01)
            var duration = 0
            while p.phase == .flight && duration < 300 { p.tick(); duration += 1 }
            precondition((219...221).contains(duration) && p.phase == .returning)
            for _ in 0..<750 { p.tick() }
            precondition(p.phase == .done)
        }
        var punt = SpecialTeams(punt:true,yard:53,skill:9,strength:10,difficulty:1,cpu:true)
        for _ in 0..<300 { punt.tick() }
        precondition(punt.outcome == .touchback)
        match.series(53); match.resolveKick(punt)
        precondition(match.side == 0 && match.ball == 20 && match.downs == 1)
        for kind in 0...2 {
            var slow = SpecialTeams(punt:kind == 2,yard:kind == 2 ? 35:83,skill:7,strength:7,difficulty:1,pat:kind == 1)
            slow.power = 53; slow.holdingPower = true; slow.tap()
            let before = slow.unit
            for _ in 0..<60 { slow.tick() }
            precondition(slow.liveTicks == 0 && slow.unit == before)
            slow.holdingPower = false
            for _ in 0..<16 { slow.tick() }
            precondition(slow.phase == .direction && slow.unit[11].x < before[11].x)
            var quick = slow
            quick.aim = 0; quick.tap()
            for _ in 0..<30 { quick.tick() }
            precondition(quick.phase == .flight)
            for _ in 0..<500 { slow.tick() }
            precondition(slow.outcome == .blocked,"No pressure on kick "+String(kind))
        }
        let visitors = DepthChart(Campus.roster(141)), home = DepthChart(Campus.roster(35))
        for unit in [home.puntUnit(receiving:false),visitors.puntUnit(receiving:true)] {
            let ids = unit.compactMap { $0?.id }
            precondition(unit.count == 11 && Set(ids).count == ids.count)
        }
        var returns = [Double]()
        for leg in 1...10 {
            var k = SpecialTeams(punt:true,yard:28,skill:8,strength:leg,difficulty:1,cpu:true)
            k.assignKickers(home,visitors)
            var engaged = false
            for _ in 0..<320 {
                let pr = k.returner
                k.tick()
                precondition((pr-k.returner).length < 3,"Punt returner jumped to the catch")
                if k.partner.contains(where:{ $0 >= 0 }) { engaged = true }
                if k.phase == .returning { break }
            }
            precondition(k.phase == .returning && engaged && k.returner == k.ball)
            let caught = k.returner.x
            for _ in 0..<730 where k.phase == .returning { k.tick() }
            precondition(k.phase == .done && k.returner.x < caught)
            returns.append((caught-k.returner.x)/20)
        }
        print("Straight punt return yards for ten leg ratings",returns.map { Int($0.rounded()) })
        print("Special teams timing, aim, flight, coverage, returns and scoring passed")
    }
    static func kickoffChecks() throws {
        let legacy = try JSONEncoder().encode(Match())
        var m = try JSONDecoder().decode(Match.self,from:legacy)
        precondition(m.firstLeft == nil && m.attacksLeft)
        m.firstLeft = false
        let encoded = try JSONEncoder().encode(m)
        m = try JSONDecoder().decode(Match.self,from:encoded)
        precondition(!m.attacksLeft)
        m.simulateKickoff(kicker:[8,9,3,5],seconds:3)
        precondition(m.side == 0 && m.clock == 117 && m.ball == 8 && m.downs == 1)
        m.clock = 0; m.finishClock()
        precondition(m.quarter == 2 && m.attacksLeft)
        m.clock = 0; m.finishClock()
        precondition(m.quarter == 3 && m.stage == .receive && m.side == 1)
        m.simulateKickoff(distance:69,seconds:5)
        precondition(m.ball == 25 && m.clock == 115 && m.side == 1)

        func receive(_ power: Int, _ strength: Int, _ aim: Int) -> PassingDrill {
            var p = PassingDrill(live:true,yard:25,contest:true)
            p.receiveKick(strength:strength,skill:7,power:power,aim:aim)
            return p
        }
        var play = receive(39,1,25)
        precondition(play.coverage.count == 11 && play.kickoff!.blockers.count == 10)
        let contact = play.kickoff!.contact
        play.advance(Double(contact)/60)
        precondition(play.ballSpot == Kickoff.tee && play.liveTicks == 0)
        let lanes = play.coverage.prefix(10).map { $0.pos }
        play.advance(0.5)
        for i in lanes.indices {
            precondition(play.coverage[i].pos.x < lanes[i].x && play.coverage[i].pos.y == lanes[i].y)
        }
        precondition(play.kickoff!.height > 90 && play.carrier == nil)
        while play.phase == .inFlight && play.ticks < 500 { play.advance(1.0/60) }
        precondition(play.phase == .running && !play.canKneel && play.carrier == 4)
        play.steer(Point(0,30)); play.advance(10)
        precondition(play.outOfBounds && play.result == .keeper)
        var returned = Match()
        returned.resolve(play)
        precondition(returned.stage == .scrimmage && returned.side == 0 && returned.ball > 1)
        precondition(returned.stats[0].attempts == 0 && returned.stats[0].carries == 0)
        let clock = returned.clock
        returned.resolve(play)
        precondition(returned.clock == clock)

        var kneel = receive(39,7,0)
        while kneel.phase == .inFlight && kneel.ticks < 500 { kneel.advance(1.0/60) }
        precondition(kneel.canKneel)
        kneel.kneel()
        precondition(kneel.result == .touchback)
        var tb = Match(receive:1)
        tb.resolve(kneel)
        precondition(tb.ball == 25 && tb.side == 1 && tb.line == 35 && tb.score == [0,0])
        var wide = receive(39,1,300)
        wide.advance(10)
        precondition(wide.result == .kickOut)
        var penalty = Match()
        penalty.resolve(wide)
        precondition(penalty.ball == 35 && penalty.side == 0 && penalty.line == 45)

        var cases = 0
        for strength in 1...10 {
            for power in stride(from:39,through:55,by:4) {
                for aim in [-100,0,100] {
                    var expected: PassingDrill?
                    for hz in [30,60,120] {
                        var p = receive(power,strength,aim)
                        for _ in 0..<(hz*32) {
                            if p.result != nil { break }
                            p.advance(1/Double(hz))
                        }
                        precondition(p.result != nil)
                        if let first = expected {
                            precondition(p.ticks == first.ticks && p.result == first.result && p.ballSpot == first.ballSpot)
                        } else { expected = p }
                        var game = Match()
                        game.resolve(p)
                        precondition(game.side == 0 && game.stage != .receive && game.clock < 120)
                        cases += 1
                    }
                }
            }
        }
        precondition(cases == 450)
        // Waiting in the selection UI must never run down the play clock.
        var punt = SpecialTeams(punt:true,yard:33,skill:10,strength:6,difficulty:1)
        for _ in 0..<3600 { punt.tick() }
        precondition(punt.liveTicks == 0)
        punt.tap(); punt.tap()
        for _ in 0..<1200 { punt.tick() }
        var puntMatch = Match()
        puntMatch.series(33); puntMatch.resolveKick(punt)
        precondition(punt.phase == .done && puntMatch.clock == 120-max(4,punt.liveTicks/60))
        print("450 kickoff runs at 30/60/120 Hz, halftime, save direction, return, touchback, penalty and punt clock passed")
    }

    static func gestureChecks() {
        precondition(!SkillMove.flick(20,0.12,steering:false))
        precondition(SkillMove.flick(21,0.6,steering:false))
        precondition(SkillMove.flick(21,0.159,steering:true))
        precondition(!SkillMove.flick(45,0.160,steering:true))
        precondition(SkillMove.stickForce(Point(5,0),floated:false) == .zero)
        precondition(abs(SkillMove.stickForce(Point(0,40),floated:true).y-1.344) < 1e-9)
        func distance(_ initial: Double, _ ticks: Int) -> Double {
            initial*0.94*(1-pow(0.94,Double(ticks)))/0.06
        }
        precondition(SkillMove.stickForce(Point(-1,0),floated:true) == Point(-1.12,0))
        precondition(!SkillMove.pursues(Point(24,0),gap:Point(185,0)))
        precondition(!SkillMove.pursues(Point(24,0),gap:Point(0,0)))
        precondition(!SkillMove.pursues(Point(24,0),gap:Point(62,78)))
        precondition(SkillMove.pursues(Point(24,0),gap:Point(64,76)))
        for hz in [30,60,120] {
            let frame = 1.0/Double(hz)
            var held = PassingDrill(live:true,yard:32,contest:true,difficulty:3,scheme:4)
            held.select(3); held.snapCPU(run:false,release:160)
            held.control(Point(80,0),floated:true)
            for _ in 0..<hz/5 { held.advance(frame) } // over 180 ms
            held.releaseControl(Point(36,0),floated:true)
            precondition(held.coast == 38)
            held.releaseControl(.zero)
            precondition(held.coast == 38)
            for _ in 0..<(hz*38/60) { held.advance(frame) }
            precondition(held.coast == 0)
            var close = PassingDrill(live:true,yard:40,contest:true,difficulty:2,scheme:4)
            close.select(2); close.snapCPU(run:false,release:160)
            let gap = close.ballSpot-close.coverage[2].pos
            close.releaseControl(gap.unit * -24)
            precondition(close.coast == 38)
            close.releaseControl(gap.unit * 24)
            precondition(close.coast == 47)
            var switched = close
            switched.switchPlayer()
            precondition(switched.defender != 2 && switched.coast == 0)
            var pass = close
            pass.throwCPU(errorOverride:0)
            precondition(pass.phase == .inFlight)
            precondition(pass.coast == 47)
            pass.releaseControl(gap.unit * 24)
            precondition(pass.coast == 38)
            for _ in 0..<(hz*46/60) { close.advance(frame) }
            precondition(close.coast == 1)
            close.advance(1.0/60)
            precondition(close.coast == 0)
            var zoom = 1.0
            for _ in 0..<hz {
                zoom = FieldCamera.zoom(zoom,enabled:true,aiming:false,furthest:0,seconds:frame,reset:false)
            }
            precondition(abs(zoom-(0.6+0.4*pow(0.975,60.0))) < 1e-9)
            precondition(FieldCamera.zoom(zoom,enabled:false,aiming:true,furthest:300,seconds:frame,reset:false) == 1)
            var run = PassingDrill()
            run.touchDown(.zero); run.drag(Point(-55,0)); run.drag(.zero); run.lift(.zero)
            for _ in 0..<hz/3 { run.advance(frame) }
            let start = run.ballSpot, velocity = run.runnerMotion
            precondition(run.phase == .running && velocity.x > 0)
            for sign in [-1.0,1.0] {
                let horizontal = Point(sign*60,0)
                var dive = run, stop = run, cut = run
                dive.moveRunner(SkillMove.fieldInput(horizontal,leftward:sign < 0))
                stop.moveRunner(SkillMove.fieldInput(horizontal,leftward:sign > 0))
                cut.moveRunner(Point(40,sign*35))
                precondition(dive.diving && stop.stutter == 30 && !cut.diving)
                for _ in 0..<hz/2 {
                    dive.advance(frame); stop.advance(frame); cut.advance(frame)
                }
                precondition(dive.phase == .dead && dive.ticks-run.ticks == 23)
                precondition(abs(dive.ballSpot.x-start.x-distance(velocity.x*1.9,23)) < 1e-7)
                precondition(stop.stutter == 0 && abs(stop.ballSpot.x-start.x-distance(velocity.x*0.1,30)) < 1e-7)
                precondition(abs(cut.ballSpot.y-start.y-sign*distance(2.1,30)) < 1e-7)

                var db = PassingDrill(live:true,yard:32,contest:true,difficulty:3,scheme:4)
                db.select(3); db.snapCPU(run:false,release:130)
                let before = db.coverage[3].pos.x
                db.control(Point(sign*24,0)); db.releaseControl(Point(sign*24,0))
                for _ in 0..<(hz*38/60) { db.advance(frame) }
                let speed = 0.127*(0.85+24.0/520)*0.94/0.06
                let expected = speed*(38-distance(1,38))
                precondition(abs(db.coverage[3].pos.x-before-sign*expected) < 1e-6)
            }
        }
        print("Defensive drag release, 38/47 ticks, pursuit cone, pass and switch checks passed")
        var back = PassingDrill(live:true,yard:32,contest:true,formation:2)
        back.giveBall(); back.advance(0.64)
        back.moveRunner(Point(0,50)); back.advance(0.1)
        back.moveRunner(Point(0,-50))
        precondition(abs(back.runnerMotion.y+2.1*0.925+6*0.003) < 1e-9)
        print("Mirrored dives, stutters, cuts, recovery, defensive swipes and zoom passed at 30/60/120 Hz")
    }

    static func liveChecks() {
        gestureChecks()
        precondition(SkillMove.passChance(1,10) == 0.78 && SkillMove.passChance(4,2) == 0.23)
        precondition(SkillMove.passChance(2,5) == 0.80 && SkillMove.passChance(3,9) == 0.94)
        precondition(SkillMove.truckChance(0,10,1) == 0.85 && SkillMove.truckChance(3,1,10) == 0.10)
        precondition(SkillMove.headOn(Point(30,-14)) && !SkillMove.headOn(Point(31,0)))
        precondition(!SkillMove.headOn(Point(-4,0)) && !SkillMove.headOn(Point(0,15)))
        let meet = SkillMove.pursuit(from:Point(100,240),carrier:Point(0,240),velocity:Point(1,0),speed:1,share:1)
        precondition(meet == Point(50,240))
        let trail = SkillMove.pursuit(from:Point(0,240),carrier:Point(150,240),velocity:Point(2,0),speed:1,share:1)
        precondition(trail == Point(170,240))
        let cut = SkillMove.pursuit(from:Point(75,240),carrier:Point(0,240),velocity:Point(-1,0),speed:1,share:1)
        precondition(cut == Point(65,240))
        precondition(SkillMove.lunge(.zero,toward:Point(46,0),cap:2) == nil)
        precondition(SkillMove.lunge(Point(1,0),toward:Point(-20,0),cap:2) == Point(1.9,0))
        for shape in 0..<10 {
            for mirror in [false,true] {
                for hash in [-60.0,0,60] {
                    for scheme in 0...4 {
                        for yard in [1,40,99] {
                            let p = PassingDrill(live:true,yard:yard,contest:true,scheme:scheme,
                                                 formation:shape,flipped:mirror,hash:hash)
                            for i in p.coverage.indices {
                                let d = p.coverage[i].pos
                                precondition((76...404).contains(d.y) && d.x <= 2320)
                                precondition(p.coverage[..<i].allSatisfy { ($0.pos-d).length >= 35.999 })
                            }
                            precondition(p.front.count == 4 && p.receivers.count == 5)
                        }
                    }
                }
                var exchange = [Int]()
                for hz in [30,60,120] {
                    var r = PassingDrill(live:true,yard:32,contest:true,formation:shape,flipped:mirror)
                    r.giveBall()
                    precondition(r.phase == .exchange && r.carrier == nil)
                    while r.phase == .exchange && r.ticks < 90 { r.advance(1/Double(hz)) }
                    precondition(r.phase == .running && r.carrier == 4 && r.exchangeAt <= 78)
                    exchange.append(r.exchangeAt)
                    r.moveRunner(Point(-20,0))
                    precondition(r.stutter > 0 && abs(r.runnerMotion.x)<0.5)
                    r.spillBall(sign:mirror ? 1:-1)
                    precondition(r.phase == .loose && r.spill != nil)
                    r.advance(4)
                    precondition(r.result == .fumble || r.result == .recovered)
                    var game = Match(); game.series(32)
                    game.resolve(r)
                    precondition(game.side == (r.result == .fumble ? 1:0))
                    precondition(game.stats[0].carries == 1 && game.clock < 120)
                }
                precondition(Set(exchange).count == 1)
            }
        }
        var d = PassingDrill(live:true,contest:true,scheme:4)
        d.select(3); d.snapCPU(run:false); d.advance(0.5)
        d.throwCPU()
        let p = d.landing
        let nearest = d.coverage.indices.filter { $0 != 3 }.min {
            (d.coverage[$0].pos-p).length < (d.coverage[$1].pos-p).length
        }!
        d.control(Point(0,30))
        var order = [Int]()
        for i in 0..<7 {
            d.switchPlayer(now:0.12*Double(i))
            order.append(d.defender!)
        }
        precondition(order.first == nearest && Set(order).count == 7 && order.last == 3)
        d.tackle()
        precondition(d.jumping && !d.tackling)
        d.switchPlayer(now:0.88)
        precondition(!d.jumping && d.motion[3].jump > 0)
        let pos = d.coverage[nearest].pos
        d.advance(0.15)
        precondition(d.coverage[nearest].pos.y > pos.y || d.coverage[nearest].pos.y >= 405)
        var miss = PassingDrill(live:true,yard:30,contest:true,scheme:4)
        miss.select(3); miss.snapCPU(run:false)
        miss.control(Point(60,0)); miss.advance(0.25); miss.tackle()
        precondition(miss.tackling && !miss.jumping)
        miss.switchPlayer(); miss.advance(0.40)
        precondition(miss.motion[3].down > 0 && !miss.tackling)
        miss.advance(0.70)
        precondition(!miss.motion[3].busy)
        print("900 defensive alignments, 60 handoffs and recoveries, switch order, jump and dive checks passed")
    }

    static func gameplayChecks() throws {
        let texas = Campus.team(64), fsu = Campus.team(35)
        let draws = (0..<100).flatMap { n in
            [true,false].map { Broadcast.choose(texas,fsu,awayRoll:n,homeRoll:n,useHome:$0) }
        }
        precondition(draws.filter { $0 == .abc }.count == 100)
        precondition(draws.filter { $0 == .espn }.count == 90)
        precondition(draws.filter { $0 == .cw }.count == 10)
        precondition(Broadcast.choose(texas,Campus.team(99)) == .nbc)
        precondition(Broadcast.choose(fsu,fsu,awayRoll:0,homeRoll:90,useHome:false) == .cw)
        // A pass clears a distant rusher at its crossing height. A defender
        // close to the quarterback still obstructs the same throw.
        for distance in [120.0,220,400,600] {
            let launch = PassingDrill.cpuFlight(from:.zero,to:Point(distance,0),arc:0.43)
            var ball = launch.ball
            for _ in 0..<launch.ticks { ball.step() }
            precondition(ball.vertical < 0 && ball.height <= 18 && abs(ball.ground.x-distance) < 9)
            precondition(!PassingDrill.clears(launch.ball,distance:distance,defender:Point(16,2)))
            precondition(PassingDrill.clears(launch.ball,distance:distance,defender:Point(16,28)))
            if distance > 300 {
                precondition(PassingDrill.clears(launch.ball,distance:distance,defender:Point(145,1)))
            }
        }
        var taps = TouchSequence()
        precondition(!taps.paired(0) && taps.paired(0.319,at:Point(59,0)))
        precondition(!taps.paired(1) && !taps.paired(1.1,at:Point(60,0)))
        precondition(!taps.paired(1.43,at:Point(60,0)))
        var runner = Runner(.zero)
        runner.velocity = Point(0.5,0)
        for _ in 0..<15 { runner.updateStride() }
        precondition(runner.runFrame == 1)
        runner.velocity = .zero; runner.updateStride()
        precondition(runner.runFrame == 0)
        var pair = LineBattle(1,800,240,290,2)
        for tick in 1...200 {
            let old = pair.blocker.pos, rush = pair.rusher.pos
            pair.move(tick:tick,line:800,center:240,ball:Point(900,240),run:tick >= 120,pass:tick < 120)
            precondition((pair.blocker.pos-old).length < 2 && (pair.rusher.pos-rush).length < 3)
        }
        precondition(!pair.free && pair.blocker.pos.x > 790)
        for hz in [30,60,120] {
            var x = FieldCamera.origin(0,focus:800,span:960,seconds:0,reset:true)
            precondition(x == 464)
            var play = PassingDrill(live:true,yard:25,contest:true,scheme:4)
            play.snapCPU(run:false,release:87,need:6)
            for _ in 0..<hz {
                x = FieldCamera.origin(x,focus:900,span:960,seconds:1/Double(hz),reset:false)
                play.advance(1/Double(hz))
            }
            precondition(abs(x-(564-100*pow(0.95,60))) < 1e-7)
            precondition(play.phase == .aiming && play.clockSeconds == 1)
            for _ in 0..<(hz*3/5) { play.advance(1/Double(hz)) }
            precondition(play.releasedAt == 87)
        }
        precondition(FieldCamera.origin(10,focus:50,span:960,seconds:0,reset:true) == 0)
        precondition(FieldCamera.origin(10,focus:2400,span:960,seconds:0,reset:true) == 1640)
        var d = Match(); d.series(25)
        precondition(d.broadcast == nil)
        d.broadcast = .espn
        d.spotBall(34.8)
        precondition(d.down == "2nd & Inches" && d.exactLine == 35 && d.stats[0].firstDowns == 0)
        let next = try JSONDecoder().decode(Match.self,from:JSONEncoder().encode(d))
        precondition(next.broadcast == .espn && next.defenderStats(2,team:0).tackles == 0)
        let snap = PassingDrill(yard:next.ball,contest:true,fraction:next.spotFraction ?? 0)
        precondition(abs(snap.scrimmage-996) < 1e-8)
        d.spotBall(35.1); d.spotBall(45.0)
        precondition(d.downs == 2 && d.stats[0].firstDowns == 1 && abs(d.exactLine-45.1)<1e-8)
        d.series(91); d.spotBall(99.96)
        precondition(d.exactBall == 99 && d.score == [0,0] && d.down == "2nd & Goal")
        d.series(10); d.spotBall(0.2)
        precondition(abs(d.exactBall-0.2)<1e-8 && d.score == [0,0])
        d.downs = 4; d.spotBall(8.25)
        precondition(d.side == 1 && d.exactBall == 91.75)
        d.touchdown(); precondition(d.exactBall == 97 && d.exactLine == 100)
        var keeper = PassingDrill(yard:25)
        keeper.touchDown(.zero); keeper.drag(Point(-50,0)); keeper.drag(.zero); keeper.lift(.zero); keeper.advance(2)
        var saved = Match(minutes:3); saved.series(25)
        precondition(saved.canStopClock(after:keeper))
        var immediate = saved
        immediate.quarter = 2; immediate.clock = 35
        precondition(immediate.wantsTimeout(after:keeper))
        precondition(immediate.callTimeout(1) && immediate.timeouts == [3,2])
        immediate.resolve(keeper,cpuOffense:true,runoffSeconds:4,timeoutCalled:true)
        precondition(immediate.timeouts == [3,2] && immediate.clock == 35-keeper.clockSeconds)
        precondition(immediate.log.filter { $0.contains("TIMEOUT") }.count == 1)
        var exhausted = saved
        exhausted.timeouts[0] = 1
        precondition(exhausted.callTimeout(0) && !exhausted.callTimeout(0) && !exhausted.callTimeout(-1))
        exhausted.clock = 0
        precondition(!exhausted.callTimeout(1))
        var fourth = saved
        fourth.downs = 4
        precondition(!fourth.canStopClock(after:keeper))
        fourth.line = Int(fourth.exactBall+keeper.exactGain)
        precondition(fourth.canStopClock(after:keeper))
        fourth.touchdown()
        precondition(!fourth.callTimeout(0) && fourth.kickChoice == .extraPoint)
        fourth.stage = .two
        precondition(!fourth.callTimeout(1))
        fourth.resolve(keeper)
        precondition(fourth.stage == .receive && fourth.side == 1 && fourth.score == [6,0])
        precondition(!fourth.callTimeout(1))
        var skipped = saved, lateStop = saved
        skipped.resolve(keeper,runoffSeconds:2)
        lateStop.resolve(keeper,stopClock:1,runoffSeconds:2)
        precondition(lateStop.clock == skipped.clock+2 && lateStop.timeouts == [3,2])
        var running = saved
        running.resolve(keeper); saved.resolve(keeper,stopClock:1)
        precondition(saved.clock == running.clock+5 && saved.timeouts == [3,2])
        precondition(saved.exactBall == running.exactBall)
        var late = Match(minutes:3); late.series(25); late.quarter = 4
        late.clock = 120+keeper.clockSeconds
        precondition(late.wantsTimeout(after:keeper))
        late.clock += 1
        precondition(!late.wantsTimeout(after:keeper))
        late.clock = 15; late.score = [0,9]
        precondition(!late.wantsTimeout(after:keeper))
        late.score = [0,8]
        var human = late
        late.resolve(keeper,cpuOffense:true)
        human.resolve(keeper,stopClock:0)
        precondition(late.timeouts == [2,3] && late.clock == 15-keeper.clockSeconds)
        precondition(human.timeouts == late.timeouts && human.clock == late.clock)
        var half = Match(); half.quarter = 2; half.clock = 45; half.series(20)
        precondition(!half.wantsTimeout(after:keeper))
        half.series(21); precondition(half.wantsTimeout(after:keeper))
        half.timeouts[0] = 0
        precondition(!half.wantsTimeout(after:keeper))
        print("Camera, taps, run cycle, blocking continuity, release timing and fractional spots passed")
    }

    // Full-length model exercise. Check invariants, never a random final score.
    static func rotationChecks() throws {
        let florida = Campus.roster(141)
        let old = try JSONEncoder().encode(florida)
        precondition(!String(decoding:old,as:UTF8.self).contains("benched"))
        var pool = try JSONDecoder().decode([Athlete].self,from:old)
        precondition(pool[0].benched == nil && pool[0].upgrades == nil)
        let chart = DepthChart(pool)
        precondition(chart.cards.prefix(4).map { pool[$0].position } == ["QB","RB","TE","WR"])
        precondition(chart.cards.suffix(4).map { pool[$0].position } == ["S","S","K","P"])
        precondition(chart.starters.map(\.position) == Campus.positions)
        precondition(chart.coverage.map(\.position) == ["DB","DB","MLB","S","OLB","OLB","S"])
        precondition(chart.receivers.map(\.position) == ["WR","WR","TE","WR","RB"])
        precondition(pool[0].surname == "Philo" && pool[0].rating == 6 && pool[0].potential == 9)
        precondition(pool.contains { $0.name.hasSuffix("Jr.") && $0.surname == "Shanahan" })
        var backup = pool[2]
        backup.id = UUID(); backup.name = "Test Reserve"; backup.upgrades = 2
        pool.append(backup)
        pool[2].benched = true; pool[3].injury = 1; pool[18].gpa = 18
        let updated = try JSONEncoder().encode(pool)
        let decoded = try JSONDecoder().decode([Athlete].self,from:updated)
        let changed = DepthChart(decoded)
        precondition(decoded[2].benched == true && decoded[24].upgrades == 2)
        precondition(changed.receivers[0].id == pool[4].id && changed.receivers[1].id == backup.id)
        precondition(changed.receivers[3].name == "Backup WR")
        precondition(changed.coverage[0].id == pool[19].id && changed.coverage[1].name == "Backup DB")
        let active = changed.starterIndices.compactMap { $0 }
        precondition(active.count == Set(active).count && !active.contains(18))
        var season = Program(school:141,name:"Test")
        for _ in 0..<10 where season.next == nil { season.finish(nil) }
        precondition(season.next != nil)
        season.roster = decoded
        var played = Match()
        played.stats[0].receiving[1] = 50; played.stats[0].scores[1] = 1; played.stats[0].catches[1] = 3
        played.stats[0].yards = 50; played.stats[0].touchdowns = 1
        let before = season.roster.map { $0.xp }
        precondition(season.earnedXP(3,played) == 15 && season.earnedXP(6,played) == 8)
        precondition(season.earnedXP(0,played) == 9)
        season.finish(played)
        precondition(season.roster[2].xp == before[2] && season.roster[24].xp == before[24]+15)
        season.roster.swapAt(2,24)
        let restored = try JSONDecoder().decode(Program.self,from:JSONEncoder().encode(season))
        precondition(restored.roster[2].id == backup.id && restored.roster[2].seasonReceiving?.yards == 50)
        precondition(restored.roster[24].seasonReceiving == nil && restored.totals.catches[1] == 3)
        var develop = pool[0]
        develop.xp = 25; develop.spendXP(0); develop.spendXP(0)
        precondition(develop.xp == 0 && develop.traits[0] == 6 && develop.upgrades == 1)
        develop.traits[0] = develop.ceiling[0]; develop.xp = 25; develop.spendXP(0)
        precondition(develop.xp == 25 && develop.upgrades == 1)
        precondition(Set(florida.map { $0.mood }).count > 2 && florida.allSatisfy { (27...40).contains($0.gpa) })
        print("Individual receiving totals, game XP, swap and upgrade limits passed")
        for (mood,value) in [(0,0),(15,0),(16,1),(30,1),(31,2),(90,5),(91,6),(100,6)] {
            var sample = pool[0]; sample.morale = mood; precondition(sample.mood == value)
        }
        precondition(FieldRatings.curve(6) == 6 && abs(FieldRatings.curve(10)-8.0833333) < 0.00001)
        precondition(FieldRatings.band("WR",9) > FieldRatings.band("TE",9))
        precondition(abs(FieldRatings.cpuFactor(2,secondary:true)-1.15) < 0.00001)
        // The straight-line coast measurement needs the MLB and QB on
        // the same hash. Spread Gun now follows the offset RB before the snap.
        var field = PassingDrill(live:true,yard:40,contest:true,difficulty:2,scheme:4,formation:3)
        precondition(field.coverage[2].pos.y == field.qb.pos.y)
        var angled = PassingDrill(live:true,yard:40,contest:true,difficulty:2,scheme:4)
        let gap = abs(angled.coverage[2].pos.y-angled.qb.pos.y)
        precondition(gap == 58)
        angled.select(2); angled.snapCPU(run:false,release:180)
        angled.releaseControl(Point(-24,0)); angled.advance(47.0/60)
        precondition(angled.coast == 0 && abs(angled.coverage[2].pos.y-angled.qb.pos.y) < gap)
        field.dress(offense:chart,defense:changed,cpuOffense:true,cpuDefense:false,difficulty:1)
        precondition(field.athletes != nil)
        let wr = chart.receivers[0]
        precondition(abs(field.routeAcceleration(0)-0.90*FieldRatings.band("WR",wr.traits[2])) < 0.000001)
        let rb = chart.receivers[4]
        precondition(abs(field.routeAcceleration(4)-FieldRatings.band("RB",rb.traits[2])) < 0.000001)
        precondition(field.coverAcceleration(1) == FieldRatings.band("DB",4))
        field.select(2)
        let first = field.playerSpeedCap
        field.select(1); precondition(field.playerSpeedCap != first)
        field.select(2); precondition(field.playerSpeedCap == first)
        for dir in [-1.0,1.0] {
            var trajectories = [Double]()
            for hz in [30,60,120] {
                var swipe = field
                swipe.snapCPU(run:false,release:180)
                let origin = swipe.coverage[2].pos.x
                swipe.releaseControl(Point(dir*24,0))
                let duration = dir < 0 ? 47 : 38
                precondition(swipe.coast == duration)
                // Stop on the exact final tick even on a two-tick frame.
                let frames = duration*hz/60
                for _ in 0..<frames { swipe.advance(1/Double(hz)) }
                swipe.advance(Double(duration)/60-Double(frames)/Double(hz))
                let travel = (swipe.coverage[2].pos.x-origin)*dir/20
                precondition(swipe.coast == 0)
                if swipe.centerMark == 2 {
                    precondition(dir < 0 && travel > 0 && travel < 3.015386 && swipe.blocked(2))
                } else {
                    precondition(abs(travel - (dir < 0 ? 3.015385214 : 2.231962648)) < 1e-6)
                }
                var run = field
                let start = run.coverage[2].pos
                run.snapCPU(run:false,release:180); run.control(Point(160*dir,0),floated:true)
                for _ in 0..<hz { run.advance(1/Double(hz)) }
                trajectories.append((run.coverage[2].pos.x-start.x)*dir/20)
            }
            precondition(trajectories[0] > (dir < 0 ? 0:2) && trajectories[0] < 7 && Set(trajectories).count == 1)
            print("Rated MLB 1s, 30/60/120 Hz, direction",dir,trajectories)
        }
        print("Role depth, old JSON, new save round trip, eligibility, reserve XP and individual snap ratings passed")
    }
    static func coverageUnitChecks() {
        for hash in [-60.0,0,60] {
            var kick = SpecialTeams(punt:true,yard:28,skill:9,strength:9,difficulty:1,hash:hash,fraction:0.25)
            kick.assignKickers(DepthChart(Campus.roster(141)),DepthChart(Campus.roster(35)))
            precondition(kick.center == 240+hash && kick.line == 865 && kick.ball.y == kick.center)
            precondition(kick.rushers.count == 6 && kick.safeties.count == 2 && kick.jammers.count == 2)
            precondition(kick.protection.count == 7 && kick.pursuit.count+kick.coverage.count == 11)
            let start = kick
            kick.power = 40; kick.tap(); kick.tap()
            for _ in 0..<18 { kick.tick() }
            precondition(kick.coverage[0].x > start.coverage[0].x && kick.rushers[5].x < start.rushers[5].x)
            for _ in 0..<100 { kick.tick() }
            precondition(kick.phase == .flight && kick.flightAge == 79)
            precondition(kick.pursuit[0].x > kick.kicker.x && kick.returner.y == kick.center)
            precondition(kick.safeties[0].x > start.safeties[0].x)
            // A jammer can still be wrestling a gunner or be on the turf.
            precondition(kick.jammers[0] != start.jammers[0])
            for i in kick.partner.indices where kick.partner[i] >= 0 {
                precondition(kick.partner[kick.partner[i]] == i && kick.down[i] == 0)
            }
            for _ in 0..<1000 { kick.tick() }
            precondition(kick.outcome != nil && kick.flightAge > 200)
            var fg = SpecialTeams(punt:false,yard:87,skill:3,strength:9,difficulty:1,cpu:true,hash:hash)
            var miss = fg
            for _ in 0..<260 { fg.tick(); miss.tick(scatter:1) }
            precondition(fg.outcome == .good && miss.outcome == .wide)
        }
        print("22 punt roles, mirrored hash coverage, fractional line, CPU kick accuracy and flight age passed")
    }

    static func exhibition(_ ids: [Int] = [64,35]) {
        let teams = ids.map(Campus.team)
        let charts = teams.map { DepthChart(Campus.roster($0.id)) }
        if teams[0].nfl { precondition(teams.map { $0.name } == ["Denver","Pittsburgh"]) }
        else { precondition(teams.map { $0.name } == ["Texas","Florida State"]) }
        var game = Match(minutes:1,receive:1)
        var snaps = [0,0], periods = Set<Int>()
        for turn in 0..<300 {
            if game.stage == .final { break }
            periods.insert(game.quarter)
            if game.stage == .receive { game.simulateKickoff(distance:60,seconds:4); continue }
            if game.stage == .conversion { game.kick(good:true); continue }
            // Exercise both halves of overtime if regulation ended level.
            if game.ot { game.kick(good:game.otHalf == 0); continue }
            if game.downs == 4 {
                if game.ball >= 65 { game.kick(good:true) } else { game.punt(39) }
                continue
            }
            let side = game.side, a = teams[side].offense, d = teams[1-side].defense
            snaps[side] += 1
            var p = PassingDrill(concept:turn%PassingDrill.playNames.count,strength:a,live:true,
                                 yard:game.ball,contest:true,scheme:turn%5,speed:a,edge:a-d,
                                 formation:turn%10,flipped:turn%2==1,hash:game.hashOffset ?? 0,
                                 fraction:game.spotFraction ?? 0)
            p.dress(offense:charts[side],defense:charts[1-side],cpuOffense:side == 1,cpuDefense:side == 0,difficulty:1)
            if side == 1 {
                p.select(turn%7); p.startCPU(run:snaps[side]%4==0,context:game.playContext)
                p.control(Point(-32,6)); p.advance(0.65); p.tackle()
                p.switchPlayer(now:Double(turn)); p.releaseControl(Point(-32,6))
            } else if snaps[side]%4 == 2 {
                p.giveBall(); p.advance(1); p.moveRunner(Point(0,32))
            } else {
                p.touchDown(.zero); p.drag(Point(-54,14)); p.advance(1.15)
                if snaps[side]%4 == 3 { p.drag(.zero) }
                p.lift(Point(-54,14),errorOverride:0)
            }
            p.advance(30)
            precondition(p.phase == .dead && p.result != nil)
            let previous = game
            game.resolve(p,cpuOffense:side == 1)
            if let slot = p.interceptor ?? p.tackler, !previous.tryPlay {
                let before = previous.defenderStats(slot,team:1-side)
                let after = game.defenderStats(slot,team:1-side)
                precondition(after.tackles == before.tackles + (p.tackler == nil ? 0:1))
                precondition(after.picks == before.picks + (p.result == .pick ? 1:0))
                precondition(after.sacks == before.sacks + (p.result == .sack ? 1:0))
            }
            precondition((1...4).contains(game.downs) && game.clock >= 0 && game.clock <= 60)
        }
        precondition(game.stage == .final && periods.isSuperset(of:[1,2,3,4]) && snaps.min()! > 0)
        print("Scripted",teams[0].name,teams[1].name,"model game, snaps",snaps,"final",game.score)
    }

    static func interceptionChecks() throws {
        func pick(_ x: Double,_ y: Double = 240,defending: Bool = true) -> PassingDrill {
            var p = PassingDrill(live:true,yard:42,contest:true)
            if defending { p.select(2) }
            p.snapCPU(run:false)
            p.lift(Point(245,140),errorOverride:0)
            precondition(p.phase == .inFlight)
            p.beginInterception(by:3,at:Point(x,y))
            precondition(p.interceptor == 3 && p.flight == nil && p.carrier == nil)
            return p
        }
        for human in [true,false] {
            var reference: Point?
            for hz in [30,60,120] {
                var p = pick(900,210,defending:human)
                precondition(p.phase == .running && p.result == nil && p.drive.x == -1)
                precondition(p.chaseMotion.count == 11 && (p.defender == 3) == human)
                if human {
                    p.switchPlayer(); precondition(p.defender == 3 && p.chaser == nil)
                    p.moveRunner(Point(0,44))
                } else {
                    let first = p.chaser
                    p.switchPlayer(); precondition(first != nil && first != p.chaser)
                    p.control(Point(-32,0))
                }
                for _ in 0..<hz { p.advance(1/Double(hz)) }
                precondition(p.phase == .running && p.pickYards > 0 && p.ballSpot == p.coverage[3].pos)
                precondition(p.qb.pos.x < p.takeoff.x && p.front.allSatisfy { $0.free })
                if human { precondition(p.ballSpot.y > 225) }
                else {
                    let k = p.chaser!
                    p.tackle(); p.switchPlayer()
                    precondition(p.chaseMotion[k].dive > 0 && p.chaser != k)
                }
                if let ref = reference { precondition(ref == p.ballSpot) }
                reference = p.ballSpot
            }
            for side in 0...1 {
                var m = Match(receive:side); m.series(42)
                var p = pick(351,240,defending:human)
                m.resolve(p)
                precondition(m.side == side && m.stats[side].attempts == 0)
                p.advance(5)
                precondition(p.result == .pick && p.pickSix && !m.canStopClock(after:p) && p.whistleDuration == 3)
                let before = m
                m.resolve(p)
                let defense = 1-side
                precondition(m.score[defense] == 6 && m.side == defense && m.stage == .conversion)
                precondition(m.stats[side].attempts == 1 && m.stats[side].picks == 1 && m.stats[side].completions == 0)
                precondition(m.stats[side].touchdowns == 0 && m.stats[defense].carries == 0)
                precondition(m.defenderStats(3,team:defense).returnTD == 1 && m.clock == 120-p.clockSeconds)
                m.kick(good:true)
                precondition(m.score[defense] == 7 && m.side == side && m.stage == .receive)
                m = before; m.touchdown(); m.stage = .two; m.resolve(p)
                precondition(m.score[defense] == 2 && m.side == defense && m.stage == .receive && m.clock == 120)
                m = before; m.quarter = 5; m.resolve(p)
                precondition(m.stage == .final && m.score[defense] == 6)
                var down = pick(1503,174,defending:human)
                down.advance(30)
                precondition(down.phase == .dead && down.result == .pick && down.returnTackler != nil)
                precondition(down.whistleDuration == 2.5)
                m = before; m.resolve(down)
                precondition(m.side == defense && m.downs == 1 && m.stage == .scrimmage)
                precondition(abs(m.exactBall-(2300-down.ballSpot.x)/20) < 1e-8)
                precondition(m.stats[side].yards == 0 && m.timeouts == before.timeouts)
                let saved = try JSONDecoder().decode(Match.self,from:JSONEncoder().encode(m))
                let db = saved.defenderStats(3,team:defense)
                precondition(db.picks == 1 && db.returnYards == down.pickYards)
            }
        }
        var tb = pick(2370)
        tb.moveRunner(Point(-60,0)); tb.advance(1)
        var m = Match(); m.series(42); m.resolve(tb)
        precondition(tb.pickTouchback && m.side == 1 && m.ball == 20 && m.score == [0,0])
        var safety = pick(2297,74)
        safety.steer(Point(60,0)); safety.advance(0.4); safety.moveRunner(Point(0,-36)); safety.advance(1)
        m = Match(); m.series(42); m.resolve(safety)
        precondition(safety.returnSafety && m.side == 0 && m.stage == .receive && m.score == [2,0])
        var sideline = pick(2296,74)
        sideline.moveRunner(Point(0,-36)); sideline.advance(1)
        m = Match(); m.series(42); m.resolve(sideline)
        precondition(sideline.outOfBounds && m.side == 1 && m.exactBall > 0 && m.exactBall < 1 && m.hashOffset == -60)
        precondition(Match.runoff(at:0.249) == 0 && Match.runoff(at:0.5) == 2 && Match.runoff(at:2.5) == 5)
        precondition(Match().timeouts == [2,2] && Match(minutes:3).timeouts == [3,3])
        precondition(tb.whistleDuration == 100.0/60)
        var short = Match(minutes:1); precondition(short.timeouts == [2,2])
        short.quarter = 2; short.clock = 0; short.timeouts = [0,1]; short.finishClock()
        precondition(short.timeouts == [2,2])
        print("Both interception controls, 30/60/120 Hz, pursuit, spots, pick six, PAT, tries, OT, safety, touchback and return saves passed")
    }

    static func decisionChecks() throws {
        var c = PlayContext(down:1,need:10,quarter:4,seconds:150,margin:-9)
        precondition(c.pace == .hurry && c.passChance == 0.94)
        c.seconds += 1; precondition(c.pace == .normal)
        c.seconds = 60; c.margin = 1
        precondition(c.pace == .protect && c.passChance == 0.08)
        c.down = 3; c.need = 2
        precondition(c.passChance == 0.16)
        c.margin = 0; precondition(c.passChance == 0.76)
        c.quarter = 5; precondition(c.pace == .normal && c.passChance == 0.29)
        c.quarter = 1
        precondition(c.coverage(roll:0.349,rotate:1) == 0 && c.coverage(roll:0.35,rotate:1) == 1)
        c.quarter = 2
        precondition(c.coverage(roll:0.99) == 3)
        c.need = 10
        precondition(c.coverage(roll:0.99) == 4)
        c.seconds = 61; precondition(c.coverage(roll:0.99) == 3)
        c = PlayContext()
        precondition(c.coverage(roll:0.4,rotate:0.37,replacement:0.6) == 1)
        precondition(c.coverage(roll:0.4,rotate:0.38,replacement:0.6) == 2)
        let short = ReceiverRead(slot:0,distance:112,depth:3,projectedGain:0,separation:50,
                                 future:48,risk:10,dangerous:false,open:true)
        let back = ReceiverRead(slot:4,distance:104,depth:2,projectedGain:0,separation:60,
                                future:51,risk:3,dangerous:false,open:true)
        let covered = ReceiverRead(slot:2,distance:99,depth:2,projectedGain:1,separation:8,
                                   future:16,risk:73,dangerous:true,open:false)
        func read(_ look: Int,_ real: Int,_ die: Double) -> QuarterbackRead {
            QuarterbackRead(c,arm:Arm(strength:7,skill:6),level:1,shown:look,scheme:real,roll:die)
        }
        let qb = read(0,0,0.64)
        precondition(qb.earliest(55) == 770 && qb.earliest(54) == 650)
        precondition(qb.deadline(16) == 820 && qb.deadline(17) == 1160 && qb.deadline(55) == 2150)
        precondition(qb.score(back,ms:1549,pressure:60) == nil && qb.score(back,ms:1550,pressure:60) != nil)
        precondition(qb.score(back,ms:649,pressure:24) == nil && qb.score(back,ms:650,pressure:24) != nil)
        precondition(!qb.release(short,ms:1119,pressure:58) && qb.release(short,ms:1120,pressure:58))
        precondition(qb.release(short,ms:650,pressure:54))
        precondition(qb.hotScore(short,ms:489) == nil && qb.hotScore(short,ms:490) != nil)
        precondition(qb.hotScore(covered,ms:520) == nil && read(0,2,0).hotScore(covered,ms:520) != nil)
        precondition(!read(2,0,0).recognized && !read(0,0,0.65).recognized)
        precondition(qb.aimChance(forced:true) < qb.aimChance(forced:false))
        for _ in 0..<2 { c.calls.record(0) }
        precondition(c.calls.bias("flat drag",level:3) == 1 && !read(0,0,0.93).recognized)
        c.calls.record(0)
        precondition(read(0,0,0.93).recognized && !read(0,0,0.95).recognized)
        precondition(c.calls.bias("flat drag",level:3) > c.calls.bias("streak seam",level:3))
        let lane = SkillMove.lane(among:[Point(50,0)])
        precondition(lane != nil && lane!.x < 1 && SkillMove.lane(among:[Point(2,0)]) == nil)
        // Drive-level history counts the actual call even on a turnover.
        var match = Match(receive:1)
        match.series(42)
        let offense = match.side
        var p = PassingDrill(live:true,yard:42,contest:true,scheme:0,showing:2)
        p.select(2); p.snapCPU(run:false); p.lift(Point(245,140),errorOverride:0)
        p.beginInterception(by:3,at:Point(1190,334))
        match.resolve(p,cpuOffense:true)
        precondition(match.playContext.calls.total == 0)
        p.advance(30); match.resolve(p,cpuOffense:true)
        match.side = offense; match.series(42)
        let copy = try JSONDecoder().decode(Match.self,from:JSONEncoder().encode(match))
        precondition(copy.playContext.calls.total == 1)
        match.side = 1-offense; precondition(match.playContext.calls.total == 0)
        match.side = offense; match.downs = 3; precondition(match.playContext.calls.total == 0)
        // A protected pocket can hold the short opening read until tick 68.
        var times = [Int]()
        for hz in [30,60,120] {
            var play = PassingDrill(concept:1,live:true,yard:32,contest:true,difficulty:2,scheme:2)
            play.select(3)
            play.startCPU(run:false,context:PlayContext(),recognition:1,runRoll:1)
            for _ in 0..<(hz*3) where play.phase == .aiming { play.advance(1/Double(hz)) }
            precondition(play.releasedAt > 0 && play.intended != nil)
            times.append(play.releasedAt)
        }
        precondition(times == [68,68,68])
        print("Clock, coverage history, disguise, blitz and live CPU reads at 30/60/120 Hz passed",times)
    }

    static func returnAndCoverageChecks() {
        var kick = Kickoff(strength:4,skill:5,power:42,aim:0)
        let runner = Runner(Point(300,240))
        kick.received = runner.pos
        var unit = Kickoff.lanes.map { Runner(Point(1610,$0),facing:-1) }
        unit.append(Runner(Point(1640,240),facing:-1))
        var motion = [DefenderMotion](repeating:DefenderMotion(),count:11)
        func step(_ tick: Int) {
            kick.cover(&unit,motion:&motion,runner:runner,landing:runner.pos,ticks:tick,level:1)
            let occupied = kick.partner.filter { $0 >= 0 }
            precondition(Set(occupied).count == occupied.count)
        }
        let start = kick.blockers[0].pos
        unit[6].pos = start+Point(9,0)
        step(2)
        precondition(kick.partner[0] == 6)
        unit[6].pos = start+Point(160,0)
        step(3)
        precondition(kick.partner[0] == -1 && kick.blockers[0].pos.x < start.x)
        unit[3].pos = kick.blockers[0].pos+Point(-6,0)
        step(4)
        precondition(kick.partner[0] == 3)
        for tick in 5...98 { step(tick) }
        precondition(kick.down[0] > 0 && kick.partner[0] == -1)
        for tick in 99...210 { step(tick) }
        precondition(kick.down[0] == 0 && kick.blockers[0].pos.x < start.x-5)
        precondition(kick.escort(0,Point(1100,240)) == Point(1380,320))
        kick.reversed = true
        precondition(kick.escort(0,Point(1101,240)) == Point(1003,320))

        // Spread Gun at midfield. The native room has Y = 540 - reference Y.
        var receivers = [Point(1280,394),Point(1280,154),Point(1290,286),Point(1280,104),Point(1180,182)].map { Runner($0) }
        var map = PassAssignments()
        map.install(receivers.map { $0.pos },middle:240,scheme:2,concept:0)
        precondition(map.primary == [0,3,4,-1,2,1,-1])
        precondition(map.zone(4,2,1300).point == Point(1340,330))
        precondition(map.zone(2,3,1300).point.x == 1360)
        receivers[2].pos.y -= 17
        precondition(!map.needsRefresh(receivers))
        receivers[2].pos.y -= 1
        precondition(map.needsRefresh(receivers))
        receivers[2].pos.y = 154
        receivers[1].pos.y = 286
        map.install(receivers.map { $0.pos },middle:240,scheme:3,concept:0)
        precondition(map.primary[4] == 1 && map.primary[5] == 2)
        let shallow = map.target(5,call:3,line:1300,pos:Point(1340,145),players:receivers)
        precondition(shallow.0 == Point(1350,154) && shallow.1 == 0.98)
        receivers[0].pos = Point(1480,380)
        receivers[0].velocity = Point(2,0)
        map.read(receivers,call:2,line:1300)
        precondition(map.help[6] == 0 && map.help[3] == -1)
        let help = map.target(6,call:2,line:1300,pos:Point(1470,340),players:receivers)
        precondition(help.0.x == 1542 && help.0.y > 324)
        precondition(PassAssignments.force(6.99,cap:0.82) == 0 && PassAssignments.force(18,cap:0.82) == 0.5)
        for call in 0...4 {
            var play = PassingDrill(concept:5,live:true,yard:40,contest:true,scheme:call)
            play.touchDown(.zero); play.drag(Point(-55,0))
            play.advance(1.5)
            precondition(play.phase == .aiming)
            for i in 0...1 {
                let mark = play.receivers[play.assignments.primary[i]].pos
                precondition(play.coverage[i].pos.x-mark.x < 120,"Corner abandoned short route")
            }
        }
        print("Kick escort release, reassignment, recovery and five pass shells passed")
    }

    static func collisionChecks() {
        for formation in 0..<10 {
            for flip in [false,true] {
                let set = Playbook.alignment(formation,800,flip)
                let spots = set.eligible+[set.back]
                let slot = [0,1,3].sorted { spots[$0].y > spots[$1].y }[1]
                let jobs = Playbook.underneath(spots,slot:slot,middle:240)
                precondition(Set(jobs) == Set([slot,2,4]))
            }
        }
        var corner = DefenderMotion(), wide = Runner(Point(800,180))
        wide.velocity = Point(-1,0)
        let before = corner.leverage(wide,tick:0,goal:false)
        let holding = corner.leverage(wide,tick:8,goal:false)
        let after = corner.leverage(wide,tick:9,goal:false)
        precondition(before == holding && after.x < holding.x)
        let low = CatchWindow(level:0), high = CatchWindow(level:3)
        precondition(low.receiver(skill:1,cpu:true,assisted:true) == 28)
        precondition(low.receiver(skill:1,cpu:true,assisted:false) == 23.75)
        precondition(high.receiver(skill:10,cpu:false,assisted:false) > high.receiver(skill:1,cpu:false,assisted:false))
        precondition(low.defender(skill:5,humanTeam:true,selected:false,jump:false) <
                     low.defender(skill:5,humanTeam:true,selected:true,jump:false))
        precondition(DefenderMotion.reaction(skill:1,stamina:1) == 32 && DefenderMotion.reaction(skill:10,stamina:10) == 24)
        var f = Flight(ground:.zero,heading:Point(1,0),speed:8,vertical:-1,height:15,tick:56)
        var tips = Deflections()
        tips.tip(&f,toward:Point(0,1),turn:0,speed:2,lift:1,delay:30)
        precondition(tips.playableAt == 86 && tips.count == 1 && f.vertical == 1 && f.heading == Point(0,1))
        f.tick = 86
        tips.tip(&f,toward:Point(1,0),turn:0,speed:2,lift:2,delay:45)
        precondition(f.vertical == -0.35 && f.speed == 1.44 && tips.count == 2 && tips.playableAt == 131)
        var wrap = Wrap(slot:6,limit:6,force:2)
        for _ in 1...3 { precondition(!wrap.advance()) }
        precondition(wrap.advance() && wrap.slot == 6)
        // Off-center masks reach farther head-on than from behind.
        for sign in [-1.0,1.0] {
            let body = Runner(Point(1200,240),facing:sign)
            func hit(_ x: Double, _ y: Double = 0, _ pose: ContactRating.Pose = .run,
                     speed: Double = 1, behind: Bool = false) -> Bool {
                var db = Runner(body.pos+Point(sign*x,y),facing:sign)
                db.launchDive(Point((behind ? sign : -sign)*speed,0))
                return ContactRating.diveHits(db,carrier:body,pose:pose)
            }
            precondition(hit(27) && !hit(28) && hit(-23,behind:true) && !hit(-24,behind:true))
            precondition(hit(27.49) && !hit(27.51))
            precondition(hit(15,-9.9) && !hit(15,-10) && hit(15,5) && !hit(15,6))
            precondition(!hit(15,speed:0.1) && !hit(15,0,.catchHigh) && hit(15,8,.catchHigh))
            precondition(hit(29,0,.aim) && !hit(29,0,.walk))
        }
        let lb = ContactRating("MLB",5,5), db = ContactRating("DB",5,5)
        precondition(abs(lb.force/db.force-1.5625) < 1e-8)
        precondition(ContactRating("WR",5,5).reach == 2.5 && ContactRating("TE",5,5).reach == 5)
        var motion = DefenderMotion(), runner = Runner(.zero)
        runner.velocity = Point(1,0)
        motion.close(&runner,from:.zero,gap:Point(50,0),speed:2,rating:5,extreme:false,userTeam:false)
        precondition(abs(runner.velocity.length-1.035) < 1e-8)
        motion.close(&runner,from:.zero,gap:Point(-50,0),speed:2,rating:5,extreme:false,userTeam:false)
        precondition(motion.chaseSpeed == 0)
        print("Tackle force, dive bounds, pursuit, catch reach, reaction and ricochet checks passed")
    }

    static func checkPulseAndDive() throws {
        var p = StadiumPulse(level:8)
        for i in 0...240 {
            p.tick(i == 0 ? 0:1.0/60,away:true,down:3,ready:i <= 120)
            let v = i <= 120 ? 50+Double(i)*0.25:max(50,80-Double(i-120)*0.4)
            precondition(abs(p.shown-v) < 1e-7)
            let alpha = min(1,max(0,Double(i-40)/15))
            precondition(abs(p.alpha-alpha) < 1e-7 && p.track == 54)
            if alpha > 0 {
                precondition(p.caption == (i <= 120 ? "LOUD":"CROWD"))
                // At sample 100 the source accumulator is one ULP below
                // 75. Its trace still has 40 amber pixels on that frame.
                precondition(p.fill == (i == 100 ? 40:Int((54*v/100).rounded())))
                precondition(p.color == (v >= 75 && i != 100 ? 0xc82e2e:0xe08f2a))
            }
            if i > 120 { precondition(abs(p.strength-0.6) < 1e-6) }
        }
        let elite = StadiumPulse.calm(skill:10,age:22,attitude:20)
        precondition(abs(elite-0.6) < 1e-7)
        var ordinary = StadiumPulse(level:8)
        ordinary.tick(1,away:true,down:1,ready:true)
        ordinary.tick(1,away:true,down:1,ready:true)
        precondition(ordinary.shown == 59 && ordinary.alpha == 0)
        ordinary.tick(0,away:true,down:1,ready:false,calm:elite)
        precondition(abs(ordinary.strength-0.072) < 1e-7)
        ordinary.sack(away:true)
        ordinary.tick(1,away:true,down:2,ready:true)
        precondition(ordinary.caption == "LOUD")
        for _ in 0..<20 { ordinary.tick(0.1,away:false,down:3,ready:true) }
        precondition(ordinary.alpha == 0 && ordinary.shown < 35 && ordinary.rumble == 0)
        let tallahassee = StadiumPulse.stadium(home:Campus.team(35),away:Campus.team(141),season:nil)
        precondition(tallahassee.track == 54)
        let road = StadiumPulse.stadium(home:Campus.team(35),away:Campus.team(83),season:nil)
        precondition(road.capacity == 25)
        var swapped = StadiumPulse(level:8), league = Match(receive:0)
        let previous = league; league.score[0] = 6
        swapped.change(from:previous,to:league,homeSide:0)
        precondition(swapped.mood == 80)
        var home = Match(receive:1)
        home.pulse = p
        var after = home; after.score[1] = 6
        p.change(from:home,to:after)
        precondition(p.mood == 80 && p.shake > 0)
        let encoded = try JSONEncoder().encode(home)
        let decoded = try JSONDecoder().decode(Match.self,from:encoded)
        precondition(decoded.pulse?.capacity == 100)
        for direction in [-1.0,1.0] {
            let runner = Runner(Point(900,200),facing:direction)
            var db = Runner(Point(900-25*direction,201),facing:direction)
            db.velocity = Point(direction*1.5,0.4)
            let launch = DiveImpact.rearLaunch(db,runner:runner)!
            precondition(abs(launch.x-2.85*direction)<1e-8 && abs(launch.y-0.68)<1e-8)
            db.launchDive(launch)
            let hit = DiveImpact(db,remaining:15)
            precondition(hit.frame(0) == 1 && hit.frame(6) == 1 && hit.frame(7) == 2)
            precondition(hit.offset(0) == .zero && hit.facing(-direction) == direction)
            var v = db.velocity*0.75, d = Point.zero
            for i in 1...60 {
                v = v*0.94; d = d+v
                precondition((hit.offset(i)-d).length < 1e-7)
            }
            db.pos.y += 5
            precondition(DiveImpact.rearLaunch(db,runner:runner) == nil)
        }
        print("241 Stadium Pulse samples, composure, hush, sack, save and mirrored dive slide passed")
    }
    static func diagnosticsChecks() throws {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? fm.removeItem(at:root) }
        let history = root.appendingPathComponent("history")
        let exports = root.appendingPathComponent("exports")
        func read(_ log: GameDiagnostics) throws -> String {
            let file = try log.export(to:exports)
            precondition(file.pathExtension == "txt")
            return try String(contentsOf:file,encoding:.utf8)
        }
        do {
            let log = GameDiagnostics(directory:history,bytesPerFile:2048)
            for i in 0..<250 { log.event("INPUT","sample=\(i) direction=-1") }
            log.event("PLAY",PassingDrill().diagnosticState)
            log.event("RESOLVE",Match().diagnosticState)
            log.event("FRAME_GAP","rawMs=180\ncontinuation")
            log.failure("slot.read",NSError(domain:"secret",code:123,userInfo:[NSFilePathErrorKey:"/secret-save.json"]))
            log.flush()
            let report = try read(log)
            precondition(!report.contains("sample=0 ") && report.contains("sample=249 "))
            precondition(!report.contains("secret") && report.contains("operation=slot.read code=123"))
            precondition(report.contains("rawMs=180 continuation") && report.contains("stage=receive"))
            let stats = log.summary()
            precondition(stats.events == 255 && stats.plays == 1 && stats.slow == 1 && stats.errors == 1 && !stats.memoryOnly)
            let files = try fm.contentsOfDirectory(at:history,includingPropertiesForKeys:nil)
            precondition(files.count == 3)
            for file in files {
                let data = try Data(contentsOf:file)
                precondition(data.count <= 2048)
            }
        }
        let next = GameDiagnostics(directory:history,bytesPerFile:2048)
        next.event("SCREEN","name=home")
        let historyText = try read(next)
        precondition(historyText.range(of:"operation=slot.read")!.upperBound < historyText.range(of:"name=home")!.lowerBound)
        try next.clear()
        let empty = try read(next)
        precondition(!empty.contains("operation=slot.read") && !empty.contains("name=home") && empty.contains("cleared=true"))
        let blocked = root.appendingPathComponent("regular-file")
        try Data().write(to:blocked)
        let memory = GameDiagnostics(directory:blocked,bytesPerFile:2048)
        for i in 0..<120 { memory.event("INPUT","sequence=\(i)") }
        let rescue = try read(memory)
        precondition(memory.summary().memoryOnly && rescue.contains("sequence=119") && !rescue.contains("sequence=0\n"))
        do { _ = try memory.export(to:blocked); preconditionFailure("invalid destination accepted") } catch {}
        print("Diagnostics export, rotation, relaunch, clear, privacy and storage failure passed")
    }
    static func checkReturns() throws {
        for side in 0...1 {
            for q in 1...4 {
                for (spot,phrase) in [(9.0,"deep in their own half"),(9.49,"deep in their own half"),
                    (9.5,"in their own half"),(10,"in their own half"),(15,"in their own half"),
                    (20,"in their own half"),(21,"in their own half"),(39,"in their own half"),
                    (39.5,"has it in midfield"),(40,"has it in midfield"),(50,"has it in midfield"),
                    (70,"has it in midfield"),(70.5,"has it in midfield"),(71,"on the 29"),
                    (90,"on the 10"),(90.5,"on the 10"),(90.51,"in the red zone"),(91,"in the red zone")] {
                    var m = Match(receive:side); m.quarter = q
                    m.series(Int(spot)); m.spotFraction = spot-Double(m.ball)
                    let before = m
                    precondition(m.possessionText("A") == "A "+phrase)
                    precondition(m.exactBall == spot && m.side == before.side && m.clock == before.clock)
                    precondition(m.score == before.score && m.timeouts == before.timeouts && m.stage == before.stage)
                }
            }
        }
        var roster = Campus.roster(141)
        let depth = DepthChart(roster)
        let slots = depth.kickoffSlots
        precondition(!slots.isEmpty && Set(slots).count == slots.count)
        for slot in slots { precondition(depth.starters[slots[0]].traits[2] >= depth.starters[slot].traits[2]) }
        roster[depth.starterIndices[slots[0]]!].benched = true
        let replacement = DepthChart(roster)
        let active = replacement.kickoffSlots
        precondition(!active.contains { replacement.starters[$0].id == depth.starters[slots[0]].id })
        var kick = PassingDrill(live:true,yard:25,contest:true)
        kick.dressKickoff(depth,replacement)
        kick.receiveKick(strength:7,skill:7,power:39,aim:0)
        for _ in 0..<500 where kick.phase == .inFlight { kick.advance(1.0/60) }
        precondition(kick.canKneel && kick.returnStars == min(11,slots.count))
        var kneel = kick
        kneel.moveRunner(Point(-30,0))
        precondition(kneel.result == .touchback && kneel.phase == .dead)
        kick.advance(1.0/60)
        let acceleration = 0.062+0.0058*Double(depth.starters[slots[0]].traits[2])
        precondition(abs(kick.runnerMotion.x-acceleration*0.94) < 0.00001 && kick.result == nil)
        let legacy = try JSONEncoder().encode(Match(receive:1))
        var m = try JSONDecoder().decode(Match.self,from:legacy)
        m.simulateKickoff(kicker:[5,5],seconds:3)
        precondition(m.ball == 15 && m.possessionText("B") == "B in their own half")
        m.series(7); precondition(m.possessionText("B") == "B deep in their own half")
        m = try JSONDecoder().decode(Match.self,from:JSONEncoder().encode(m))
        m.series(80); precondition(m.possessionText("B") == "B has possession")
        m.series(25); precondition(m.possessionText("B") == "B on their own 25")
        var punt = SpecialTeams(punt:true,yard:20,skill:10,strength:10,difficulty:1,cpu:true)
        for _ in 0..<300 where punt.phase != .returning { punt.tick() }
        precondition(punt.phase == .returning)
        let spot = punt.ball
        punt.manual = Point(0,80)
        punt.tick()
        precondition(abs(punt.ball.x-spot.x+0.091*0.94) < 0.000001 && punt.ball.y == spot.y)
        for _ in 0..<14 { punt.tick() }
        let forward = punt.heading
        var drag = punt
        drag.steerReturn(Point(0,30)); drag.tick()
        precondition(drag.carrier.velocity.x < 0 && abs(drag.carrier.velocity.y-0.091*0.75*0.94) < 0.00001)
        drag.flickReturn(Point(0,-35),restore:forward); drag.tick()
        precondition(drag.heading.x == -1 && abs(drag.carrier.velocity.y+2.1*0.94) < 0.00001)
        var slow = punt
        slow.flickReturn(Point(40,0),restore:forward); slow.tick()
        precondition(slow.stutter == 29 && abs(slow.carrier.velocity.x) < 0.1)
        punt.flickReturn(Point(-40,0),restore:forward)
        for _ in 0..<SkillMove.diveTicks { punt.tick() }
        precondition(punt.outcome == .tackled && punt.dive == 0)
        print("Checked possession boundaries, saved rotation and punt return motion")
    }
    static func returnSelection() throws {
        var team = Campus.roster(141)
        let before = try JSONEncoder().encode(team)
        precondition(!String(decoding:before,as:UTF8.self).contains("kickReturner"))
        team = try JSONDecoder().decode([Athlete].self,from:before)
        let rb = team.firstIndex { $0.position == "RB" }!
        let wr = team.firstIndex { $0.position == "WR" }!
        let safety = team.firstIndex { $0.position == "S" }!
        let qb = team.firstIndex { $0.position == "QB" }!
        for i in team.indices { team[i].traits = [4,4,3,6] }
        team[rb].traits = [6,7,9,8]; team[wr].traits = [8,4,9,8]
        let auto = DepthChart(team)
        precondition(auto.returnUnit.first?.id == team[wr].id && auto.puntReturner?.id == team[rb].id)
        precondition(!DepthChart.toggleReturner(&team,at:qb))
        precondition(DepthChart.toggleReturner(&team,at:wr))
        precondition(DepthChart.toggleReturner(&team,at:safety))
        precondition(team.filter { $0.kickReturner == true }.count == 1)
        let chosen = team[safety].id
        let saved = try JSONEncoder().encode(team)
        team = try JSONDecoder().decode([Athlete].self,from:saved)
        let selected = DepthChart(team)
        let unit = selected.returnUnit
        precondition(unit.first?.id == chosen && selected.puntReturner?.id == chosen)
        precondition(Set(unit.map { $0.id }).count == unit.count)
        var live = PassingDrill(live:true,yard:25,contest:true)
        live.dressKickoff(selected,auto)
        let acceleration = 0.062 + 0.0058*3
        precondition(live.returnAcceleration == acceleration)
        var flight = SpecialTeams(punt:true,yard:20,skill:8,strength:7,difficulty:1,cpu:true)
        flight.assignKickers(auto,selected)
        for _ in 0..<300 where flight.phase != .returning { flight.tick() }
        flight.tick()
        precondition(flight.phase == .returning && abs(flight.carrier.velocity.x+acceleration*0.94) < 1e-8)
        for penalty in 0...2 {
            var limited = team
            if penalty == 0 { limited[safety].benched = true }
            if penalty == 1 { limited[safety].injury = 1 }
            if penalty == 2 { limited[safety].gpa = 19 }
            let fallback = DepthChart(limited)
            precondition(fallback.returnUnit.first?.id == team[wr].id && fallback.puntReturner?.id == team[rb].id)
        }
        team.append(Athlete(name:"Reserve",position:"RB",year:1,traits:[1,1,1,1],ceiling:[4,4,4,4]))
        let end = team.count-1
        precondition(DepthChart.toggleReturner(&team,at:end))
        let id = team[end].id
        precondition(DepthChart(team).returnUnit.first?.id == id && DepthChart(team).starters[1].id != id)
        team.swapAt(rb,end)
        precondition(DepthChart(team).puntReturner?.id == id)
        precondition(!DepthChart.toggleReturner(&team,at:rb) && DepthChart(team).chosenReturner == nil)
        print("Shared kick and punt returner, role tie breaks, reserves, swaps, eligibility and old saves passed")
    }
    static func sidelinePunts() {
        for sign in [-1.0,1.0] {
            for spot in [27,47,83] {
                var k = SpecialTeams(punt:true,yard:spot,skill:10,strength:10,difficulty:1)
                k.power = 55; k.tap(); k.aim = -sign*(spot == 47 ? 99:225); k.tap()
                var previous = k.ball
                for _ in 0..<310 where k.phase != .done {
                    previous = k.ball; k.tick()
                }
                precondition(abs(previous.y-240) <= 168 && abs(k.ball.y-240) >= 168)
                precondition(k.outcome == .out && k.height > 1 && k.ball.x == k.ball.x.rounded())
                precondition(k.velocity.length == 0 && k.vertical == 0)
                let end = k.ball, elapsed = k.liveTicks
                k.tick(); precondition(k.liveTicks == elapsed && (k.ball-end).length == 0)
                var game = Match(receive:0)
                game.series(spot); game.downs = 4; game.resolveKick(k)
                precondition(game.side == 1 && game.downs == 1 && game.hashOffset == sign*60)
                precondition(game.stats[0].punts == 1 && game.score == [0,0])
                if spot >= 47 {
                    precondition(end.x > 2300 && game.exactBall == 1 && game.exactLine == 11)
                } else {
                    let yards = (2300-end.x)/20
                    precondition(yards != yards.rounded() && game.exactBall == yards && game.exactLine == yards+10)
                }
                var halftime = Match(receive:1)
                halftime.series(spot); halftime.quarter = 2; halftime.clock = 1
                halftime.resolveKick(k)
                precondition(halftime.stage == .receive && halftime.quarter == 3 && halftime.hashOffset == nil)
            }
        }
        print("Both sidelines, fractional first downs, airborne end-zone punts and halftime passed")
    }
    static func scrambleChecks() {
        for flipped in [false,true] {
            for hz in [30,60,120] {
                var p = PassingDrill(live:true,yard:32,contest:true,formation:2,flipped:flipped,fraction:0.24)
                p.select(2)
                p.snapCPU(run:false)
                p.control(Point(-32,0))
                for _ in 0..<(hz*75/60) { p.advance(1/Double(hz)) }
                p.drag(Point(300,140))
                p.lift(Point(300,140))
                precondition(p.carrier == -1 && p.phase == .running)
                for loss in [5.86,4.549,7.083,0.001] {
                    precondition(p.stoppedRun(at:p.scrimmage-20*loss,tackled:true) == .sack)
                }
                precondition(p.stoppedRun(at:p.scrimmage,tackled:true) == .keeper)
                precondition(p.stoppedRun(at:p.scrimmage+1,tackled:true) == .keeper)
                precondition(p.stoppedRun(at:p.scrimmage-20,tackled:false) == .keeper)
                // Resume forward motion after dropping deep into the pocket.
                p.steer(Point(32,0))
                for _ in 0..<(hz*12) where p.phase != .dead { p.advance(1/Double(hz)) }
                precondition(p.tackler != nil)
                // A loose ball can bounce beyond the line before the recovery.
                // Only test the tackle spot when it actually ends the play.
                if p.spill != nil {
                    precondition(p.result == .fumble || p.result == .recovered)
                    continue
                }
                precondition(p.exactGain < 0 && p.result == .sack && p.whistleDuration == 2.5)
                var game = Match()
                game.series(32)
                let team = game.side
                game.resolve(p,cpuOffense:true)
                precondition(game.stats[team].sacks == 1 && game.stats[team].sackYards == p.gained)
                precondition(game.stats[team].carries == 0 && game.stats[team].qbRush == 0)
                precondition(game.defenderStats(p.tackler!,team:1-team).sacks == 1)
            }
        }
        print("Scramble sacks, fractional spots, QB carries and defender credit passed at 30/60/120 Hz")
    }
    static func passingChecks() throws {
        for gain in [7,10,11,14,30] {
            var match = Match(minutes:1,receive:1)
            match.simulateKickoff(kicker:[9,9],seconds:3)
            let cards = match.kickoffCards("Florida State",returnGain:gain)
            precondition(cards == ["Florida State deep in their own half",
                gain > 10 ? "That's a good return":"It's a short return","Florida State in their own half"])
            let saved = try JSONDecoder().decode(Match.self,from:JSONEncoder().encode(match))
            precondition(saved.side == 1 && saved.clock == 57 && saved.ball == 7+gain && saved.line == 17+gain)
        }
        var m = Match()
        precondition(m.kickoffCards("Florida",returnGain:14).isEmpty)
        m.series(40)
        precondition(m.kickoffCards("Florida",returnGain:14) == ["Florida has it in midfield"] && m.ball == 40)
        m.series(19)
        precondition(m.kickoffCards("Florida",returnGain:nil).count == 1 && m.ball == 19)

        // Four first breaks from the same left hash, plus an out near the boundary.
        for (name,x,y) in [("curl",1484,245),("dig1",1404,310),("post",1615,292),
                           ("streak",1615,340),("out1",1508,275)] {
            let spot = Point(1500,name == "out1" ? 380:340)
            let route = Route(points:[Point(1300,340),spot],continuesDownfield:name=="post" || name=="streak",name:name)
            var ext = RouteExtension(), receiver = Runner(spot)
            ext.steer(&receiver,route:route,tick:1,slot:0,formation:2,line:1300,qb:Point(1250,240),
                      defenders:[],acceleration:0.14)
            precondition(ext.target == Point(Double(x),Double(y)))
            let first = ext.target
            for tick in 2...450 {
                ext.steer(&receiver,route:route,tick:tick,slot:0,formation:2,line:1300,qb:Point(1250,240),
                          defenders:[],acceleration:0.14)
                precondition((98...382).contains(ext.target!.y) && (1318...2485).contains(ext.target!.x))
            }
            precondition(ext.target != first && (route.continuesDownfield || ext.phase >= 3))
        }
        var r = Runner(Point(12,0))
        r.velocity = Point(1,0)
        precondition(!CatchWindow.canLeap(r,skill:4,ball:r.pos,marker:.zero))
        r.pos.x = 11
        precondition(CatchWindow.canLeap(r,skill:4,ball:Point(70,0),marker:.zero))
        precondition(!CatchWindow.canLeap(r,skill:3,ball:Point(70,0),marker:.zero))
        precondition(!CatchWindow.canLeap(r,skill:4,ball:Point(71,0),marker:.zero))
        precondition(!CatchWindow.canLeap(r,skill:9,ball:Point(11,0),marker:nil))
        for leaping in [true,false] {
            let height = leaping ? 60.0:30
            precondition(CatchWindow.inReach(height:height,leaping:leaping))
            precondition(!CatchWindow.inReach(height:height+1,leaping:leaping))
        }
        for hz in [30,60,120] {
            for mode in 0...2 {
                var p = PassingDrill(live:true,extended:true,yard:32,contest:true,scheme:4,formation:2)
                p.touchDown(.zero); p.drag(Point(-50,0))
                for _ in 0..<mode { p.secondFinger() }
                p.advance(0.4)
                let point = Point(mode == 2 ? -36:-24,-28)
                p.drag(point); p.lift(point,errorOverride:0)
                for _ in 0..<(hz*3) where p.phase == .inFlight { p.advance(1/Double(hz)) }
                precondition(p.carrier == 1 && p.catchHigh == (mode == 2))
                precondition(p.carryPose == (mode == 2 ? .catchHigh:.run))
                if mode == 0 { precondition(p.flight!.height > 19 && p.receivers[1].velocity.length > 0.1) }
            }
        }

        let offense = DepthChart(Campus.roster(141)), defense = DepthChart(Campus.roster(35))
        var medians = [Int]()
        for level in 0...3 {
            var sample = [Int]()
            for n in 0..<120 {
                let scheme = [1,2,3,2,1,0][(n/10)%6]
                var p = PassingDrill(concept:n%103,live:true,yard:32,contest:true,difficulty:level,scheme:scheme,formation:n%10)
                p.dress(offense:offense,defense:defense,cpuOffense:false,cpuDefense:true,difficulty:level)
                p.touchDown(.zero); p.drag(Point(-55,0))
                p.advance(10)
                precondition(p.result == .sack && p.tackler != nil)
                sample.append(p.ticks)
            }
            let median = sample.sorted()[60]
            precondition(abs(median-[281,222,153,126][level]) < 18)
            medians.append(median)
        }
        precondition(medians == medians.sorted(by:>))
        var manual = [Int]()
        for level in 0...3 {
            var times = [Int]()
            for formation in Playbook.formations.indices {
                var p = PassingDrill(live:true,yard:32,contest:true,difficulty:3-level,scheme:0,formation:formation)
                p.dress(offense:offense,defense:defense,cpuOffense:true,cpuDefense:false,difficulty:level)
                p.select(2); p.snapCPU(run:false); p.control(Point(-45,0))
                p.advance(10)
                precondition(p.result == .sack && p.ticks > 60)
                times.append(p.ticks)
            }
            manual.append(times.sorted()[5])
        }
        print("Held CPU quarterback against a manual inside rush, medians in ticks",manual)
        print("Kickoff cards, extended routes, stride and high catches passed. Held QB medians in ticks",medians)
    }
    static func checkCarrierAndCoverage() {
        var runner = CarrierRead(PlayContext())
        let center = Point(1000,240), obstacle = Runner(Point(1074,240))
        let lane = runner.aim(at:center,line:900,age:0,defenders:[obstacle])
        precondition(runner.lane == 298 && runner.brake && lane == Point(120,54).unit)
        let first = runner.limit(Point(2,0),cap:3,age:0)
        precondition(first == Point(0.2,0) && !runner.brake)
        _ = runner.aim(at:center,line:900,age:15,defenders:[obstacle])
        precondition(!runner.brake && runner.lane == 298)
        precondition(runner.limit(Point(2,0),cap:3,age:25) == Point(1.44,0))
        precondition(runner.limit(Point(2,0),cap:3,age:26) == Point(2,0))
        _ = runner.aim(at:center,line:900,age:30,defenders:[])
        precondition(runner.lane == 298)
        _ = runner.aim(at:center,line:900,age:45,defenders:[])
        precondition(runner.lane == 240)
        for offset in [Point(100,0),Point(-14,0),Point(74,47)] {
            var outside = CarrierRead(PlayContext())
            let path = outside.aim(at:center,line:900,age:0,defenders:[Runner(center+offset)])
            precondition(path == Point(1,0) && !outside.brake)
        }
        var hurry = CarrierRead(PlayContext(quarter:4,seconds:15,margin:-4))
        let sideline = hurry.aim(at:center,line:950,age:17,defenders:[obstacle])
        precondition(sideline == Point(105,-75).unit && !hurry.brake)
        precondition(hurry.aim(at:center,line:950,age:18,defenders:[]) == Point(1,0))
        var protect = CarrierRead(PlayContext(quarter:4,seconds:50,margin:4))
        precondition(protect.aim(at:Point(1000,365),line:930,age:0,defenders:[]).y < 0)
        var pass = Flight(ground:center,heading:Point(1,0),speed:5,vertical:-1,height:19)
        precondition(pass.defensiveArrival?.frames == 1 && pass.defensiveArrival?.spot == Point(1005,240))
        pass.vertical = 9; precondition(pass.defensiveArrival == nil)
        for side in [-1.0,1.0] {
            let near = Point(1000+side*400,240+side*155)
            let wide = Flight(ground:near,heading:Point(0,side),speed:12,vertical:-1,height:19)
            precondition(wide.defensiveArrival?.spot == Point(near.x,240+side*160))
            // The offensive flight stays live through the last eight units.
            var moving = wide
            moving.step()
            precondition((160...168).contains(abs(moving.ground.y-240)))
        }
        for (base,expected) in [(7,17),(14,24),(22,32)] {
            precondition(DefenderMotion.runDelay(base:base,stamina:5,qb:false,roll:0,scale:1) == expected)
            precondition(DefenderMotion.runDelay(base:base,stamina:5,qb:false,roll:0.999,scale:1) == expected+7)
        }
        var paths = [[Point]]()
        for hz in [30,60,120] {
            var play = PassingDrill(live:true,yard:40,contest:true,scheme:2,formation:2)
            play.select(2)
            play.startCPU(run:true,context:PlayContext(),runRoll:1)
            var track = [Point]()
            for _ in 0..<15 {
                for _ in 0..<(hz/10) { play.advance(1/Double(hz)) }
                track.append(play.ballSpot)
            }
            precondition(play.carrier == 4)
            paths.append(track)
        }
        precondition(paths[0] == paths[1] && paths[1] == paths[2])
        print("Carrier decisions, cut recovery, clock lanes, defensive arrival and 30/60/120 Hz handoffs passed")
    }

    static func checkPuntAndCoach() {
        for skill in 1...10 {
            var p = SpecialTeams(punt:true,yard:32,skill:skill,strength:6,difficulty:1,cpu:true)
            p.awaitPunt("Florida State")
            for _ in 0..<180 { p.tick() }
            precondition(p.liveTicks == 0 && p.prompt == "Florida State DECIDES TO PUNT")
            p.tap()
            for _ in 0..<15 { p.tick() }
            precondition(p.ball.x > p.kicker.x && p.reaching && p.prompt.isEmpty)
            p.tick()
            precondition(p.ball.x == p.kicker.x)
            for _ in 0..<5 { p.tick() }
            precondition(p.reachHeight == 12 && p.phase == .snap)
            let launch = 34+8*(10-skill)
            while p.liveTicks < launch-1 { p.tick() }
            precondition(p.phase == .snap && !p.reaching)
            p.tick()
            precondition(p.phase == .flight && p.flightAge == 0)
            for _ in 0..<500 where p.phase == .flight { p.tick() }
            precondition(p.phase == .returning && (219...221).contains(p.flightAge))
        }
        precondition(SpecialTeams.peelSchedule { 0 } == [20,20,0,0,0,0])
        precondition(SpecialTeams.peelSchedule { 0.12 } == Array(repeating:0,count:6))
        let near = SpecialTeams.blockTarget(from:.zero,threats:[Point(129,0)],carrier:Point(200,120))
        let far = SpecialTeams.blockTarget(from:.zero,threats:[Point(130,0)],carrier:Point(200,120))
        precondition(near.slot == 0 && far.slot == nil && far.point == Point(130,90))
        var g = Match(receive:0)
        g.series(50); g.downs = 4
        precondition(g.cpuKick == .punt)
        g.series(51); g.downs = 4
        precondition(g.cpuKick == .goal && g.simulatedDistance == 63)
        g.quarter = 4; g.clock = 75; g.score = [6,10]
        precondition(g.cpuKick == nil)
        g.series(67); g.clock = 20; g.score = [7,10]
        precondition(g.cpuKick == .goal)
        g.score = [10,7]
        precondition(g.cpuKick == nil)
        g.quarter = 2
        precondition(g.cpuKick == .goal)
        g.quarter = 1; g.series(45); g.punt(55,seconds:5)
        precondition(g.ball == 25 && g.side == 1 && g.clock == 15)
        g.series(44); g.punt(55,seconds:5)
        precondition(g.ball == 1 && g.side == 0 && g.clock == 10)
        for d in [17,30,40,50,58,63] {
            var wins = 0
            for i in 0...75 {
                for j in 0...d where Match.madeFieldGoal(kick:i,difficulty:j) { wins += 1 }
            }
            precondition(abs(Double(wins)/Double(76*(d+1)) - (1-Double(d)/152)) < 1e-9)
        }
        print("Punt confirmation, hold times, blocker radius, fourth down, simulated placement and goal odds passed")
    }

    static func checkNFL() {
        let college = ExhibitionLeague.college
        precondition(college.next == .nfl && college.next.next == .highSchool && college.next.next.next == college)
        precondition(college.venue(900005,neutralCount:60) == nil && college.venue(-2,neutralCount:60) == -2)
        precondition(college.next.venue(35,neutralCount:60) == nil && college.next.venue(-2,neutralCount:60) == nil)
        precondition(college.next.venue(-1,neutralCount:60) == -1 && college.next.venue(900031,neutralCount:60) == 900031)
        precondition(NFL.teams.count == 32 && NFL.teams.values.reduce(0) { $0+$1.kits.count } == 186)
        let divisions = Dictionary(grouping:NFL.teams.values,by:{ $0.conference })
        precondition(divisions.count == 8 && divisions.values.allSatisfy { $0.count == 4 })
        for id in NFL.ids {
            let team = Campus.team(id)
            let players = Campus.roster(id)
            precondition(team.id == id && team.nfl && !team.high && team.kits.count >= 2)
            precondition(players.map { $0.position } == Campus.positions)
            precondition(NFL.clubs[id]!.players.map { $0.lineupSlot }.sorted() == Array(1...24))
            for p in players {
                precondition(p.pro != nil && p.overall == NFL.overall(p.traits))
                precondition((1...10).contains(p.rating) && (1...10).contains(p.potential))
                precondition(p.traits.allSatisfy { (1...10).contains($0) })
            }
            let chart = DepthChart(players)
            precondition(chart.rating(offense:true) == team.offense && chart.rating(offense:false) == team.defense)
            precondition(chart.starters.map { $0.id } == players.map { $0.id })
            precondition(team.kits.enumerated().allSatisfy { $0.element.count == 11 && $0.element[10] == $0.offset })
            precondition(Campus.highIndex[id] == nil && Campus.collegeIndex[id] == nil)
        }
        let buffalo = Campus.roster(900000)
        precondition(buffalo[0].name == "Josh Allen" && buffalo[0].traits == [10,10,8,9])
        precondition(buffalo[0].overall == 98 && buffalo[0].rating == 10 && buffalo[0].pro?.age == 30)
        precondition(Campus.roster(900000)[0].id != buffalo[0].id)
        for roll in 0..<100 {
            let show = Broadcast.choose(Campus.team(900004),Campus.team(900011),homeRoll:roll)
            precondition([Broadcast.cbs,.espn,.fox].contains(show))
        }
        exhibition(ExhibitionLeague.nfl.matchup)
        print("NFL exhibition cycle, 8 divisions, 32 clubs, 768 players, 186 uniforms and unit ratings passed")
    }

    static func practiceChecks() {
        let play = PassingDrill(live:true,yard:32,contest:true,scheme:2)
        var qb = play
        qb.touchDown(.zero); qb.drag(Point(-55,0)); qb.drag(.zero); qb.lift(.zero)
        precondition(qb.canKneel)
        qb.moveRunner(Point(40,0))
        precondition(qb.tookKnee && qb.result == .keeper && qb.exactGain < 0 && !qb.diving)
        var game = Match(); game.series(32); game.resolve(qb)
        precondition(game.stats[0].sacks == 0 && game.stats[1].sacks == 0)
        var kick = play
        kick.receiveKick(strength:7,skill:7,power:39,aim:0)
        for _ in 0..<500 where kick.phase == .inFlight { kick.advance(1.0/60) }
        precondition(kick.canKneel)
        kick.moveRunner(Point(40,0))
        precondition(kick.tookKnee && kick.result == .touchback)
        var pick = play
        pick.practiceInterception()
        precondition(pick.phase == .running && pick.interceptor == 3 && !pick.canKneel)
        var miss = play
        miss.practiceMiss(); miss.advance(2)
        precondition(miss.result == .miss && miss.phase == .dead)
        let air = miss.deadPass(at:12)!
        precondition(air.height > 1 && miss.deadPass(at:12)!.ground == air.ground)
        precondition(miss.deadPass(at:100)!.height == 1 && qb.deadPass(at:10) == nil)
        var blitz = PassingDrill(live:true,yard:32,contest:true,scheme:0)
        blitz.dress(offense:DepthChart(Campus.roster(141)),defense:DepthChart(Campus.roster(35)),
                    cpuOffense:true,cpuDefense:false,difficulty:1)
        blitz.select(2); blitz.snapCPU(run:false,release:180); blitz.control(Point(-32,0))
        blitz.advance(0.8)
        precondition(blitz.centerMark == 2 && blitz.blocked(2) && blitz.phase == .aiming)
        let concept = PassingDrill.playNames.firstIndex(of:"Post wheel")!
        for flip in [false,true] {
            for formation in Playbook.formations.indices {
                let wheel = PassingDrill(concept:concept,live:true,yard:32,contest:true,formation:formation,flipped:flip)
                let route = wheel.routes[4]
                precondition(route.name == "wheel" && route.points.count == 4)
                var back = wheel.receivers[4]
                for _ in 0..<155 { back.follow(route,acceleration:0.14) }
                precondition(back.waypoint >= 3 && abs(back.pos.y-route.points[2].y) < 18)
                for scheme in 0...4 {
                    var short = PassingDrill(concept:concept,live:true,yard:78,contest:true,scheme:scheme,
                                            formation:formation,flipped:flip,shortYardage:true)
                    short.touchDown(.zero); short.drag(Point(-55,0))
                    for i in 0..<2 {
                        let r = short.assignments.primary[i]
                        precondition(r >= 0 && short.coverage[i].pos.x-short.scrimmage <= 44)
                    }
                    short.advance(0.55)
                    for i in 0..<2 {
                        let r = short.assignments.primary[i]
                        let gap = short.coverage[i].pos.x-short.receivers[r].pos.x
                        precondition(gap < 75,"Outside cushion "+String(gap))
                    }
                }
            }
        }
        let late = PlayContext(down:4,need:2,yard:78,quarter:2,seconds:40)
        precondition(late.coverage(roll:0.999) != 4)
        print("Practice interception, kneels, rebound, inside blitz, 20 wheels and 100 short-yardage shells passed")
    }
    static func main() throws {
        practiceChecks()
        specialTeams()
        checkNFL()
        checkCarrierAndCoverage()
        checkPuntAndCoach()
        try passingChecks()
        scrambleChecks()
        try checkReturns()
        try diagnosticsChecks()
        try checkPulseAndDive()
        returnAndCoverageChecks()
        try decisionChecks(); collisionChecks()
        try interceptionChecks()
        try rotationChecks(); coverageUnitChecks()
        try gameplayChecks(); exhibition()
        liveChecks()
        checkBallSkills(); try kickoffChecks()
        try returnSelection(); sidelinePunts()
        precondition(CGFont(CGDataProvider(data:Pack.operatorFont as CFData)!) != nil)
        for data in [Pack.cover,Pack.marks] {
            let source = CGImageSourceCreateWithData(data as CFData,nil)!
            precondition(CGImageSourceCreateImageAtIndex(source,0,nil) != nil)
        }
        precondition(Campus.collegeIndex.count == 427 && Campus.highIndex.count == 13579)
        precondition(Campus.players.values.reduce(0){$0+$1.count} == 2954)
        precondition(Campus.schedules.count == 16)
        for t in Campus.colleges {
            precondition(Campus.roster(t.id).count == 24 && (2...12).contains(t.kits.count) && t.kits.allSatisfy { $0.count == 11 })
        }
        precondition(Campus.colleges.reduce(0){$0+$1.kits.count} == 2986)
        precondition(Campus.team(141).kits.count == 12 && Campus.team(35).kits.count == 7)
        print("427 colleges, 13579 high schools, 2954 player overrides, 16 schedules verified")
        precondition(Playbook.templates.count == 103 && Playbook.formations.count == 10)
        var layouts = 0
        for play in Playbook.templates.indices {
            for formation in Playbook.formations.indices {
                for yard in [1,50,99] {
                    for flipped in [false,true] {
                        let snap = PassingDrill(concept:play,live:true,yard:yard,contest:true,formation:formation,flipped:flipped)
                        precondition(snap.routes.count == 5 && snap.coverage.count == 7)
                        for route in snap.routes {
                            precondition(route.points.count >= 2)
                            if yard == 50 {
                                var receiver = Runner(route.points[0])
                                for _ in 0..<900 {
                                    receiver.follow(route,acceleration:0.14)
                                    if receiver.waypoint == route.points.count { break }
                                }
                                precondition(receiver.waypoint == route.points.count,route.name+" in formation "+String(formation))
                            }
                            precondition(route.points.allSatisfy { (100...2500).contains($0.x) && (72...408).contains($0.y) })
                        }
                        layouts += 1
                    }
                }
            }
        }
        print("Checked \(layouts) layouts for all formations and passing concepts")
        for call in 0...4 {
            for look in [-1,0,2,3] {
                var play = PassingDrill(live:true,yard:41,contest:true,scheme:call,showing:look)
                precondition(play.scheme == call && play.coverage.count == 7)
                if look >= 0 {
                    let shown = PassingDrill(live:true,yard:41,contest:true,scheme:look)
                    precondition(play.coverage.map { $0.pos } == shown.coverage.map { $0.pos })
                }
                play.select(6); play.snapCPU(run:false); play.advance(1.7)
                play.throwCPU(); play.advance(25)
                precondition(play.result != nil)
            }
        }
        var game = Match()
        game.series(25)
        for _ in 0..<4 {
            var p = PassingDrill(yard:game.ball,contest:true)
            p.touchDown(.zero); p.lift(Point(-25,0)); p.advance(25)
            precondition(p.phase == .dead)
            game.resolve(p)
        }
        precondition(game.side == 1 && game.ball == 75 && game.downs == 1)
        game.touchdown(); game.kick(good:true)
        precondition(game.score == [0,7] && game.stage == .receive && game.side == 0)
        game.quarter = 4; game.clock = 0; game.score[0] = 7; game.finishClock()
        precondition(game.ot && game.ball == 75)
        game.kick(good:true); game.kick(good:false)
        precondition(game.stage == .final && game.score == [10,7])
        for id in [141,Campus.colleges.first{$0.level=="FCS"}!.id,299,10001] {
            var program = Program(school:id,name:"Test")
            program.automatic = true
            while program.phase == 0 && program.week < 26 {
                if program.next != nil {
                    var m = Match(minutes:1)
                    for _ in 0..<400 where m.stage != .final {
                        m.simulateSnap(attack:7,defense:6)
                    }
                    precondition(m.stage == .final && m.score[0] != m.score[1])
                    program.finish(m)
                } else { program.finish(nil) }
                if program.week == 4 {
                    let bytes = try JSONEncoder().encode(program)
                    program = try JSONDecoder().decode(Program.self,from:bytes)
                    precondition(program.school == id && program.week == 4)
                }
            }
            precondition(program.phase > 0 && program.schedule.count >= 8)
            print(program.team.level,program.record,program.stageTitle)
            if program.career {
                precondition(program.grades.count == 10 && !program.offers.isEmpty)
            } else {
                precondition(program.bracket.count == 1)
                for _ in 0..<5 { program.offseason() }
                precondition(program.year == 2 && program.week == 1 && (24...30).contains(program.roster.count))
            }
        }
        print("Full season and save checks passed")
    }
}
