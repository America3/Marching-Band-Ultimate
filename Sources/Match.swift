import Foundation

extension DepthChart {
    // Match kickoff.js eligibility and tie order. Empty depth-chart slots
    // have synthetic ratings, but must not get a visible roster star.
    var kickoffSlots: [Int] {
        orderedSlots(["RB","WR","TE","OLB","MLB","LB","DB","S"],by:[2,3,0,1])
    }
    var returnUnit: [Athlete] {
        var unit = kickoffSlots.map { starters[$0] }
        if let chosen = chosenReturner {
            unit.removeAll { $0.id == chosen.id }
            unit.insert(chosen,at:0)
        }
        return unit
    }
    var puntReturner: Athlete? {
        // punt.js ranks strength before skill and uses a narrower fallback pool.
        if let chosen = chosenReturner { return chosen }
        return orderedSlots(["WR","RB","DB"],by:[2,3,1,0]).first.map { starters[$0] }
    }
    // Reserve the returner before choosing jammers. An empty role uses
    // generic ratings instead of putting a second copy of the PR on the field.
    func puntUnit(receiving: Bool) -> [Athlete?] {
        let pr = receiving ? puntReturner:nil
        var used = Set<Int>()
        func take(_ roles: [String],_ traits: [Int]) -> Athlete? {
            let list = orderedSlots(roles,by:traits)
            guard let slot = list.first(where: { !used.contains($0) && starters[$0].id != pr?.id }) else { return nil }
            used.insert(slot)
            return starters[slot]
        }
        func backer() -> Athlete? { take(["OLB","MLB","LB"],[1,2,0,3]) }
        func corner() -> Athlete? { take(["DB"],[2,3,0,1]) }
        if receiving {
            func rush() -> Athlete? { take(["DL"],[2,3,1,0]) }
            func safety() -> Athlete? { take(["S"],[2,0,3,1]) }
            return [rush(),rush(),backer(),backer(),backer(),backer(),corner(),corner(),safety(),safety(),pr]
        }
        let leg = take(["P"],[0,1]) ?? take(["K"],[0,1])
        func shield() -> Athlete? { take(["OL","DL"],[1,0,2,3]) }
        return [leg,take(["TE"],[1,2]),backer(),take(["OL"],[0,1,2]),backer(),backer(),
                corner(),corner(),shield(),shield(),shield()]
    }
    private func orderedSlots(_ roles: [String],by traits: [Int]) -> [Int] {
        return starters.indices.filter { starterIndices[$0] != nil && roles.contains(starters[$0].position) }
            .sorted { a,b in
                for index in traits {
                    let left = starters[a].traits[index], right = starters[b].traits[index]
                    if left != right { return left > right }
                }
                return (starterIndices[a] ?? a) < (starterIndices[b] ?? b)
            }
    }
}

extension PassingDrill {
    mutating func dressKickoff(_ receiving: DepthChart,_ kicking: DepthChart) {
        let slots = receiving.returnUnit
        returnStars = min(11,slots.count)
        coverageStars = min(11,kicking.kickoffSlots.count)
        escortTraits = slots.dropFirst().prefix(10).map { $0.traits }
        pursuitTraits = kicking.kickoffSlots.prefix(10).map { kicking.starters[$0].traits }
        guard let runner = slots.first else { return }
        returnAcceleration = 0.062+0.0058*Double(runner.traits[2])
        strengths[5] = runner.traits[1]
    }

    // Bind each on-field slot once at the snap. CPU throw prediction calls
    // the same routeAcceleration as the actual receiver on each tick.
    mutating func dress(offense: DepthChart, defense: DepthChart,
                        cpuOffense: Bool, cpuDefense: Bool, difficulty: Int) {
        let backs = [offense.starters[0]]+offense.receivers
        let shell = defense.coverage
        let cpu = FieldRatings.cpuFactor(difficulty)
        let running = backs.map { p -> Double in
            let base = FieldRatings.band(p.position,p.traits[2])
            if !cpuOffense { return base }
            return base*cpu*(p.position == "WR" || p.position == "TE" ? 0.90:1)
        }
        let pursuit = shell.map { p -> Double in
            let secondary = p.position == "DB" || p.position == "S"
            let scale = cpuDefense ? FieldRatings.cpuFactor(difficulty,secondary:secondary):1
            return FieldRatings.band(p.position,p.traits[2])*scale
        }
        let line = Array(defense.starters[11...14])
        let rush = line.map { FieldRatings.band("DL",$0.traits[2])*(cpuDefense ? cpu:1) }
        // Keep the run and CPU timing separate from human pass protection.
        let matchups = [6,7,9,10].enumerated().map { j,slot -> Int in
            let a = offense.starters[slot].traits, b = line[j].traits
            return 2*(a[0]+a[1]-b[0]-b[1])
        }
        func contact(_ player: Athlete, cpuSide: Bool) -> ContactRating {
            ContactRating(player.position,player.traits[1],player.traits[0],factor:cpuSide ? cpu:1)
        }
        let protection = [6,7,9,10].enumerated().map { j,slot -> PassBlock in
            let ol = offense.starters[slot].traits
            return PassBlock(skill:ol[0],power:ol[1],defender:contact(line[j],cpuSide:cpuDefense),level:cpuOffense ? 3-difficulty:difficulty)
        }
        let reads = shell.map { p in
            let scale = cpuDefense ? cpu:1
            return DefenderMotion.reaction(skill:FieldRatings.curve(p.traits[0])*scale,
                                           stamina:FieldRatings.curve(p.traits[3])*scale)
        }
        let rates = FieldRatings(acceleration:running,stamina:backs.map { FieldRatings.curve($0.traits[3]) },
                                 defending:pursuit,tackle:shell.map { $0.traits[1] },
                                 rush:rush,matchup:matchups,protection:protection,
                                 readStamina:shell.map { FieldRatings.curve($0.traits[3])*(cpuDefense ? cpu:1) },
                                 cpuCatching:cpuOffense,
                                 qbSpeed:FieldRatings.curve(backs[0].traits[2]),
                                 offenseContact:backs.map { contact($0,cpuSide:cpuOffense) },
                                 defenseContact:(shell+line).map { contact($0,cpuSide:cpuDefense) },
                                 receiving:offense.receivers.map { $0.traits[0] },
                                 ballSkill:shell.map { $0.traits[0] },reaction:reads,
                                 speed:shell.map { FieldRatings.curve($0.traits[2]) })
        strengths = backs.map { $0.traits[1] }
        defenseStrength = defense.rating(offense:false)
        blockRating = offense.starters[6...10].reduce(0) { $0+$1.traits[1] }/5
        configure(rates)
    }
}

struct LineStats: Codable {
    var attempts = 0, completions = 0, yards = 0, touchdowns = 0, picks = 0
    var rush = 0, rushingTD = 0, sacks = 0, carries = 0, firstDowns = 0
    var qbRush = 0, qbTD = 0
    var qbCarries: Int?, sackYards: Int?
    var fieldGoals: Int?, extraPoints: Int?, punts: Int?
    var receiving = [Int](repeating: 0, count: 5)
    var catches = [Int](repeating: 0, count: 5)
    var scores = [Int](repeating: 0, count: 5)

    var qbGrade: Double {
        var g = 2 + Double(yards)/42 + 1.7*Double(touchdowns)
        g += Double(qbRush)/32 + 2*Double(qbTD) - 2*Double(picks) - 0.35*Double(sacks)
        if attempts >= 5 { g += (100*Double(completions)/Double(attempts)-60)/18 }
        return max(1,min(20,g))
    }
    mutating func add(_ b: LineStats) {
        attempts += b.attempts; completions += b.completions; yards += b.yards
        touchdowns += b.touchdowns; picks += b.picks; sacks += b.sacks
        rush += b.rush; rushingTD += b.rushingTD; carries += b.carries
        qbRush += b.qbRush; qbTD += b.qbTD; firstDowns += b.firstDowns
        fieldGoals = (fieldGoals ?? 0)+(b.fieldGoals ?? 0)
        extraPoints = (extraPoints ?? 0)+(b.extraPoints ?? 0)
        punts = (punts ?? 0)+(b.punts ?? 0)
        qbCarries = (qbCarries ?? 0)+(b.qbCarries ?? 0)
        sackYards = (sackYards ?? 0)+(b.sackYards ?? 0)
        for i in 0..<5 {
            receiving[i] += b.receiving[i]; catches[i] += b.catches[i]; scores[i] += b.scores[i]
        }
    }
}

// Roll once at kickoff, including the independent conference draws for
// nonconference games. Keep the selection through replays and saved games.
enum Broadcast: String, Codable {
    case abc, espn, cw, fox, cbs, nbc

    static func choose(_ away: School, _ home: School, awayRoll: Int = Int.random(in:0..<100),
                       homeRoll: Int = Int.random(in:0..<100), useHome: Bool = Bool.random()) -> Broadcast {
        if home.nfl {
            // One draw per game. The display export supplies these three
            // networks but no weighting table.
            return [Broadcast.cbs,.espn,.fox][homeRoll % 3]
        }
        if home.high || away.high { return .cbs }
        if home.level == "D2" || away.level == "D2" { return .espn }
        if home.id == 99 { return .nbc }
        let same = away.conference == home.conference && home.conference != "IND"
        let team = same || useHome ? home:away
        let roll = same || useHome ? homeRoll:awayRoll
        switch team.id == 99 ? "B1G":team.conference {
        case "SEC": return .abc
        case "ACC": return roll < 90 ? .espn:.cw
        case "B1G": return roll < 64 ? .fox:(roll < 82 ? .cbs:.nbc)
        case "B12": return roll < 60 ? .espn:.fox
        case "MWC": return roll < 37 ? .cbs:(roll < 69 ? .cw:.fox)
        case "AAC","MAC": return .espn
        case "CUSA": return roll < 35 ? .cbs:.espn
        case "P12": return roll < 50 ? .cw:.cbs
        case "CAA": return roll < 95 ? .espn:.cw
        default:
            if team.level == "FCS" { return .espn }
            return roll < 45 ? .espn:(roll < 65 ? .cbs:(roll < 75 ? .fox:.cw))
        }
    }
}

struct DefenderStats: Codable {
    var tackles = 0, sacks = 0, picks = 0
    var returnYards: Int?, returnTD: Int?
}

struct Match: Codable {
    enum Stage: String, Codable { case receive, scrimmage, conversion, two, final }
    var stage = Stage.receive
    var side = 0, quarter = 1, clock = 120, duration = 120
    var score = [0,0], downs = 1, ball = 25, line = 35
    var timeouts = [3,3]
    var stats = [LineStats(), LineStats()]
    var log = [String]()
    var otHalf = 0
    var first = 0
    // Optional for the existing save format. The direction is in stadium coordinates.
    var wind: Wind?
    var broadcast: Broadcast?
    var pulse: StadiumPulse?
    // Stable defensive assignment within each team. Older saves have none.
    private var defenders: [Int:DefenderStats]?
    func defenderStats(_ slot: Int, team: Int) -> DefenderStats {
        defenders?[team*11+slot] ?? DefenderStats()
    }
    private mutating func credit(_ play: PassingDrill) {
        guard let slot = play.interceptor ?? play.tackler else { return }
        let team = 1-side
        var row = defenderStats(slot,team:team)
        if play.interceptor != nil {
            row.picks += 1
            row.returnYards = (row.returnYards ?? 0)+play.pickYards
            if play.pickSix { row.returnTD = (row.returnTD ?? 0)+1 }
        }
        else {
            row.tackles += 1
            if play.result == .sack { row.sacks += 1 }
        }
        if defenders == nil { defenders = [:] }
        defenders?[team*11+slot] = row
    }
    var firstLeft: Bool?
    var hashOffset: Double?
    // Preserve the old whole-yard fields for existing saves and play selection.
    // Only the unrounded marks decide whether the runner reached the sticks.
    var spotFraction: Double?
    var lineFraction: Double?
    // Older slots omit the counter. The first rotating line is variant two.
    private var possessionVariant: Int?
    mutating func possessionText(_ team: String) -> String {
        // s_update_commentary case 7 rounds the signed mark, ties to even.
        let mark = Int((exactBall-50).rounded(.toNearestOrEven))
        if mark < -40 { return team+" deep in their own half" }
        if mark > 40 { return team+" in the red zone" }
        if (-10...20).contains(mark) { return team+" has it in midfield" }
        let variant = possessionVariant ?? 1
        possessionVariant = (variant+1)%3
        let yards = String(50-abs(mark))
        if variant == 2 { return team+" has possession" }
        if mark < 0 { return team+(variant == 0 ? " on their own "+yards:" in their own half") }
        return team+(variant == 0 ? " has it on the ":" on the ")+yards
    }
    // Optional for pre-0.9 saves. Only an actual human defensive call
    // teaches the opposing QB, never a replay, a menu change or a simulation.
    private var coverageHistory: [Int:CoverageHistory]?
    private var situation: PlayContext {
        PlayContext(down:tryPlay ? 6:downs,need:distance,yard:ball,quarter:quarter,
                    seconds:clock,margin:score[side]-score[1-side])
    }
    private var historyKey: Int { side*10+situation.situation.rawValue }
    var playContext: PlayContext {
        var context = situation
        context.calls = coverageHistory?[historyKey] ?? CoverageHistory()
        return context
    }
    var exactBall: Double { Double(ball)+(spotFraction ?? 0) }
    var exactLine: Double { Double(line)+(lineFraction ?? 0) }
    var attacksLeft: Bool {
        let otherEnd = quarter == 2 || quarter == 4
        return ((side == 0) != otherEnd) == (firstLeft ?? true)
    }
    enum Decision { case punt, goal, extraPoint }
    // Live CPU offense and simulated possessions share the offline
    // coach. Keep the human's fourth-down menu independent of that call.
    // Convert to the signed reference spot with midfield at zero.
    var cpuKick: Decision? {
        guard stage == .scrimmage else { return nil }
        let deficit = score[1-side]-score[side], spot = exactBall-50
        if !ot && spot > 0 && (1...20).contains(clock) &&
            (quarter == 2 || (quarter == 4 && (0...3).contains(deficit))) { return .goal }
        guard downs == 4 else { return nil }
        if ot { return spot > 10 && deficit < 4 ? .goal:nil }
        if quarter == 4 && (1...75).contains(clock) && (1...8).contains(deficit) &&
            (deficit > 3 || spot < 14) { return nil }
        if deficit > 16 && spot < 0 { return .punt }
        if quarter == 4 && deficit >= 8 { return spot > 10 && (9...11).contains(deficit) ? .goal:nil }
        if (quarter == 2 || quarter == 4) && (1...60).contains(clock) && (1...8).contains(deficit) { return nil }
        return spot > 0 ? .goal:.punt
    }

    var simulatedDistance: Int { bound(Int((114-exactBall).rounded()),17,63) }
    static func madeFieldGoal(kick: Int, difficulty: Int) -> Bool { kick >= difficulty }

    var kickChoice: Decision? {
        if stage == .conversion { return .extraPoint }
        guard stage == .scrimmage else { return nil }
        if ot {
            guard quarter <= 6 && downs > 1 else { return nil }
            if downs == 4 || (otHalf == 1 && score[1-side]-score[side] <= 3) { return .goal }
        } else {
            if downs == 4 { return ball < 48 ? .punt:.goal }
            if (quarter == 2 || quarter == 4) && (1...20).contains(clock) && ball >= 48 { return .goal }
        }
        return nil
    }
    var downName: String { ["1st","2nd","3rd","4th"][downs-1] }
    var ot: Bool { quarter > 4 }
    var distance: Int { max(1,Int((exactLine-exactBall).rounded())) }
    var tryPlay: Bool { stage == .conversion || stage == .two }
    var period: String { ot ? "OT \(quarter-4)" : ["1st","2nd","3rd","4th"][quarter-1] }
    var time: String { ot ? "OT" : String(format:"%d:%02d",clock/60,clock%60) }
    var down: String {
        if stage == .receive { return "KICKOFF" }
        if stage == .final { return "FINAL" }
        if tryPlay { return "CONVERSION" }
        let toGo = exactLine == 100 ? "Goal" : (exactLine-exactBall < 1 ? "Inches":String(distance))
        return downName + " & " + toGo
    }

    init(minutes: Int = 2, receive: Int = 0) {
        duration = 60*minutes; clock = duration; side = receive; first = receive
        timeouts = halfTimeouts
    }

    private var halfTimeouts: [Int] { duration <= 120 ? [2,2]:[3,3] }
    mutating func record(_ note: String) {
        log.insert("\(period)  \(time)   P\(side+1)   " + note, at: 0)
        if log.count > 120 { log.removeLast() }
    }
    mutating func series(_ spot: Int) {
        startSeries(Double(min(99,max(1,spot))))
    }
    private mutating func place(_ spot: Double) {
        ball = max(1,min(99,Int(spot)))
        spotFraction = spot-Double(ball)
    }
    private mutating func startSeries(_ spot: Double) {
        stage = .scrimmage; downs = 1
        place(spot)
        let target = min(100,spot+10)
        line = Int(target); lineFraction = target-Double(line)
    }
    mutating func spotBall(_ spot: Double) {
        // The goal-line repair applies to a downed ball, never a scored TD.
        let mark = spot >= 99.95 ? 99 : spot
        if mark <= 0 {
            score[1-side] += 2; record("SAFETY"); change(35,kickoff:true)
        } else if mark >= exactLine {
            stats[side].firstDowns += 1; startSeries(mark)
        } else if downs == 4 {
            record("TURNOVER ON DOWNS"); turnOver(at:mark)
        } else {
            place(mark); downs += 1
        }
    }
    private mutating func turnOver(at mark: Double) {
        let next = mark >= 100 ? 20 : min(99,100-mark)
        let overtime = ot
        change(max(1,Int(next)))
        if !overtime { startSeries(next) }
    }
    mutating func change(_ spot: Int, kickoff: Bool = false) {
        hashOffset = nil
        if ot {
            otHalf += 1
            if otHalf == 2 {
                if score[0] != score[1] { stage = .final; return }
                quarter += 1; otHalf = 0; timeouts = [1,1]
            } else { side = 1-side }
            series(75)
            if quarter >= 7 { stage = .two; ball = 97; line = 100 }
        } else {
            side = 1-side; series(spot)
            if kickoff { stage = .receive }
        }
    }
    mutating func finishClock() {
        guard clock <= 0 && !ot && !tryPlay && stage != .final else { return }
        if quarter == 4 && score[0] != score[1] { stage = .final; return }
        quarter += 1
        wind?.change(Int.random(in:0...4))
        clock = duration
        if quarter == 3 { timeouts = halfTimeouts; side = 1-first; series(25); stage = .receive }
        if quarter == 5 { side = first; series(75); timeouts = [1,1] }
    }
    mutating func runClock(_ seconds: Int) {
        if !ot && !tryPlay { clock = max(0,clock-seconds) }
    }
    mutating func touchdown() {
        score[side] += 6
        stage = quarter >= 6 ? .two : .conversion
        ball = 97; line = 100; downs = 1
        spotFraction = nil; lineFraction = nil
    }
    mutating func kick(good: Bool, simulatedYards: Int? = nil, seconds: Int = 4) {
        let pat = stage == .conversion
        let value = pat ? 1 : 3
        let distance = simulatedYards ?? (117-ball)
        record((pat ? "PAT" : "\(distance) YD FG") + (good ? " GOOD" : " MISSED"))
        runClock(seconds)
        if good {
            score[side] += value
            if pat { stats[side].extraPoints = (stats[side].extraPoints ?? 0)+1 }
            else { stats[side].fieldGoals = (stats[side].fieldGoals ?? 0)+1 }
        }
        change(good || pat ? 25 : max(20,100-ball),kickoff:good || pat)
        finishClock()
    }
    mutating func punt(_ yards: Int, seconds: Int = 6) {
        stats[side].punts = (stats[side].punts ?? 0)+1
        record("PUNT  \(yards) YD")
        runClock(seconds)
        // The commentary punt resets any signed spot past +49 to +25.
        // Only a live punt uses the twenty for a touchback.
        let next = 100-exactBall-Double(yards)
        let spot = next < 1 ? 25:next
        change(Int(spot))
        if !ot { startSeries(spot) }
        finishClock()
    }
    // The receiving team is already match.side. A simulated kickoff never
    // changes sides again, even when the clock expires during the return.
    mutating func simulateKickoff(kicker: [Int]? = nil, distance: Int = Int.random(in:45...70),
                                  seconds: Int = Int.random(in:3...5)) {
        guard stage == .receive else { return }
        let spot: Int
        if let ratings = kicker, ratings.count >= 2 {
            spot = 25-bound(ratings[0],1,10)-bound(ratings[1],1,10)
        } else {
            let field = distance-15
            spot = field > 40 ? 25:50-field
        }
        record("KICKOFF  TO THE " + String(spot))
        series(spot); runClock(seconds); finishClock()
    }

    // Commentary stages 7 → 8 → 7. Settle the spot once, before saving or
    // showing any UI. Advancing the cards never advances the clock or ball.
    mutating func kickoffCards(_ team: String, returnGain: Int?) -> [String] {
        guard stage == .scrimmage, !ot else { return [] }
        let first = possessionText(team)
        guard let roll = returnGain, exactBall < 40 else { return [first] }
        let yards = min(30,max(7,roll))
        record("KICK RETURN  " + String(yards) + " YD")
        startSeries(exactBall+Double(yards))
        return [first, yards > 10 ? "That's a good return":"It's a short return", possessionText(team)]
    }

    // A live timeout belongs to the current snap. Debit it on touch so
    // pausing or replaying a play cannot give it back or debit it twice.
    mutating func callTimeout(_ team: Int) -> Bool {
        guard stage == .scrimmage, !ot, clock > 0,
              timeouts.indices.contains(team), timeouts[team] > 0 else { return false }
        timeouts[team] -= 1
        record("TIMEOUT P" + String(team+1))
        return true
    }

    func canStopClock(after play: PassingDrill) -> Bool {
        guard stage == .scrimmage && !ot && !play.returning && !play.outOfBounds,
              let outcome = play.result, [.complete,.keeper,.sack,.recovered].contains(outcome) else { return false }
        let spot = exactBall+play.exactGain
        return spot > 0 && spot < 100 && (downs < 4 || spot >= exactLine) && clock > play.clockSeconds
    }
    // cpu-brain.js uses the original line of scrimmage and the time at
    // the whistle. The CPU has its own timeout count, even in solo games.
    func wantsTimeout(after play: PassingDrill) -> Bool {
        let remaining = clock-play.clockSeconds
        guard canStopClock(after:play), timeouts[side] > 0 else { return false }
        if quarter == 2 { return remaining <= 60 && exactBall > 20 }
        return quarter == 4 && remaining <= 120 && (0...8).contains(score[1-side]-score[side])
    }
    // Preview the clock without mutating the match. A timeout before the
    // next snap refunds the runoff. Skipping drops the untaken seconds.
    static func runoff(at seconds: Double) -> Int {
        min(5,Int(max(0,seconds)*4))
    }
    private mutating func resolveInterception(_ play: PassingDrill) {
        let defense = 1-side
        let note = play.pickSix ? (tryPlay ? "DEFENSIVE TWO":"PICK SIX"):
            (play.pickTouchback ? "INTERCEPTION  TOUCHBACK":(play.returnSafety ? "INTERCEPTION  SAFETY":"INTERCEPTION"))
        record(note+"  "+String(play.pickYards)+" YD")
        if tryPlay {
            if play.pickSix { score[defense] += 2 }
            if play.returnSafety { score[side] += 1 }
            change(25,kickoff:true); finishClock(); return
        }
        stats[side].attempts += 1
        stats[side].picks += 1
        credit(play)
        runClock(play.clockSeconds)
        if play.pickSix {
            side = defense; hashOffset = nil
            if ot { score[side] += 6; stage = .final }
            else { touchdown() }
        } else if play.returnSafety {
            score[side] += 2
            if ot { change(75) }
            else { side = defense; change(35,kickoff:true) }
        } else if ot {
            change(75)
        } else {
            // Preserve sub-yard marks, including returns inside the one.
            side = defense
            hashOffset = play.pickTouchback ? nil:min(60,max(-60,play.ballSpot.y-240))
            startSeries(play.pickTouchback ? 20:(PassingDrill.goal-play.ballSpot.x)/20)
        }
        finishClock()
    }
    mutating func resolve(_ play: PassingDrill, stopClock: Int? = nil, cpuOffense: Bool = false,
                          runoffSeconds: Int = 5, timeoutCalled: Bool = false) {
        guard let result = play.result else { return }
        if stage == .receive {
            guard play.returning else { return }
            let end = play.ballSpot.x
            let spot = Int(((end-300)/20).rounded())
            let note = result == .keeper ? "KICK RETURN":result.rawValue
            record(note + (result == .keeper || result == .touchdown ? "  \(play.returnYards) YD":""))
            runClock(max(1,(play.liveTicks+30)/60))
            if result == .touchback { series(25) }
            else if result == .kickOut { series(35) }
            else if result == .touchdown { touchdown() }
            else if end <= 300 {
                score[1-side] += 2; record("SAFETY"); change(35,kickoff:true)
            } else { series(spot) }
            finishClock(); return
        }
        guard !play.returning, stage != .final else { return }
        if cpuOffense && play.defender != nil {
            let key = historyKey
            var history = coverageHistory?[key] ?? CoverageHistory()
            history.record(play.scheme)
            if coverageHistory == nil { coverageHistory = [:] }
            coverageHistory?[key] = history
        }
        if result == .pick { resolveInterception(play); return }
        let y = play.gained
        let isTD = result == .touchdown
        let wasTry = tryPlay
        let index = side
        let note: String
        if isTD { note = wasTry ? "TWO POINTS":"TOUCHDOWN" }
        else if play.tookKnee { note = "QB KNEEL" }
        else { note = play.handoff && result == .keeper ? "RUSH":result.rawValue }
        record(note + (play.carrier != nil || result == .sack ? "  \(y) YD" : ""))
        if wasTry {
            if isTD { score[side] += 2 }
            change(25,kickoff:true); finishClock(); return
        }
        credit(play)
        let runoff = canStopClock(after:play)
        let timeout = stopClock ?? (cpuOffense && wantsTimeout(after:play) ? side:nil)
        runClock(play.clockSeconds)
        if result == .sack {
            stats[index].sacks += 1; stats[index].rush += y
            stats[index].sackYards = (stats[index].sackYards ?? 0)+y
        }
        else if play.handoff || play.carrier == -1 {
            stats[index].carries += 1; stats[index].rush += y
            if isTD { stats[index].rushingTD += 1 }
            if play.carrier == -1 {
                stats[index].qbRush += y
                stats[index].qbCarries = (stats[index].qbCarries ?? 0)+1
                if isTD { stats[index].qbTD += 1 }
            }
        } else {
            stats[index].attempts += 1
            if let i = play.carrier, i >= 0 {
                stats[index].completions += 1; stats[index].yards += y
                stats[index].receiving[i] += y; stats[index].catches[i] += 1
                if isTD { stats[index].touchdowns += 1; stats[index].scores[i] += 1 }
            }
        }
        if play.carrier != nil || result == .sack {
            hashOffset = min(60,max(-60,play.ballSpot.y-240))
        }
        let spot = exactBall+play.exactGain
        if result == .fumble { turnOver(at:spot) }
        else if isTD { touchdown() }
        else {
            if runoff && !timeoutCalled {
                let stopped = timeout.map { callTimeout($0) } ?? false
                if !stopped { runClock(max(0,min(5,runoffSeconds))) }
            }
            spotBall(spot)
        }
        finishClock()
    }

    // Fast play uses the same plays, goal lines and possession rules.
    mutating func simulateSnap(attack: Int, defense: Int) {
        if stage == .final { return }
        if stage == .receive { simulateKickoff(); return }
        if stage == .conversion { kick(good:Int.random(in:0..<100)<96); return }
        if let call = cpuKick {
            if call == .punt {
                punt(Int.random(in:40...60),seconds:Int.random(in:5...10))
            } else {
                let d = simulatedDistance
                let made = Self.madeFieldGoal(kick:Int.random(in:0...75),difficulty:Int.random(in:0...d))
                kick(good:made,simulatedYards:d,seconds:Int.random(in:4...5))
            }
            return
        }
        let context = situation
        let play = Playbook.choose(down:downs,need:distance,yard:ball)
        var p = PassingDrill(concept:play,strength:attack,live:true,extended:true,
                             yard:ball,contest:true,difficulty:2,scheme:context.coverage(),accuracy:attack,speed:attack,edge:attack-defense,
                             formation:Int.random(in:0..<10),flipped:Bool.random(),hash:hashOffset ?? 0,fraction:spotFraction ?? 0)
        p.startCPU(run:Double.random(in:0..<1) >= context.passChance,context:context)
        p.advance(32)
        resolve(p,cpuOffense:true)
    }
}

// Fixed ticks keep meter timing, the snap and the flight independent of display Hz.
// Positions are in the same right-facing, Y-up world as PassingDrill.
struct Wind: Codable {
    var speed: Int
    var direction: Int
    var frozen = false
    static func weather(_ condition: Int) -> Wind {
        let maxSpeed = condition == 2 ? 0 : (condition == 1 ? 9:5)
        return Wind(speed:Int.random(in:0...maxSpeed),direction:Int.random(in:0...7),frozen:condition == 2)
    }
    mutating func change(_ roll: Int) {
        guard !frozen else { return }
        switch roll {
        case 0: speed = min(9,speed+1)
        case 1: speed = max(0,speed-1)
        case 2: direction = (direction+1)%8
        case 3: direction = (direction+7)%8
        default: break
        }
    }
    func vector(left: Bool) -> Point {
        let v = Point(1,0).rotated(degrees:Double(direction)*45)
        return Point(left ? -v.x:v.x,v.y)
    }
}

struct SpecialTeams {
    enum Phase { case direction, power, snap, flight, returning, done }
    enum Outcome: String {
        case blocked = "BLOCKED!", good = "GOOD!", low = "TOO LOW!", short = "SHORT!", wide = "WIDE!", post = "DOINK!"
        case touchback = "TOUCHBACK", out = "OUT OF BOUNDS", tackled = "TACKLED", touchdown = "TOUCHDOWN!"
    }
    let punt: Bool, cpu: Bool, skill: Double, strength: Double, level: Double
    let line: Double, depth: Double, center: Double
    var phase: Phase
    var wind = Wind(speed:0,direction:0)
    var leftward = false
    var windForce = 0.0
    var outcome: Outcome?
    private(set) var liveTicks = 0
    var power = 20.0, aim = 0.0, flip = 1.0, age = 0, ticks = 0, selected = -1
    var ball = Point.zero, landing = Point.zero, manual = Point.zero
    var height = 1.0, vertical = 0.0, velocity = Point.zero
    var returner = Point.zero
    var kicker: Point { Point(line-depth,center) }
    // The direction guide is anchored to the punter. A field goal always
    // aims at the posts, including from the outside hashes.
    var targetOffset: Double { punt ? aim:aim+center-240 }
    let pat: Bool
    // Slots 0...10 kick, 11...21 receive. Keep identities through the
    // snap, kick, pursuit and return, including existing blocks.
    private(set) var unit = [Point]()
    private(set) var speed = [Point](repeating:.zero,count:22)
    private(set) var partner = [Int](repeating:-1,count:22)
    private(set) var down = [Int](repeating:0,count:22)
    private var strain = [Double](repeating:0,count:22)
    private var force = [Double](repeating:1,count:22)
    private var pace = [Double](repeating:0.099,count:22)
    private(set) var diving = Set<Int>()
    var coverage: [Point] { [unit[6],unit[7],unit[10]] }
    var protection: [Point] { Array(unit[1...5])+Array(unit[8...9]) }
    var pursuit: [Point] { [unit[0]]+protection }
    var rushers: [Point] { Array(unit[11...16]) }
    var jammers: [Point] { Array(unit[17...18]) }
    var safeties: [Point] { Array(unit[19...20]) }
    private var releasedAt: Int?
    var holdingPower = false
    // A result resets phase age to zero. The camera and leg animation
    // must keep their last position through the whistle.
    var launchTick: Int {
        // CPU punts take 260 ms to arrive, then 300–1500 ms in hand.
        // The 400 ms reach starts at 140 ms and always finishes first.
        guard punt && cpu else { return punt ? 39:14 }
        return 16+18+8*(10-Int(skill))
    }
    private var hangTicks = 0
    var flightAge: Int { liveTicks-(releasedAt ?? liveTicks) }
    private(set) var puntNotice: String?
    mutating func awaitPunt(_ team: String) {
        guard cpu && punt && phase == .snap && liveTicks == 0 else { return }
        puntNotice = team+" DECIDES TO PUNT"
    }
    var reaching: Bool { cpu && punt && phase == .snap && age >= 9 && age < 33 }
    var reachHeight: Double { reaching ? 12*sin(Double(age-9)*Double.pi/24):0 }
    private(set) var peelAt = [Int](repeating:0,count:6)
    static func peelSchedule(draw: () -> Double) -> [Int] {
        let odds = [0.12,0.085,0.055,0.055,0.085,0.12]
        var ticks = [Int](repeating:0,count:6), count = 0
        for i in odds.indices {
            if draw() < odds[i] {
                ticks[i] = Int(ceil((320+draw()*340)*0.06))
                count += 1
                if count == 2 { break }
            }
        }
        return ticks
    }
    var aimError = 0.0, crowdStrength = 0.0
    var guideLength: Double { punt ? 480:224 }
    var specialistSpeed = [2.97,2.97,2.56]
    private var returnSpeed = 2.5
    private var returnAcceleration = 0.091
    private(set) var carrier = Runner(.zero,facing:-1)
    private(set) var heading = Point(-1,0)
    private(set) var dive = 0, stutter = 0
    private var evade = 0, cutAt = -1
    private var sidestep = 2.1
    // Punt coordinates still face the kicker's goal. The return goes toward -x.
    mutating func steerReturn(_ delta: Point) {
        guard cpu, phase == .returning, delta.length >= SkillMove.deadZone else { return }
        heading = delta.unit
    }
    mutating func flickReturn(_ delta: Point, restore: Point) {
        guard cpu, phase == .returning, dive == 0, stutter == 0 else { return }
        heading = restore
        guard delta.length > 0 else { return }
        let v = carrier.velocity
        if abs(delta.y) > 0.85*abs(delta.x) {
            carrier.velocity = Point(v.x*0.1,delta.y < 0 ? -sidestep:sidestep)
            sidestep *= 0.925; cutAt = ticks; evade = 9
        } else if delta.x < 0 {
            dive = SkillMove.diveTicks
            carrier.velocity = Point(v.x*1.9,v.y*1.7)
        } else {
            stutter = SkillMove.stutterTicks
            carrier.velocity = Point(v.x*0.1,v.y)
        }
    }
    private mutating func runReturn() {
        if !cpu {
            let lane = Point(-1,0.22*sin(Double(age)/32)).unit
            returner = returner+lane*returnSpeed
            return
        }
        // punt.js assigns PR acceleration, then uses ordinary kickoff input.
        // Runner.chase applies the shared 0.75 lateral force and 0.94 drag.
        let brake = stutter > 0 || dive > 0 || cutAt == ticks-1
        let target = brake ? carrier.pos:carrier.pos+heading*100
        carrier.chase(target,acceleration:returnAcceleration)
        returner = carrier.pos
        sidestep = min(2.1,sidestep+0.003)
        if evade > 0 { evade -= 1 }
        if stutter > 0 { stutter -= 1 }
        if dive > 0 { dive -= 1 }
    }
    mutating func assignKickers(_ team: DepthChart,_ receiving: DepthChart) {
        let lineup: [Athlete?]
        if punt {
            lineup = team.puntUnit(receiving:false)+receiving.puntUnit(receiving:true)
        } else {
            let protection: [Athlete?] = [22,0,8,7,9,6,10,5,1,2,3].map { team.starters[$0] }
            lineup = protection+(11...21).map { receiving.starters[$0] }
        }
        for (i,player) in lineup.enumerated() {
            let traits = player?.traits ?? [5,5,5,5]
            force[i] = 0.73+0.052*Double(traits[1])
            pace[i] = 0.099*(0.78+0.044*Double(traits[2]))
        }
        guard punt else { return }
        for (i,slot) in [6,7,10].enumerated() {
            specialistSpeed[i] *= 0.78+0.044*Double(lineup[slot]?.traits[2] ?? 5)
        }
        let best = receiving.puntReturner?.traits[2] ?? 5
        returnSpeed = 2.5*(0.78+0.044*Double(best))
        returnAcceleration = 0.062+0.0058*Double(best)
    }
    var axis: Double { punt ? 800 : 2510-kicker.x }
    var limit: Double { punt ? 235+(10-skill)*8:100 }
    var yards: Int { Int(((ball.x-line)/20).rounded()) }
    var resultText: String { outcome?.rawValue ?? "" }
    var prompt: String {
        if cpu { return puntNotice ?? "" }
        switch phase {
        case .direction: return punt ? "SELECT PUNT DIRECTION":"SELECT DIRECTION"
        case .power: return punt ? "SELECT PUNT POWER":"SELECT POWER"
        default: return ""
        }
    }
    init(punt: Bool, yard: Int, skill: Int, strength: Int, difficulty: Int, cpu: Bool = false, hash: Double = 0, fraction: Double = 0, pat: Bool = false) {
        self.pat = pat; self.punt = punt; self.cpu = cpu
        self.skill = Double(bound(skill,1,10)); self.strength = Double(bound(strength,1,10))
        level = Double(bound(difficulty,0,3)+1)
        let x = pat ? 2240:Double(300+yard*20)+fraction*20
        let y = pat ? 240:240+max(-60,min(60,hash))
        center = y; line = x
        depth = punt ? max(40,min(280,x-125)):80
        phase = cpu ? .snap:.power
        if cpu { power = 55 }
        ball = Point(x,y); returner = Point(min(2485,x+840),y)
        if punt {
            let shield = max(10,min(140,depth-30))
            let back = max(shield+10,min(shield+50,depth-20))
            unit = [Point(x-depth,y)]
            unit += [52.0,26,0,-26,-52].map { Point(x-10,y+$0) }
            unit += [Point(x-12,355),Point(x-12,125),Point(x-shield,y+26),
                     Point(x-shield,y-26),Point(x-back,y+(y > 240 ? -26:26))]
            unit += [64.0,38,12,-12,-38,-64].map { Point(x+22,y+$0) }
            unit += [Point(x+20,355),Point(x+20,125),Point(x+150,y-50),Point(x+150,y+50),returner]
        } else {
            unit = [Point(x-120,y),Point(x-80,y+9),Point(x-10,y)]
            for offset in [8.0,18,28,38] {
                let gx = x-(offset == 38 ? 30:20)
                unit += [Point(gx,y+offset),Point(gx,y-offset)]
            }
            for offset in [6.0,12,18,30,48] {
                let rx = x+(offset == 12 ? 40:20)
                unit += [Point(rx,y+offset),Point(rx,y-offset)]
            }
            unit.append(Point(x+60,y-22))
        }
    }
    mutating func tap(_ field: Point = .zero) {
        if puntNotice != nil { puntNotice = nil; return }
        switch phase {
        case .power: phase = power < 15 ? .snap:.direction
        case .direction:
            phase = .snap
            if punt { selected = aim < 0 ? 0:1 }
        case .flight, .returning:
            guard punt && !cpu else { return }
            if let i = coverage.indices.min(by:{ (coverage[$0]-field).length < (coverage[$1]-field).length }),
               (coverage[i]-field).length < 38 { selected = i }
            return
        default: return
        }
        age = 0; flip = 1
    }
    private mutating func launch(_ scatter: Double) {
        releasedAt = liveTicks; phase = .flight; age = 0; height = 1; ball = kicker
        if punt && !cpu && selected < 0 { selected = 0 }
        if punt {
            let distance = 35+(strength-1)*20/9*power/55
            let x = min(2475,line+distance*20)
            let offset = aim/800*(x-kicker.x) + scatter*(10-skill)*11
            landing = Point(x,max(45,min(435,center-offset)))
            var z = 3.3, h = 1.0, unit = 0.0, drag = 1.0
            repeat {
                hangTicks += 1
                z -= 0.03; h += z; drag *= 0.9995; unit += drag
            } while h > 1
            velocity = (landing-kicker)*(1/unit); vertical = 3.3
        } else {
            let speed = (50+power)*(0.065+0.001235*strength)
            // Resolve CPU aim once per launch. Distinct from wind drift.
            if cpu { aimError = scatter*(10-skill)*7 }
            let heading = power < 15 ? Point(1,0).rotated(degrees:scatter*5) : Point(axis,-targetOffset-aimError).unit
            velocity = heading*speed; vertical = 0.4*speed
        }
    }
    private mutating func finish(_ value: Outcome) { phase = .done; outcome = value; age = 0 }
    static func atPosts(offset: Double,height: Double) -> Outcome {
        // Original posts span screen y = 270...336 and the crossbar is 60 high.
        let fraction = (offset+30)/66
        if !(0...1).contains(fraction) { return .wide }
        if height < 60 { return .low }
        if height < 140 && (fraction < 0.1 || fraction > 0.9) { return .post }
        return .good
    }
    mutating func tick(scatter: Double = 0) {
        guard puntNotice == nil && !holdingPower else { return }
        if phase == .snap && liveTicks == 0 && cpu && punt {
            peelAt = Self.peelSchedule { Double.random(in:0..<1) }
        }
        guard phase != .done else { return }
        if phase != .power { liveTicks += 1 }
        age += 1; ticks += 1
        switch phase {
        case .done: return
        case .direction:
            snapUnit()
            guard phase == .direction else { return }
            let rate = punt ? min(12,max(4.3,12.7-0.83*skill)):min(9,max(3,9-skill/3-(5+level)/5))
            aim += flip*rate*(punt ? 1:1+0.35*crowdStrength)
            if abs(aim) > limit {
                flip = -flip
                if punt || crowdStrength > 0 { aim = max(-limit,min(limit,aim)) }
            }
        case .power:
            power += flip > 0 ? 1.4-0.05*skill : -5
            if power >= 55 { power = 55; flip = -1 }
            if power <= 0 { power = 0; flip = 1 }
        case .snap:
            snapUnit()
            if phase == .snap && liveTicks >= launchTick { launch(scatter) }
        case .flight:
            let before = ball
            if !punt && flightAge <= 22 { moveUnit() }
            velocity = velocity*0.9995; vertical -= 0.03
            var step = velocity
            if !punt && wind.speed > 0 {
                // s_update_ball_movement applies drift after drag, without changing velocity.
                windForce = min(Double(wind.speed),windForce+0.008)
                step = step + wind.vector(left:leftward)*windForce
            }
            ball = ball+step; height += vertical
            if punt {
                moveUnit()
                returner = unit[21]
                // punt.js latches the first flight sample strictly outside the
                // sideline before testing the end zone. No kickoff OOB penalty.
                if abs(ball.y-240) > 168 {
                    ball = Point(ball.x.rounded(),ball.y.rounded())
                    velocity = .zero; vertical = 0
                    finish(.out)
                } else if height <= 1 {
                    height = 1; ball = landing
                    if ball.x >= 2300 { finish(.touchback) }
                    else {
                        returner = ball; unit[21] = ball; carrier = Runner(ball,facing:-1)
                        phase = .returning; age = 0
                    }
                }
            } else if height <= 1 { finish(.short) }
            else if ball.x >= 2500 {
                let crossing = before.y + (2500-before.x)/max(0.001,step.x)*step.y
                finish(Self.atPosts(offset:240-crossing,height:height))
            }
        case .returning:
            let landingDive = dive == 1
            runReturn(); ball = returner
            unit[21] = returner; moveUnit()
            if ball.x <= 300 { finish(.touchdown) }
            else if abs(ball.y-240) >= 168 { finish(.out) }
            else if landingDive || age >= 720 { finish(.tackled) }
            else if evade == 0 && dive == 0 && (!cpu || age > 7) {
                if (0..<11).contains(where:{ down[$0] == 0 && partner[$0] < 0 && (unit[$0]-ball).length <= 15 }) {
                    finish(.tackled)
                }
            }
        }
    }
    // punt.js movement roles. Six rush the protection, two jam the
    // gunners for 300 ms, then peel back. Safeties form the return wall.
    // The nearest threat must be strictly inside the block radius.
    static func blockTarget(from p: Point, threats: [Point], carrier: Point) -> (point:Point, slot:Int?) {
        var distance = 130.0, slot: Int?
        for i in threats.indices {
            let gap = (threats[i]-p).length
            if gap < distance { slot = i; distance = gap }
        }
        if let slot { return (threats[slot],slot) }
        return (carrier+Point(-70,p.y > carrier.y ? 30:-30),nil)
    }
    private func peel(_ i: Int) -> Point? {
        let p = rushers[i]
        guard peelAt[i] > 0, liveTicks >= peelAt[i], p.x-line < 210 else { return nil }
        return Point(min(2470,max(130,returner.x-130)),min(385,max(95,returner.y+(p.y > center ? 45:-45))))
    }
    private mutating func snapUnit() {
        let progress = min(1,Double(liveTicks)/(punt ? (cpu ? 15.6:24):10))
        ball.x = line-depth*progress
        height = cpu && punt ? 1+reachHeight:sin(progress * .pi)*14+1
        if !punt { unit[0].x = min(kicker.x-16,unit[0].x+1.72) }
        moveUnit()
        guard progress >= 1 else { return }
        for i in 11..<(punt ? 17:22) where down[i] == 0 && partner[i] < 0 {
            let gap = unit[i]-kicker
            if gap.length < 30 && abs(gap.y) < 8 && speed[i].x < -0.05 {
                diving.insert(i)
            }
            if gap.length < 14 {
                ball = kicker
                finish(.blocked)
                return
            }
        }
    }

    private mutating func moveUnit() {
        let snapped = releasedAt == nil
        let last = punt ? 21:22
        // The returner is excluded from contact assignments. Track the
        // landing point independently, so he never teleports at the catch.
        if punt && phase == .flight {
            let left = Double(max(1,hangTicks-flightAge+1))
            let delta = landing-unit[21]
            let stride = max(delta.length/left,min(returnSpeed*0.76,delta.length*0.08))
            speed[21] = delta.unit*min(stride,delta.length)
            unit[21] = unit[21]+speed[21]
        }
        let positions = unit
        for i in 0..<last {
            if down[i] > 0 {
                down[i] -= 1; speed[i] = .zero
                continue
            }
            if partner[i] >= 0 { continue }
            var target = positions[i], effort = 1.0, acceleration = pace[i]
            let p = positions[i]
            if !punt {
                if i < 2 { continue }
                if i < 11 {
                    var cost = Double.infinity
                    for r in 11..<22 where down[r] == 0 && partner[r] < 0 {
                        let delta = positions[r]-p
                        let score = delta.length+abs(delta.y)*0.18
                        if (-25...130).contains(delta.x), abs(delta.y) <= 78, delta.length <= 138, score < cost {
                            cost = score; target = positions[r]-Point(14,0)
                        }
                    }
                    effort = 0.624; acceleration = 0.055
                } else {
                    target = kicker; effort = 1.1
                    if !pat && p.x > line-35 {
                        var best = Double.infinity
                        for g in 2..<11 where down[g] == 0 && abs(positions[g].x-line) < 85 {
                            let dy = abs(positions[g].y-p.y)
                            if dy < best {
                                best = dy; target = positions[g]-Point(18,0)
                            }
                        }
                        let d = (target-p).length
                        effort = d < 7 ? 0:min(1.06,max(0.22,d/36))
                    }
                    if diving.contains(i) { target = kicker; effort = 1.8 }
                }
            } else if i < 11 {
                let gun = i == 6 || i == 7
                let choice = i == 10 ? 2:i-6
                if gun || i == 10 { acceleration = specialistSpeed[choice]*0.043 }
                if snapped {
                    if i == 0 { continue }
                    if gun { target = returner; effort = 1.15 }
                    else {
                        var best = i <= 5 ? 54.0:90.0
                        for j in 11..<21 where down[j] == 0 {
                            let gap = (positions[j]-p).length
                            if gap < best { best = gap; target = positions[j] }
                        }
                        effort = i <= 5 ? 0.4:0.7
                    }
                } else if (gun || i == 10) && selected == choice && manual.length > 0.1 {
                    target = p+manual; effort = 1.25
                } else if phase == .flight {
                    target = Point(landing.x-p.x < 20 ? p.x+400:landing.x,i == 0 ? landing.y:p.y)
                } else { target = returner }
            } else if i <= 16, let lane = peel(i-11) {
                target = lane; effort = 1.06
            } else if i >= 19 && phase != .returning {
                target = returner+Point(-85,i == 19 ? -40:40); effort = 0.97
            } else if snapped {
                if i <= 16 { target = kicker; effort = 1.10 }
                else {
                    let gun = positions[i-11]
                    target = liveTicks <= 18 ? gun:Point(returner.x+110,gun.y)
                    effort = liveTicks <= 18 ? 0.85:1.06
                }
            } else {
                let threats = (0..<11).compactMap { down[$0] == 0 && partner[$0] < 0 ? positions[$0]:nil }
                let block = Self.blockTarget(from:p,threats:threats,carrier:returner)
                target = block.point
                effort = (target-p).length < 12 ? 0:(block.slot == nil ? 1:0.95)
            }
            let heading = (target-p).unit
            let pushForce: Double = acceleration * effort
            let impulse = Point(heading.x*pushForce,heading.y*0.75*pushForce)
            speed[i] = (speed[i]+impulse)*0.94
            let step = p+speed[i]
            unit[i] = Point(max(115,min(2485,step.x)),max(72,min(408,step.y)))
        }
        // Latch one opponent per blocker. A connected pair cannot tackle,
        // and a shed block leaves a player down before he can re-engage.
        for i in (punt ? 0:2)..<11 where down[i] == 0 {
            if punt && i == 0 && snapped { continue }
            if partner[i] < 0 {
                var nearest = punt ? 10.0:13.0, mark = -1
                for j in 11..<last where down[j] == 0 && partner[j] < 0 && !diving.contains(j) {
                    let d = (unit[i]-unit[j]).length
                    if d < nearest { nearest = d; mark = j }
                }
                guard mark >= 0 else { continue }
                partner[i] = mark; partner[mark] = i
                speed[i] = .zero; speed[mark] = .zero
            }
            let j = partner[i]
            let lineGuard = i >= 1 && i <= 5
            let shield = i >= 8
            let limit = punt ? (lineGuard ? 35.0:shield ? 55:100):62
            let hit = punt ? (lineGuard ? 0.05625:shield ? 0.5:1.0):0.36
            let push = punt ? (level == 4 ? 0.23:0.15)*(1+(level-1)/12):0.55
            strain[i] += 3*force[j]*push
            strain[j] += 3*force[i]*hit
            let lost = strain[i] >= limit*force[i]
            let won = strain[j] >= 100*force[j]
            if lost || won || (unit[i]-unit[j]).length > 20 {
                if lost { down[i] = 52; strain[i] = 0 }
                if won { down[j] = 52; strain[j] = 0 }
                partner[i] = -1; partner[j] = -1
            }
        }
    }

}

extension Match {
    mutating func resolveKick(_ k: SpecialTeams) {
        guard let result = k.outcome, stage == .scrimmage || stage == .conversion else { return }
        if !k.punt { kick(good:result == .good); return }
        stats[side].punts = (stats[side].punts ?? 0)+1
        record("PUNT  \(k.yards) NET YD  " + k.resultText)
        runClock(max(4,k.liveTicks/60))
        // The next series is measured from the receiving goal. Keep the
        // fractional mark for the line to gain and the receiving hash.
        let mark = result == .touchback ? 20.0:min(99,max(1,(2300-k.ball.x)/20))
        change(Int(mark))
        if !ot && result != .touchdown { startSeries(mark) }
        if result == .touchdown { touchdown() }
        finishClock()
        if !ot && stage == .scrimmage && result != .touchback {
            hashOffset = min(60,max(-60,k.ball.y-240))
        }
    }
}

// stadium-pulse.js, default (Realism off) rules. The display continues to
// settle after a snap. Aim and receiving penalties stay fixed until the next one.
struct StadiumPulse: Codable {
    let capacity: Double
    private(set) var mood: Double
    private(set) var surge = 0.0, hush = 0.0, alpha = 0.0, strength = 0.0
    private(set) var saved = 0.0, wobble = 0.0, surgeFactor = 1.0
    private(set) var pressure = false, setup = false, pending = false
    private(set) var buzzed = false, buzz = false, linedUp = 0.0
    private(set) var drive = 0.0, build = 0.0, cheer = 0.0
    private var hold = 0.0, heldDrive = 0.0, tier = 0
    private var shakeTime = 0.0, amplitude = 0.0, wasReady = false
    private var kickDelay = 0.0, missedBy = -1
    private var started = false
    init(level: Int, rank: Int = 0) {
        let bonus: Double
        switch rank {
        case 1...5: bonus = 3
        case 6...10: bonus = 2.5
        case 11...15: bonus = 2
        case 16...25: bonus = 1.5
        default: bonus = 0
        }
        capacity = min(100,max(25,12.5*(Double(level > 0 ? level:4)+bonus)))
        mood = capacity/2
    }

    // rb_nil_initialize_prestige matches longer school names first.
    private static let prestige: [String:Int] = [
        "ohio state":99, "alabama":98, "georgia":98, "notre dame":96,
        "michigan":96, "texas":96, "oklahoma":94, "penn state":94,
        "southern california":93, "usc":93, "lsu":93, "clemson":94,
        "oregon":92, "florida state":91, "florida":89, "auburn":88,
        "tennessee":92, "texas a m":91, "nebraska":88, "wisconsin":85,
        "miami":89, "washington":88, "ole miss":85, "mississippi state":70,
        "south carolina":79, "south carolina state":69, "kentucky":73, "missouri":79,
        "arkansas":76, "vanderbilt":63, "ucla":83, "michigan state":78,
        "iowa":82, "minnesota":73, "northwestern":73, "illinois":74,
        "indiana":82, "purdue":69, "maryland":74, "rutgers":67,
        "arizona state":81, "arizona":73, "utah":85, "byu":84,
        "colorado":76, "baylor":78, "tcu":80, "texas tech":82,
        "oklahoma state":80, "kansas state":84, "kansas":70, "iowa state":80,
        "west virginia":78, "cincinnati":77, "ucf":77, "houston":75,
        "pittsburgh":80, "virginia tech":84, "virginia":68, "north carolina state":78,
        "north carolina":79, "duke":72, "wake forest":70, "georgia tech":78,
        "louisville":81, "syracuse":73, "boston college":70, "smu":82,
        "california":72, "stanford":77, "memphis":84, "tulane":82,
        "boise state":90, "fresno state":77, "san diego state":76, "unlv":77,
        "washington state":78, "oregon state":76, "appalachian state":75, "james madison":83,
        "liberty":79, "coastal carolina":74, "south florida":74, "florida atlantic":67,
        "florida international":65, "north dakota state":92, "south dakota state":91, "montana state":89,
        "montana":88, "south dakota":84, "delaware":79, "villanova":82,
        "sacramento state":81, "uc davis":83, "youngstown state":78, "jackson state":78,
        "florida a m":77, "alabama state":69, "alabama a m":63, "georgia southern":72,
        "georgia state":65, "texas state":74, "texas southern":64, "tennessee state":67,
        "tennessee tech":62, "missouri state":66, "southern mississippi":69,
    ]
    private static func baseline(_ team: School) -> Int {
        let words = team.name.lowercased().split { !$0.isLetter && !$0.isNumber }
        for count in (1...max(1,words.count)).reversed() {
            if let value = prestige[words.prefix(count).joined(separator:" ")] { return value }
        }
        let base: Int
        switch team.conference {
        case "SEC","B1G": base = 78
        case "ACC","B12": base = 72
        case "AAC","P12": base = 67
        case "IVY","PFL": base = 55
        default: base = team.level == "FBS" ? 59:60
        }
        let academy = ["Army","Navy","Air Force"].contains(team.name)
        return bound((academy ? 55:base)+team.offense+team.defense-10,20,100)
    }
    // Exhibition has no saved poll. Use the supplied starting points and
    // conference bonuses without the random +/-2 or career reputation.
    private static func startingPoll(_ level: String) -> [Int] {
        func points(_ school: School) -> Int {
            let sum = school.offense+school.defense
            let base = sum > 16 ? 65+sum:sum*5
            switch school.conference {
            case "SEC": return base+20
            case "B12","B1G","ACC": return base+13
            case "MVFC": return base+19
            case "BSKY": return base+17
            default: return base+(school.id == 99 ? 12:0)
            }
        }
        return Campus.colleges.filter { $0.level == level }.sorted {
            let a = points($0), b = points($1)
            return a == b ? $0.id < $1.id:a > b
        }.prefix(25).map { $0.id }
    }
    static func stadium(home: School, away: School, season: Program?) -> Self {
        func major(_ team: School) -> Bool {
            ["SEC","ACC","Big Ten","Big 12","B1G","B12"].contains(team.conference) || team.name == "Notre Dame"
        }
        if home.nfl { return Self(level:bound(home.power,1,8)) }
        let ranks = season?.rankings ?? startingPoll(home.level)
        let rank = (ranks.firstIndex(of:home.id) ?? 99)+1
        let visitor = (ranks.firstIndex(of:away.id) ?? 99)+1
        let fcs = home.level == "FCS"
        var low = major(home) ? 2:1, high = fcs ? 3:(major(home) ? 8:5)
        if fcs != (away.level == "FCS") || (!fcs && major(home) != major(away)) { low = 1; high = 2 }
        else if home.name == "Nebraska" { return Self(level:8) }
        else if ["UCLA","Miami","Miami (FL)"].contains(home.name) { low = 1; high = 4 }
        let prestige = baseline(home)
        var score = Double(low)+Double(high-low)*min(1,max(0,Double(prestige-35)/65))
        if let season {
            if season.school == home.id {
                score -= min(2,max(0,Double(55-season.fans)/35))*1.45
                score += min(1,max(0,Double(season.fans-80)/20))*0.35
            }
            let wins = season.wins[home.id,default:0], games = wins+season.losses[home.id,default:0]
            if games >= 4 { score += (Double(wins)/Double(games)-0.5)*1.15 }
        }
        if min(rank,visitor) <= 25 { score += max(rank,visitor) <= 25 ? 1.35:0.8 }
        let teams = Double(home.id)*12.9898+Double(away.id)*78.233
        let date = Double(season?.week ?? 0)*37.719+Double(season?.year ?? 1)*3.117
        let seed = abs(sin(teams+date))*43758.5453
        score += (seed-floor(seed)-0.5)*0.55
        return Self(level:bound(Int(score.rounded()),low,high),rank:season == nil ? 0:rank)
    }
    static func calm(skill: Double, age: Double, attitude: Double) -> Double {
        let q = 0.5*unit((skill-1)/9)+0.3*unit((age-18)/4)+0.2*unit(attitude/20)
        return max(0,q-0.4)
    }
    private static func unit(_ v: Double) -> Double { min(1,max(0,v)) }
    var shown: Double { min(capacity,mood+surge*0.30*capacity*surgeFactor)*(1-0.65*hush) }
    var noise: Double { Self.unit((shown-50)/50) }
    var caption: String { setup && pressure && shown > 60.000000001 ? "LOUD":"CROWD" }
    var fill: Int { shown <= 1 ? 0:max(1,Int((54*shown/100).rounded())) }
    var track: Int { Int((54*capacity/100).rounded()) }
    var color: Int { shown < 45 ? 0x4aa2d8:(shown < 75 ? 0xe08f2a:0xc82e2e) }
    var bed: Double { ((0.2+0.5*pow(shown/100,2))*50).rounded()/50 }
    var rumble: Double { setup && pressure && shown >= 75 ? 0.6:0 }
    var shake: Double { shakeTime > 0 ? amplitude*shakeTime/0.38:0 }
    mutating func add(_ delta: Double, erupt: Bool = false) {
        mood = min(capacity,max(0,mood+delta))
        if erupt && shown >= 60 {
            shakeTime = 0.38; amplitude = 1.5+2*shown/100
        }
    }
    mutating func sack(away: Bool) {
        pending = away
        add(away ? 14:-3,erupt:away)
        if away { cheer = max(0.4,noise) }
    }
    mutating func gain(_ yards: Double, away: Bool) {
        let next = yards >= 35 ? 2:(yards >= 15 ? 1:0)
        if next > tier {
            tier = next
            if !away { add(tier == 2 ? 10:6,erupt:true) }
            cheer = (away ? 0.45:1)*(tier == 2 ? 1:0.8)
        }
    }
    mutating func change(from old: Match, to new: Match, kick: Bool = false, homeSide: Int = 1) {
        let awaySide = 1-homeSide
        let home = new.score[homeSide]-old.score[homeSide], away = new.score[awaySide]-old.score[awaySide]
        if old.side != new.side { pending = false }
        if home > 0 { add(home >= 6 ? 30:(home >= 3 ? 14:8),erupt:true) }
        if away > 0 { add(away >= 6 ? -22:-10) }
        if kick && !old.tryPlay {
            if home == 3 && capacity >= 50 {
                shakeTime = 0.7; amplitude = 1.5+2.5*capacity/100
            } else if home == 0 && away == 0 {
                missedBy = old.side == homeSide ? 1:0; kickDelay = 3.5
            }
        }
        guard home == 0 && away == 0 && !kick && old.stage == .scrimmage else { return }
        if old.side != new.side {
            let takeaway = old.downs < 4
            add(new.side == homeSide ? (takeaway ? 25:8):(takeaway ? -14:-3),erupt:new.side == homeSide && takeaway)
        } else {
            if new.side == awaySide && new.exactBall-old.exactBall >= 20 { add(-18); surge = 0 }
            if old.downs == 3 && new.downs == 4 && new.side == awaySide { add(14,erupt:true) }
            if new.downs == 1 && old.downs > 1 { add(new.side == homeSide ? 3:(old.downs >= 3 ? -12:-4)) }
        }
    }
    mutating func tick(_ seconds: Double, away: Bool, down: Int, ready: Bool, calm: Double = 0,
                       quarter: Int = 1, margin: Int = 0, kicking: Bool = false, goal: Bool = false) {
        let dt = min(1,max(0,seconds)), frame = started ? min(0.1,dt):0
        started = true; buzz = false; cheer = 0
        shakeTime = max(0,shakeTime-dt)
        let gap = abs(margin)
        let rest = gap >= 21 ? 0.5:gap >= 14 ? 0.7:gap <= 7 && quarter >= 4 ? 1.3:gap <= 7 && quarter == 3 ? 1.15:1
        surgeFactor = rest == 1.3 ? 1.25:rest
        mood += (capacity*0.5*rest-mood)*dt*0.03
        hush = Self.unit(hush+(!away && !kicking ? dt:-dt)/1.5)
        pressure = away && (down >= 3 || pending)
        setup = ready || goal
        if ready && !wasReady { linedUp = 0; tier = 0; strength = 0 }
        if !ready && wasReady {
            saved = away ? shown:0
            strength = Self.unit((saved-50)/50)*(kicking ? 1:1-Self.unit(calm))
            if pressure && !kicking { hold = 5; heldDrive = drive }
            buzzed = false; pending = false
        }
        wasReady = ready
        let target = !away ? 0.0:goal ? 1:ready && !kicking ? (pressure ? 1:0.3):0
        surge = min(surge+0.5*dt,max(target,surge-0.8*dt))
        if missedBy >= 0 {
            kickDelay -= dt
            if kickDelay < 0 {
                add(missedBy == 1 ? -8:18)
                if missedBy == 0 && capacity >= 50 { shakeTime = 0.6; amplitude = 1.5+2.5*capacity/100 }
                missedBy = -1
            }
        }
        let visible = away && (!kicking || goal) && (ready ? shown:saved) > 60.000000001
        alpha = Self.unit(alpha+(visible ? frame:-frame)/0.25)
        wobble += ((pressure && ready && !kicking ? noise*(1-calm):0)-wobble)*min(1,frame*4)
        if ready { linedUp += dt }
        hold = max(0,hold-dt)
        drive = target == 1 && noise > 0.15 ? 0.35+0.65*noise:heldDrive*pow(min(1,hold/3),1.6)
        if ready { build = target == 1 ? min(1,linedUp/8):0 }
        if ready && target == 1 && noise > 0.5 && !buzzed { buzz = true; buzzed = true }
    }
}

// MARK: - Local diagnostics
// Shared by the release app and the standalone offline tests. Producers pass
// only numeric values, booleans, enum cases and compile-time labels. Never pass
// display names, save contents, user-entered text, paths or error descriptions.
final class GameDiagnostics: @unchecked Sendable {
    static let shared = GameDiagnostics(directory:FileManager.default
        .urls(for:.applicationSupportDirectory,in:.userDomainMask)[0]
        .appendingPathComponent("Diagnostics",isDirectory:true))
    static let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "test"
    static let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "local"
    static func number(_ n: Double) -> String { String(format:"%.3f",n) }

    private let queue = DispatchQueue(label:"NativePass.diagnostics",qos:.utility)
    private let directory: URL
    private let limit: Int
    private let start = ProcessInfo.processInfo.systemUptime
    private let utc: ISO8601DateFormatter
    // All mutable state, including file access, is confined to queue.
    private var sequence = 0, plays = 0, errors = 0, slowFrames = 0
    private var bytes = 0, writeFailures = 0, fallback = Data()
    private var handle: FileHandle?
    private var context = ""
    private var lastResult = ""
    private var session = ""

    init(directory: URL, bytesPerFile: Int = 512 * 1024) {
        self.directory = directory
        limit = max(2048,bytesPerFile)
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime,.withFractionalSeconds]
        utc = f
        session = f.string(from:Date())
        event("SESSION","version=\(Self.version) build=\(Self.build)")
    }

    func event(_ tag: StaticString, _ fields: String = "") {
        let date = Date(), uptime = ProcessInfo.processInfo.systemUptime
        queue.async {
            let name = String(describing:tag)
            let value = String(fields.prefix(1024)).components(separatedBy:.newlines).joined(separator:" ")
            if name == "DEVICE" { self.context = value }
            if name == "PLAY" { self.plays += 1 }
            if name == "ERROR" { self.errors += 1 }
            if name == "FRAME_GAP" { self.slowFrames += 1 }
            if name == "RESOLVE" || name == "FINAL" { self.lastResult = value }
            self.sequence += 1
            let prefix = "\(self.utc.string(from:date)) +\(Self.number(uptime-self.start)) #\(self.sequence) p\(self.plays)"
            let data = Data("\(prefix) \(name) \(value)\n".utf8)
            do {
                if self.writeFailures > 0 {
                    self.remember(data)
                    return
                }
                try self.append(data)
            } catch {
                self.writeFailures += 1
                self.closeFile()
                self.remember(data)
            }
        }
    }

    func failure(_ operation: StaticString, _ error: Error) {
        event("ERROR","operation=\(operation) code=\((error as NSError).code)")
    }

    private func file(_ i: Int) -> URL { directory.appendingPathComponent("events-\(i).log") }
    private func closeFile() {
        try? handle?.close()
        handle = nil
    }
    private func remember(_ data: Data) {
        fallback.append(data)
        if fallback.count > limit {
            fallback = Data(fallback.suffix(limit).drop(while:{ $0 != 10 }).dropFirst())
        }
    }
    private func append(_ data: Data) throws {
        let fm = FileManager.default
        if handle == nil {
            var folder = directory
            try fm.createDirectory(at:folder,withIntermediateDirectories:true)
            #if os(iOS)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try folder.setResourceValues(values)
            #endif
            if fm.fileExists(atPath:file(0).path) {
                let out = try FileHandle(forWritingTo:file(0))
                bytes = Int(try out.seekToEnd())
                handle = out
                // Isolate any partial final record left by an interrupted write.
                if bytes > 0 && bytes < limit {
                    try out.write(contentsOf:Data([10]))
                    bytes += 1
                }
            }
        }
        if bytes + data.count > limit {
            closeFile()
            if fm.fileExists(atPath:file(2).path) { try fm.removeItem(at:file(2)) }
            for i in [1,0] where fm.fileExists(atPath:file(i).path) {
                try fm.moveItem(at:file(i),to:file(i+1))
            }
            bytes = 0
        }
        if handle == nil {
            try Data().write(to:file(0),options:.withoutOverwriting)
            handle = try FileHandle(forWritingTo:file(0))
        }
        try handle?.write(contentsOf:data)
        bytes += data.count
    }

    func flush() {
        queue.sync {
            do { try handle?.synchronize() }
            catch { writeFailures += 1; closeFile() }
        }
    }

    func summary() -> (events:Int, plays:Int, errors:Int, slow:Int, memoryOnly:Bool) {
        queue.sync { (sequence,plays,errors,slowFrames,writeFailures > 0) }
    }
    func clear() throws {
        try queue.sync {
            closeFile()
            for i in 0...2 where FileManager.default.fileExists(atPath:file(i).path) {
                try FileManager.default.removeItem(at:file(i))
            }
            bytes = 0; fallback = Data(); writeFailures = 0
            sequence = 0; plays = 0; errors = 0; slowFrames = 0; lastResult = ""
            session = utc.string(from:Date())
        }
        event("SESSION","version=\(Self.version) build=\(Self.build) cleared=true")
    }

    // Snapshot after all earlier appends. Called from the menu, never during a frame.
    func export(to folder: URL) throws -> URL {
        try queue.sync {
            let now = Date()
            let report = """
            Heisman 27 debug log v1 | \(Self.version) (\(Self.build)) | \(utc.string(from:now))
            Current session since \(session) | events=\(sequence) plays=\(plays) errors=\(errors) gapsOver50ms=\(slowFrames)
            \(context)
            Last resolved state | \(lastResult.isEmpty ? "none this session":lastResult)
            Disk failures=\(writeFailures) | retained log follows oldest first, possibly starting mid-play.
            UTC | +seconds since launch | #event | p=field sequence | event | key=value
            SESSION resets counters. Field coordinates are attack-relative, 20 units/yard along x.
            tick=60 Hz simulation | score and timeouts in team order | clock in seconds | slot -9=none, -1=QB.
            Search for ERROR, FRAME_GAP, INPUT, STATE, CONTACT, PULSE, KICK, TIMEOUT, RESOLVE or FINAL.

            """
            var data = Data(report.utf8)
            for i in [2,1,0] where FileManager.default.fileExists(atPath:file(i).path) {
                data.append(try Data(contentsOf:file(i)))
                if data.last != 10 { data.append(10) }
            }
            data.append(fallback)
            try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
            let stamp = utc.string(from:now).replacingOccurrences(of:":",with:"-")
            let url = folder.appendingPathComponent("Heisman-27-Debug-\(stamp).txt")
            try data.write(to:url,options:.atomic)
            return url
        }
    }
}

extension Point {
    var debugPair: String { "\(GameDiagnostics.number(x)),\(GameDiagnostics.number(y))" }
}

extension Match {
    var diagnosticState: String {
        "stage=\(stage.rawValue) q=\(quarter) clock=\(clock) side=\(side) score=\(score[0])-\(score[1]) " +
        "down=\(downs) need=\(distance) yard=\(GameDiagnostics.number(exactBall)) hash=\(GameDiagnostics.number(hashOffset ?? 0)) " +
        "timeouts=\(timeouts[0]),\(timeouts[1]) otHalf=\(otHalf)"
    }
}

extension PassingDrill {
    var diagnosticState: String {
        let ball = ballSpot
        var info = "tick=\(ticks) phase=\(phase) ball=\(ball.debugPair) qb=\(qb.pos.debugPair) " +
            "carrier=\(carrier ?? -9) selected=\(defender ?? -9) pick=\(interceptor ?? -9) " +
            "tips=\(deflections.count) crowd=\(GameDiagnostics.number(crowdStrength))"
        if let i = defender, coverage.indices.contains(i) { info += " userPos=\(coverage[i].pos.debugPair)" }
        if interceptor == nil, let i = coverage.indices.min(by:{ (coverage[$0].pos-ball).length < (coverage[$1].pos-ball).length }) {
            info += " nearest=\(i) gap=\(GameDiagnostics.number((coverage[i].pos-ball).length))"
        }
        if let f = flight, phase == .inFlight {
            info += " z=\(GameDiagnostics.number(f.height)) heading=\(f.heading.debugPair) speed=\(GameDiagnostics.number(f.speed))"
        }
        if phase == .running { info += " drive=\(drive.debugPair) dive=\(diving) truck=\(truck) stutter=\(stutter)" }
        if let result {
            info += " result=\(result) gain=\(GameDiagnostics.number(exactGain)) tackler=\(tackler ?? -9)"
            info += " returnTackler=\(returnTackler ?? -9) pickSix=\(pickSix) crowdDrop=\(crowdDrop)"
        }
        return info
    }
}
