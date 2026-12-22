import AVFoundation

// Stream long music tracks. For short cues, map each bank once and give the
// player just the requested M4A. The archive search index stays out of the app.
final class CollegeAudio: NSObject, AVAudioPlayerDelegate {
    enum Scene { case title, menu, exhibition, postgame, nfl, nflPostgame, other }
    private struct Sample: Decodable {
        let bank: String
        let offset, length: Int
    }
    private struct Catalog: Decodable {
        let groups: [String:[String]]
        let samples: [String:Sample]
    }
    // Each league owns its entire namespace. Missing pro cues never fall
    // through to a school, a college announcer, or the menu playlist.
    private var pro: Bool { scene == .nfl || scene == .nflPostgame }
    private var game: Bool { scene == .exhibition || scene == .nfl }
    private var root: URL? { Bundle.main.resourceURL?.appendingPathComponent(pro ? "NFLAudio":"CollegeAudio") }
    private static let collegeCatalog = load("CollegeAudio")
    private static let nflCatalog = load("NFLAudio")
    private var catalog: Catalog { pro ? Self.nflCatalog:Self.collegeCatalog }
    static func preloadCatalog(nfl: Bool) {
        DispatchQueue.global(qos:.userInitiated).async {
            _ = nfl ? nflCatalog:collegeCatalog
        }
    }
    private static func load(_ folder: String) -> Catalog {
        if let url = Bundle.main.resourceURL?.appendingPathComponent(folder).appendingPathComponent("catalog.json"),
           let data = try? Data(contentsOf:url),
           let result = try? JSONDecoder().decode(Catalog.self,from:data) { return result }
        return Catalog(groups:[:],samples:[:])
    }
    private var banks = [String:Data]()
    private var remaining = [String:[String]](), last = [String:String]()
    private var otherRemaining = [String:[String]](), otherLast = [String:String]()
    private var music: AVAudioPlayer?
    private var bed: AVAudioPlayer?, swell: AVAudioPlayer?
    private var voice: AVAudioPlayer?, band: AVAudioPlayer?, pa: AVAudioPlayer?
    private var climate: AVAudioPlayer?
    private var pending = [String](), paParts = [String]()
    private var priority = 0
    private var recent = [String:TimeInterval]()
    private var weatherKey: String?
    private var generation = 0
    private var canSpeak: Bool { live || ((scene == .postgame || scene == .nflPostgame) && audible) }
    private var effects = [String:AVAudioPlayer]()
    private static let warmup = DispatchQueue(label:"NativePass.effects",qos:.utility)
    private final class EffectPool {
        let sounds = NSCache<NSString,AVAudioPlayer>()
        init() { sounds.countLimit = 40 }
    }
    private var pool = EffectPool()
    private var field = false, audible = false
    private(set) var scene = Scene.other
    var live: Bool { audible && field && game }
    var hasBed: Bool { bed != nil }

    private static func bytes(_ sample: Sample, root: URL?, banks: inout [String:Data]) -> Data? {
        if banks[sample.bank] == nil, let file = root?.appendingPathComponent(sample.bank+".bank") {
            banks[sample.bank] = try? Data(contentsOf:file,options:.mappedIfSafe)
        }
        guard let data = banks[sample.bank], sample.offset >= 0, sample.length > 0,
              sample.offset <= data.count-sample.length else { return nil }
        return data.subdata(in:sample.offset..<(sample.offset+sample.length))
    }
    private func player(_ id: String) -> AVAudioPlayer? {
        if let sample = catalog.samples[id] {
            guard let data = Self.bytes(sample,root:root,banks:&banks) else { return nil }
            return try? AVAudioPlayer(data:data,fileTypeHint:AVFileType.m4a.rawValue)
        }
        guard let url = root?.appendingPathComponent(id+".m4a") else { return nil }
        return try? AVAudioPlayer(contentsOf:url)
    }
    // Reuse only short effects. A clip used on a different channel must
    // still be able to overlap. Music, speech and loops keep their players.
    private func player(_ id: String, channel: String?) -> AVAudioPlayer? {
        guard let channel else { return player(id) }
        let key = (channel+"|"+id) as NSString
        if let sound = pool.sounds.object(forKey:key) { return sound }
        guard let sound = player(id) else { return nil }
        pool.sounds.setObject(sound,forKey:key)
        return sound
    }
    // Open the current weather's footsteps during setup. Don't draw from
    // the shuffle bags or start an audio session on the worker. A new pool
    // invalidates pending work on mute, exit or a league change.
    private func warmSteps() {
        guard audible, let root else { return }
        let cue = pro && weather != 0 ? "steps."+String(weather):"steps"
        let ids = catalog.groups[cue] ?? catalog.groups["steps"] ?? []
        let clips = ids.compactMap { id in catalog.samples[id].map { ("steps|"+id,$0) } }
        Self.warmup.async { [weak pool] in
            var banks = [String:Data]()
            for (key,sample) in clips {
                guard pool != nil else { return }
                guard let data = Self.bytes(sample,root:root,banks:&banks),
                      let sound = try? AVAudioPlayer(data:data,fileTypeHint:AVFileType.m4a.rawValue) else { continue }
                DispatchQueue.main.async { [weak pool] in
                    guard let pool, pool.sounds.object(forKey:key as NSString) == nil else { return }
                    pool.sounds.setObject(sound,forKey:key as NSString)
                }
            }
        }
    }
    // Exhaust every variation before repeating, including across menu visits.
    private func next(_ key: String, cooldown: Double = 0, channel: String? = nil) -> AVAudioPlayer? {
        guard let choices = catalog.groups[key] else { return nil }
        if remaining[key]?.isEmpty != false {
            var queue = choices.shuffled()
            if queue.count > 1 && queue.last == last[key] {
                let end = queue.count-1
                queue.swapAt(0,end)
            }
            remaining[key] = queue
        }
        let now = ProcessInfo.processInfo.systemUptime
        while let id = remaining[key]?.popLast() {
            if cooldown > 0 && now-(recent[id] ?? -100) < cooldown { continue }
            if let sound = player(id,channel:channel) {
                last[key] = id
                if cooldown > 0 { recent[id] = now }
                return sound
            }
        }
        return nil
    }

    func enter(_ newScene: Scene) {
        guard scene != newScene else { return }
        music?.stop(); music = nil
        field = false
        let wasPro = pro
        scene = newScene
        if !game { weatherKey = nil }
        if pro != wasPro {
            banks.removeAll()
            pool = EffectPool()
            // Preserve both shuffles, including menu music. Cooldowns use
            // disjoint source IDs, so the timestamp table can stay shared.
            swap(&remaining,&otherRemaining)
            swap(&last,&otherLast)
            teams.removeAll()
            nflPlay = NFLPlay()
        }
        refresh()
    }
    func setAudible(_ on: Bool) {
        guard on != audible else { return }
        audible = on
        refresh()
    }
    func setField(_ on: Bool) {
        guard on != field else { return }
        field = on
        refresh()
    }
    private func refresh() {
        if audible && !field && (scene == .title || scene == .menu) {
            if music == nil {
                music = next(scene == .title ? "title":"menu")
                music?.delegate = self
                music?.numberOfLoops = scene == .title ? -1:0
            }
            if let music, !music.isPlaying {
                music.volume = 0
                music.play()
                music.setVolume(0.44,fadeDuration:0.32)
            }
        } else { music?.pause() }
        if live {
            if bed == nil {
                if let key = weatherKey {
                    climate = next(key); climate?.numberOfLoops = -1
                    climate?.volume = 0.28; climate?.play()
                }
                bed = next("bed")
                bed?.numberOfLoops = -1; bed?.volume = 0.4; bed?.play()
            }
        } else {
            generation += 1
            climate?.stop(); climate = nil
            clearSpeech()
            bed?.stop(); bed = nil
            swell?.stop(); swell = nil
            band?.stop(); band = nil
            for sound in effects.values { sound.stop() }
            effects.removeAll()
            if !audible || !game { pool = EffectPool() }
            if !game { banks.removeAll() }
        }
    }
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        if player === voice {
            voice = nil
            if flag && canSpeak && !pending.isEmpty { speakNext() }
            return
        }
        if player === pa {
            pa = nil
            if flag && canSpeak && !paParts.isEmpty { announceNext() }
            return
        }
        guard player === music else { return }
        music = nil
        if flag { refresh() }
    }
    func ambience(_ level: Double) {
        bed?.setVolume(Float(0.22+0.65*level),fadeDuration:0.4)
    }
    func pressure(_ drive: Double) {
        guard live else { return }
        if drive > 0.02 && swell == nil {
            swell = next("swell")
            swell?.numberOfLoops = -1; swell?.volume = 0; swell?.play()
        }
        swell?.setVolume(Float(0.61*drive),fadeDuration:0.3)
    }
    func endPressure() { swell?.stop(); swell = nil }

    @discardableResult
    func effect(_ key: String,_ volume: Float) -> Bool {
        guard live else { return false }
        var cue = key
        if pro {
            if key == "hut" { cue = "qb.hut."+nflPlay.qb }
            if (key == "steps" || key == "fall") && weather != 0 { cue = key+"."+String(weather) }
        }
        guard let sound = next(cue != key && available(cue) ? cue:key,channel:key) else { return false }
        return playEffect(sound,key,volume)
    }
    private func playEffect(_ sound: AVAudioPlayer,_ key: String,_ volume: Float) -> Bool {
        effects[key]?.stop()
        effects[key] = sound
        if sound.currentTime != 0 { sound.currentTime = 0 }
        sound.volume = volume
        return sound.play()
    }
    // Only one announcer speaks. A decisive result can interrupt a routine
    // call, but routine calls are dropped rather than queued into the next play.
    private func clearSpeech() {
        voice?.stop(); voice = nil; priority = 0
        pa?.stop(); pa = nil
        pending.removeAll(); paParts.removeAll()
    }
    func click() {
        guard audible && (scene == .menu || scene == .title || live),
              let sound = next("click",channel:"click") else { return }
        _ = playEffect(sound,"click",0.28)
    }
    private func available(_ key: String) -> Bool { catalog.groups[key]?.isEmpty == false }

    // A sequence is one phrase, for example the away team followed by the home
    // team. Never play half a matchup or a score with an unknown number.
    @discardableResult
    private func say(_ keys: [String], rank: Int = 1) -> Bool {
        guard canSpeak, !keys.isEmpty, keys.allSatisfy(available) else { return false }
        if voice?.isPlaying == true && rank < 4 && (rank <= priority || rank < 2) { return false }
        guard let sound = next(keys[0],cooldown:rank >= 3 ? 0:8) else { return false }
        voice?.stop()
        priority = rank; pending = Array(keys.dropFirst())
        speak(sound)
        return true
    }
    private func speak(_ sound: AVAudioPlayer) {
        voice = sound; sound.delegate = self
        sound.volume = priority == 0 ? 0.35:0.47
        sound.play()
    }
    private func speakNext() {
        let key = pending.removeFirst()
        if let sound = next(key) { speak(sound) }
    }
    @discardableResult
    private func call(_ key: String, team: Int? = nil, rank: Int = 1) -> Bool {
        let base = "call."+key
        if let team, say([base+"."+String(team)],rank:rank) { return true }
        return say([base],rank:rank)
    }
    private func announce(_ keys: [String]) {
        guard canSpeak, !keys.isEmpty, keys.allSatisfy(available) else { return }
        pa?.stop(); paParts = keys; announceNext()
    }
    private func announceNext() {
        let key = paParts.removeFirst()
        guard let sound = next(key) else { paParts.removeAll(); return }
        pa = sound; sound.delegate = self
        sound.volume = voice?.isPlaying == true ? 0.15:0.3
        sound.play()
    }
    private func later(_ delay: Double,_ work: @escaping (CollegeAudio)->Void) {
        let stamp = generation
        DispatchQueue.main.asyncAfter(deadline:.now()+delay) { [weak self] in
            guard let self, self.generation == stamp, self.canSpeak else { return }
            work(self)
        }
    }
    @discardableResult
    private func extra(_ key: String, rank: Int = 1) -> Bool {
        say(["extra."+key],rank:rank)
    }
    // Wait out the actual call. A new snap, leaving the field or muting
    // invalidates the timer. Never let analysis displace a live result.
    private func analysis(_ key: String, prefix: String = "extra.") {
        let remaining = voice.map { max(0,$0.duration-$0.currentTime) } ?? 0
        later(max(1.25,remaining+0.14)) { a in
            if a.pending.isEmpty && a.voice?.isPlaying != true {
                a.say([prefix+key],rank:0)
            }
        }
    }
    private func analyze(_ key: String) { analysis(key,prefix:"call.") }
    private func reaction(_ key: String) {
        guard live, let sound = next("extra."+key,cooldown:12) else { return }
        // Share a single small crowd/field voice channel across events.
        effects["reaction"]?.stop()
        effects["reaction"] = sound
        sound.volume = 0.13
        sound.play()
    }
    private func stadiumMusic(_ key: String,_ level: Float) {
        guard live, let sound = next(key,cooldown:5) else { return }
        band?.stop(); band = sound
        sound.volume = 0
        sound.play()
        sound.setVolume(level,fadeDuration:0.55)
    }

    private var nflPlay = NFLPlay()
    private var history = NFLHistory()
    private var teams = [Int]()
    private var home = 1, venue: Int?, night = false
    private var down = 1, offense = 0, opening = true, newDrive = true
    private var lastMiss = false, pressured = false, room = false, red = false
    private var nextStep = 0, nextRead = 0, runStart = 0
    private var names = [String]()
    private var closingMiss = false, longWinner = false, contactAtRelease = false
    private var weather = 0
    private var drive = Drive(), previous = [String?](repeating:nil,count:2)
    private var priorPlay = Previous.none, context: Match?
    private var snapState = SnapState()
    private var lastPlayTD = false, afterFourthStop = false
    private var team: Int { teams[offense] }
    private func location(_ side: Int) -> String { side == home ? "home":"away" }

    func configure(_ ids: [Int],home: Int,venue: Int?,weather: Int,light: Int,wind: Int) {
        guard game else { return }
        if pro {
            guard ids.count == 2, ids.allSatisfy({ NFL.ids.contains($0) }) else { enter(.other); return }
            history = NFLHistory()
            nflPlay = NFLPlay()
        }
        self.teams = ids; self.home = home; self.venue = venue
        self.weather = weather
        drive = Drive(); previous = [nil,nil]; priorPlay = .none; context = nil
        snapState = SnapState(); lastPlayTD = false; afterFourthStop = false
        night = light == 4; opening = true; newDrive = true
        lastMiss = false; closingMiss = false; longWinner = false; red = false
        weatherKey = weather == 1 ? "rain":(wind >= 3 ? "wind":nil)
        if pro && weather == 2 && wind >= 3 { weatherKey = "windSnow" }
        warmSteps()
    }

    func kickoff(kicking id: Int,half: Bool,match: Match? = nil,kicker: Athlete? = nil) {
        guard live, teams.count == 2 else { return }
        newDrive = true
        if pro, let kicker { announce(["pa.kick."+NFLPlay.key(kicker)]) }
        if half {
            stadiumMusic("halfTime",0.27)
            if pro {
                history.secondHalf = true
                if weather == 1 && call("rainHalf",rank:2) { return }
                if weather == 2 && call("snowHalf",rank:2) { return }
                if let match, abs(match.score[0]-match.score[1]) == 3 && call("halfFG",rank:2) { return }
                if history.runTD && call("halfRun",rank:2) { return }
            }
            call("half",team:id,rank:2)
            return
        }
        guard opening else { return }
        opening = false
        let host = teams[home], visitor = teams[1-home]
        if pro { history.tracked = true }
        if pro {
            if venue == host {
                stadiumMusic("tradition."+String(host),0.27)
                if band == nil { stadiumMusic("chant."+String(host),0.25) }
            }
            if band == nil { stadiumMusic("intro",0.24) }
            effect("field.prep",0.06)
            if venue == host && call("openPair."+String(host)+"."+String(visitor)) { return }
            if weather == 1 && !night && (venue == nil || Bool.random()) && call("rainDay") { return }
            if let venue, weather == 0 && venue == host {
                if divisional && call("division") { return }
                let variant = Int.random(in:0..<6)
                if variant == 0 && call("crew") { return }
                if variant == 1 && call("preview") { return }
            }
            if let venue {
                if weather == 1 && call("rainVenue",team:venue) { return }
                if weather == 2 && call("snowVenue",team:venue) { return }
                if call("venue",team:venue) { return }
            }
            call("opening")
            return
        }
        let conference = Campus.team(host).conference
        let matchup = "conference."+(night ? "night.":"day.")+conference
        let sameConference = conference == Campus.team(visitor).conference
        let local = venue == host
        if local { stadiumMusic("chant.intro."+String(host),0.31) }
        if band == nil { stadiumMusic("intro",0.25) }
        // A real home venue, a conference game or a complete visitor / host
        // pair can introduce this exhibition. Never imply rankings or stakes.
        let roll = Int.random(in:0..<4)
        let pair = "rival."+String(min(host,visitor))+"."+String(max(host,visitor))
        if roll != 0 && extra(pair) { return }
        if roll != 1 {
            if weather == 1 && extra("rainIntro") { return }
            if weather == 2 && extra("snowIntro") { return }
            if weatherKey == "wind" && extra("windIntro") { return }
        }
        if roll == 3 && host != visitor &&
            (Campus.team(host).rival == visitor || Campus.team(visitor).rival == host) && extra("rival") { return }
        if roll == 0 && local && call("venue",team:host) { return }
        if roll == 1 && sameConference && call(matchup) { return }
        if roll == 2 && say(["call.visit."+String(visitor),"call.host."+String(host)]) { return }
        call("opening",team:id)
    }
    func period(_ match: Match) {
        guard live else { return }
        if pro {
            stadiumMusic(Bool.random() ? "interval":"stadiumBreak",0.23)
            effect("field.wipe",0.08)
            if match.quarter == 2 {
                if match.score == [0,0] && call("zeroQ1",rank:2) { return }
                if match.score[0] == match.score[1] && call("levelQ1",rank:2) { return }
                if match.stage == .scrimmage && Bool.random() && call("q2Team",team:teams[match.side],rank:2) { return }
            } else if match.quarter == 4 && match.stage == .scrimmage {
                let margin = match.score[match.side]-match.score[1-match.side]
                if margin != 0 && Bool.random() &&
                    call(margin > 0 ? "q4Ahead":"q4Behind",team:teams[match.side],rank:2) { return }
            } else if match.quarter == 5 { call("ot",rank:3); return }
            if match.quarter == 2 {
                if match.score[0] != match.score[1], teams.count == 2, Bool.random(),
                   call("q1Leader",team:teams[match.score[0] > match.score[1] ? 0:1],rank:2) { return }
                call("secondQuarter",rank:2)
            } else if match.quarter == 4 { call("fourthQuarter",rank:2) }
            return
        }
        stadiumMusic("interval",0.25)
        let delta = abs(match.score[0]-match.score[1])
        switch match.quarter {
        case 2:
            if match.score == [0,0] { extra("zeroQ1",rank:2) }
            else if delta == 0 && Bool.random() { extra("tieQ1",rank:2) }
            else { call(delta == 0 ? "firstTied":"secondQuarter",rank:2) }
        case 4:
            if match.score == [0,0] { extra("zeroQ3",rank:2) }
            else if delta == 0 { extra("tieQ3",rank:2) }
            else if delta >= 28 { extra("blowQ3",rank:2) }
            else if delta <= 8 { extra("closeQ3",rank:2) }
            else { call("fourthQuarter",rank:2) }
        case 5: call("ot",rank:3)
        case 6: extra("doubleOT",rank:3)
        default: break
        }
    }
    func lineup(_ m: Match, players: DepthChart, returning: Bool, formation: Int, defense: DepthChart? = nil) {
        guard live, teams.count == 2 else { return }
        offense = m.side; down = m.downs
        names = players.receivers.map { $0.surname.lowercased() }
        pressured = false; contactAtRelease = false; room = false
        nextStep = 0; nextRead = 0; runStart = 0
        context = m; snapState = SnapState()
        if pro { nflPlay = NFLPlay(players,defense) }
        if returning { return }
        if pro && m.tryPlay {
            announce(["pa.try."+String(team)])
            extra("two",rank:2)
            return
        }
        if m.tryPlay {
            extra(Self.tryCall(m),rank:2)
            return
        }
        let first = newDrive, enteringRed = !red && m.exactBall >= 80
        red = m.exactBall >= 80; newDrive = false
        let distance = m.exactLine-m.exactBall
        let yard = Int(m.exactBall.rounded()), mark = min(yard,100-yard)
        let role = location(offense)
        if (m.quarter == 2 || m.quarter == 4) && m.clock <= 45 && m.score[offense] <= m.score[1-offense] {
            effect("field.hurry",0.14)
        } else if offense != home && down >= 3 {
            effect("field.defense",0.14)
        } else if Int.random(in:0..<4) == 0 {
            effect(first ? "field.fans":"field.sideline",0.12)
        }
        if pro {
            nflLineup(m,first:first,distance:distance,mark:mark)
            return
        }
        if m.downs == 1 && m.exactLine == 100 {
            announce(["pa."+role+"Goal."+String(team)])
        } else if m.downs == 3 && offense != home && venue == teams[home] {
            stadiumMusic("chant.third."+String(teams[home]),0.29)
        }
        if enteringRed && offense == home { reaction("redZone") }
        else if first && Bool.random() { reaction("pump") }
        let recap = first ? previous[offense]:nil
        if first { previous[offense] = nil }
        if voice?.isPlaying == true { return }
        if m.ot && first && m.otHalf == 1 && m.quarter <= 6 && m.score[0] == m.score[1]
            && extra("otTied") { return }
        if down == 4 && !m.ot {
            let key = Self.fourthCall(m)
            if extra(key) { return }
        }
        if first && afterFourthStop && Self.late(m) && (4...8).contains(m.score[1-offense]-m.score[offense])
            && spotCall("mustScore",rank:1) { return }
        if first && m.quarter == 4 && (1...8).contains(m.score[1-offense]-m.score[offense])
            && extra("lateOne") { return }
        if let recap, !m.ot && extra(recap) { return }
        if Int.random(in:0..<6) == 0 { return }
        if m.exactLine == 100 && call("goal"+String(down),team:team) { return }
        if m.ot && first && m.otHalf == 0 && m.quarter <= 6 && m.ball == 75 &&
            call(m.quarter == 5 ? "otFirst":"otSecond",team:team) { return }
        if m.quarter == 4 && m.clock <= 60 && (1...8).contains(m.score[offense]-m.score[1-offense])
            && call("protect",team:team) { return }
        if enteringRed && call("red",team:team) { return }
        if let key = Self.secondDownKey(m), Bool.random() && spotCall(key,rank:1) { return }
        if let key = Self.followUp(m,priorPlay), extra(key) { return }
        if Bool.random(), let key = Self.formationCall(formation), extra(key) { return }
        if down == 1 && m.distance == 10 && m.exactLine < 100 {
            if first && yard < 50 && call("drive."+String(yard)) { return }
            if Bool.random() && call((yard < 50 ? "own.":"their.")+String(mark)) { return }
            if call("cadence",team:team) { return }
        }
        if down == 2 && lastMiss && m.distance == 10 {
            if call("missedAt."+String(mark)) { return }
            if call("secondMiss") { return }
        }
        if down == 3 && offense != home && venue == teams[home] && Bool.random() {
            if m.pulse != nil && call("homeNoise",team:teams[home]) { return }
            if call("critical") { return }
        }
        if distance < 1 && (down == 2 || down == 3) {
            if call("inches",team:down == 3 ? team:nil) { return }
        }
        if (down == 2 || down == 3) && (distance <= 3 || distance >= 8) {
            if call((distance <= 3 ? "short":"long")+String(down),team:team) { return }
        }
        call("down"+String(down),team:team)
    }
    func adjust() {
        guard live else { return }
        if pro {
            effect("button.adjust",0.2)
            if !effect("qb.check."+nflPlay.qb,0.29) {
                effect(Bool.random() ? "audible":"signal",0.22)
            }
            return
        }
        effect("audible",0.25); effect("signal",0.24)
        call("check",rank:2)
    }
    // The defense also uses the audible sound when changing coverage.
    func offensiveChange() {
        guard pro, live else { return }
        call("change",rank:2)
    }
    func timeout(_ side: Int,match: Match) {
        guard live, teams.count == 2 else { return }
        if pro {
            effect("field.timeout",0.13)
            later(0.4) { _ = $0.effect(side == match.side ? "ref.offTime":"ref.defTime",0.2) }
            if match.quarter == 4 && call("stopClock."+String(match.clock),rank:3) { return }
        }
        let group = "pa.timeout."+String(teams[side])
        if available(group) { announce([group]) }
        else if !call(side == match.side ? "offTimeout":"defTimeout") { call("timeout") }
    }
    func snap(_ play: PassingDrill) {
        guard live else { return }
        generation += 1; clearSpeech(); band?.stop(); band = nil
        if pro {
            for key in ["qb.set."+nflPlay.qb,"qb.set","qb.check."+nflPlay.qb,"signal","audible","huddle"] {
                effects[key]?.stop()
            }
            effects["field.prep"]?.stop()
            if !play.returning && play.receivers.count >= 4 && Bool.random() {
                let tight = play.receivers[2].pos.y-play.qb.pos.y
                var reads = ["field.fourDown"]
                if play.formation == 2 { reads.append("field.single") }
                if play.formation == 1 { reads.append("field.trips") }
                if tight > 30 { reads.append("field.teL") }
                if tight < -30 { reads += ["field.teR","field.right"] }
                if down >= 3 && context?.exactLine != 100 { reads.append("field.need") }
                if let key = reads.randomElement() { effect(key,0.09) }
            }
        }
        effect("hut",0.34); effect("pads",0.13)
        if play.scheme == 0 {
            if play.shownCall == 0 && Bool.random() { reaction("blitzShow") }
            else { effect("field.blitz",0.17) }
        }
        guard play.phase == .aiming, !play.handoff, let m = context, !m.tryPlay else { return }
        if pro {
            if play.scheme == 0 && Bool.random() && extra("blitz") { return }
            if down == 4 && call("go4") { return }
            if down == 3 && m.exactLine == 100 && extra("thirdGoal") { return }
            if down == 3 && (6...12).contains(m.distance) && Bool.random() && extra("thirdLong") { return }
            if [0,1,5,7].contains(play.formation) && Bool.random() && say(["qb.gun."+nflPlay.qb]) { return }
            if Bool.random() && say(["qb.pass."+nflPlay.qb]) { return }
            if down == 1 && m.distance == 10 && m.exactLine < 100 && Bool.random() && extra("firstTen") { return }
            call("drop")
            return
        }
        if [0,1,5,7].contains(play.formation) && Bool.random() && extra("gun") { return }
        if down == 1 && m.distance == 10 && m.exactLine < 100 { extra("firstTen") }
        else if down == 2 { call(Bool.random() ? "go2":"drop") }
        else if down == 3 && m.exactLine == 100 { extra("thirdGoal") }
        else if down == 3 && (6...12).contains(m.distance) {
            if Bool.random() { extra("thirdLong") } else { call("go3") }
        }
        else if down == 4 {
            if Self.late(m) && m.score[m.side] < m.score[1-m.side] { extra("lateFourth") }
            else { call("go4") }
        }
    }
    func pass(_ play: PassingDrill) {
        guard live, !play.returning, let target = play.flight?.marks.receive else { return }
        let depth = (target.x-play.scrimmage)/20
        // A hurry and a hit at release have different analysis clips.
        contactAtRelease = play.front.contains { $0.free && ($0.rusher.pos-play.qb.pos).length < 5 }
            || play.coverage.indices.contains { !play.blocked($0) && (play.coverage[$0].pos-play.qb.pos).length < 5 }
        pressured = pressured || play.underPressure
        snapState.depth = depth
        if Bool.random() { reaction(offense == home ? "goPass":"stopPass") }
        guard !play.threwAway else { return }
        if pro {
            let shift = play.qb.pos.y-play.takeoff.y
            nflPlay.moving = play.qb.velocity.length > 1.1 && abs(shift) > 35
            if nflPlay.moving && depth >= 25 && target.x < PassingDrill.goal {
                let lane = Self.passLane(target.y)
                let from = shift > 0 ? "L":"R"
                if lane == from && abs(target.y-240) >= 140 && call("rail"+lane,rank:2) { return }
                if call("deep"+from+lane,rank:2) { return }
            }
        }
        if let key = releaseCall(play,target:target,depth:depth), extra(key,rank:2) { return }
        if target.x >= PassingDrill.goal && (!pro || depth >= 20) { call("zonePass",rank:2) }
        else if depth >= 20 { call("deep",rank:2) }
        else if depth > 5 { call("pass") }
    }

    // Called only from the forward simulation. No random draws or player
    // construction during the ordinary frames between audio milestones.
    func movement(_ play: PassingDrill, escaped: Bool, cut: Bool) {
        guard live, play.phase != .dead else { return }
        let tick = play.ticks
        if play.phase == .aiming && tick >= nextRead {
            nextRead = tick+8
            if !pressured && play.underPressure {
                pressured = true
                if pro && (context?.exactBall ?? 0) >= 80 { extra("pressure",rank:2) }
                else { call("heat",rank:2) }
            } else if !snapState.rolled && abs(play.qb.pos.y-play.takeoff.y) > 38 {
                let left = play.qb.pos.y > play.takeoff.y
                if pro && ((left && down == 4) || (left && tick >= 120) || (!left && tick < 120)) {
                    snapState.rolled = true
                    call(left ? (down == 4 ? "run4L":"runL"):"runR",rank:2)
                } else if (left && tick <= 120) || (!left && tick >= 120) {
                    snapState.rolled = true
                    extra(left ? "rollL":"rollR",rank:2)
                }
            } else if !pressured && (132...139).contains(tick) { call("pocket") }
        }
        guard play.phase == .running else { return }
        if pro && nflPlay.inEndZone && play.returning && play.ballSpot.x >= 300 {
            nflPlay.inEndZone = false
            call("returnEZ")
            reaction(offense == home ? "returnO":"returnD")
        }
        if play.truckAt > snapState.lastTruck {
            snapState.lastTruck = play.truckAt; snapState.escaped = true
            extra("truck",rank:2)
        } else if escaped {
            snapState.escaped = true
            call("escape",rank:2)
        } else if cut {
            snapState.cut = true
            if pro { effect("cut",0.11) }
            if room { extra("spaceJuke") } else { call("juke") }
        }
        if tick >= nextStep {
            nextStep = tick+17
            if play.wrap == nil && !play.diving && play.runnerMotion.length > 0.8 {
                effect("steps",0.075)
            }
        }
        if tick >= nextRead {
            nextRead = tick+10
            readRunner(play)
        }
    }
    func possession(_ play: PassingDrill) {
        guard live else { return }
        runStart = play.ticks; nextStep = runStart+10
        if play.interceptor != nil {
            effect("hands",0.55)
            reaction(pro && offense == home ? "badPick":"fansPick")
            if pro, pickCall(play) == "pickDouble", extra("pickDouble",rank:3) { return }
            if pro, let i = play.interceptor, nflPlay.defenders.indices.contains(i),
               say(["play.pick."+nflPlay.defenders[i]],rank:3) { return }
            let key = pickCall(play)
            if let key, extra(key,rank:3) { return }
            call(play.deflections.count > 0 ? "pickTip":(play.catchHigh ? "jumpPick":"interception"),rank:3)
            return
        }
        if play.returning {
            effect("hands",0.48)
            if pro, let catchX = play.kickoff?.received?.x {
                if catchX < 300 { nflPlay.inEndZone = true }
                else if catchX <= 320 { call("returnLine") }
            }
            if !play.canKneel { call("return"); reaction(offense == home ? "returnO":"returnD") }
        } else if play.carrier == -1 {
            if pro { call("scramble",rank:2) }
            else if pressured { extra("pressureEscape",rank:2) }
            else if Bool.random() { extra("pullDown") }
            else { call("scramble") }
        } else if let index = play.carrier {
            if play.handoff {
                if Bool.random() { reaction(offense == home ? "goRun":"stopRun") }
                if pro {
                    effect("handoff",0.39)
                    if let m = context, !m.tryPlay, let runner = nflPlay.runner(index),
                       m.stats[offense].carries == (m.stats[offense].qbCarries ?? 0),
                       say(["play.firstCarry."+runner]) { return }
                    if nflPlay.targets.indices.contains(index) && Bool.random() &&
                        say(["play.run."+nflPlay.targets[index]]) { return }
                }
                if let m = context, m.exactBall >= 97 { extra("goalRush") }
                else if let m = context, m.downs == 3 && m.distance <= 3 { extra("thirdRush") }
                else if Bool.random() { call("handoff") }
                return
            }
            effect("hands",0.5)
            let spot = play.ballSpot
            snapState.caughtX = spot.x
            snapState.open = play.coverage.allSatisfy { ($0.pos-spot).length > 95 }
            if spot.x >= PassingDrill.goal { return } // Scoring call follows immediately.
            if play.deflections.count > 0 { call("deflectCatch",rank:2); return }
            if pro && nflCatch(play,index:index) { return }
            if let key = catchCall(play,index:index), extra(key,rank:2) { return }
            if play.catchHigh { call("jump",rank:2) }
            else if names.indices.contains(index) && Bool.random() && say(["name."+names[index]],rank:2) { return }
            else if abs(spot.y-240) > 140 { call("sideline",rank:2) }
            else if snapState.open && (!pro || snapState.depth >= 10) { call("roomCatch",rank:2) }
            else { call(abs(spot.y-240) < 60 ? "middle":"catch",rank:2) }
        }
    }
    func looseBall() {
        guard live else { return }
        reaction("fansLoose")
        if pro { effect("field.looseTalk",0.13); call("loose",rank:3) }
        else if Bool.random() { extra("strip",rank:3) } else { call("loose",rank:3) }
    }

    private func touchdown(_ id: Int, kind: String = "score", detail: String? = nil) {
        let specific = detail.map { extra($0,rank:4) } ?? false
        if !specific && (kind == "pickSix" || (!available("call.score."+String(id)) && kind != "score")) {
            call(kind,rank:4)
        } else if !specific { call("score",team:id,rank:4) }
        stadiumScore(id)
    }
    private func stadiumScore(_ id: Int) {
        band?.stop(); band = nil
        if pro {
            effect("ref.score",0.15)
            let local = venue == id && teams[home] == id
            if local {
                stadiumMusic("band."+String(id),0.34)
                if band == nil { stadiumMusic("stadiumFX."+String(id),0.27) }
                if band == nil { stadiumMusic("chant."+String(id),0.24) }
                effect("pyro",0.14)
            }
            if teams[home] == id { effect("field.fansTD",0.19) }
            else { reaction("enemyTD") }
            effect("field.celebrate",0.14)
            let key = "pa."+(teams[home] == id ? "homeTD.":"awayTD.")+String(id)
            later(1.1) { $0.announce([key]) }
            return
        }
        stadiumMusic("band."+String(id),0.54)
        effect("field.fansTD",0.2)
        if !available("call.score."+String(id)) { effect("ref.score",0.18) }
        if let side = teams.firstIndex(of:id) {
            later(1.1) { a in a.announce(["pa."+a.location(side)+"TD."+String(id)]) }
        }
    }
    func finish(_ play: PassingDrill, match m: Match, teams ids: [Int]) {
        guard live, let result = play.result else { return }
        let side = m.side, id = ids[side]
        let role = location(side)
        let mark = m.exactBall+play.exactGain
        let stopped = play.tackler != nil || play.returnTackler != nil || result == .sack
        let isMiss = result == .miss || result == .breakup || result == .out
        lastMiss = isMiss
        closingMiss = isMiss && !m.ot && m.quarter == 4 && play.clockSeconds >= m.clock
        effects["pads"]?.stop()
        if pro {
            nflFinish(play,match:m,ids:ids,miss:isMiss,stopped:stopped,mark:mark)
            return
        }
        if result == .touchdown || play.pickSix {
            if !m.tryPlay {
                score(play,match:m,team:ids[play.pickSix ? 1-side:side])
            } else if !play.pickSix {
                if Self.late(m) && m.score[side]+2 == m.score[1-side] && (!play.caught || snapState.caughtX >= PassingDrill.goal) {
                    extra(play.caught ? "lateTiePass":"lateTie",rank:4)
                } else { call(play.caught ? "two":"twoRun",rank:4) }
            }
            return
        }
        if isMiss {
            effect("bounce",0.33); effect("field.missTalk",0.14)
            if m.tryPlay { call("twoMiss",rank:3) }
            else if m.downs == 4 { call("fourthMiss",rank:3) }
            else if play.missedPick && !play.defenseTip && m.stats[side].picks == 0 { spotCall("almostFirst") }
            else if play.threwAway && !play.defenseTip && abs(play.qb.pos.y-play.takeoff.y) > 55 { spotCall("outsidePocket") }
            else if let key = missCall(play,match:m) { extra(key,rank:3) }
            else if m.downs == 3 { call("miss3",rank:3) }
            else if result == .breakup && play.landing.x >= PassingDrill.goal { call("zoneMiss",rank:3) }
            else { call("miss",rank:3) }
            if !m.tryPlay && m.downs < 4 {
                if play.crowdDrop && play.flight.map({ $0.ground.x >= PassingDrill.goal }) == true { analysis("endDrop") }
                else if play.defenseTip { analysis("swat") }
                else if play.deflections.count > 0 { analysis("tip") }
                else if m.downs == 3 && contactAtRelease { analyze("boothThird") }
                else if pressured { analyze("boothHeat") }
                else if Int.random(in:0..<4) == 0 { analyze("boothMiss") }
            }
            return
        }
        if result == .pick {
            if play.returnSafety { call("safety",rank:4); return }
            reaction("pickVoices")
            if !m.tryPlay { analysis(pickAnalysis(play,match:m)) }
            let defense = ids[1-side]
            announce(["pa."+location(1-side)+"Pick."+String(defense)])
            if side != home { stadiumMusic("chant.pick."+String(defense),0.32) }
            return
        }
        if result == .fumble || result == .recovered {
            if result == .recovered && play.outOfBounds {
                looseOut(play,match:m)
                return
            }
            if result == .fumble {
                reaction("fumbleVoices")
                if Bool.random() { extra("defRecovery",rank:4) } else { call("recoverDefense",rank:4) }
            } else if Self.late(m) && abs(m.score[0]-m.score[1]) <= 10 { extra("lateRecover",rank:4) }
            else if Bool.random() { extra("ownRecovery",rank:4) }
            else { call("recover",rank:4) }
            if !m.tryPlay, let key = fumbleAnalysis(play) { analysis(key) }
            if result == .fumble {
                announce(["pa."+location(1-side)+"Recover."+String(ids[1-side])])
            }
            return
        }
        if play.tookKnee {
            if !play.returning && Self.late(m) && m.clock <= 30 && m.score[side]-m.score[1-side] > 8 {
                extra("victory",rank:3)
            } else { call(play.returning ? "touchback":"kneel",rank:3) }
            return
        }
        if stopped && Bool.random() { effect("whistle",0.13) }
        if play.returning {
            if result == .touchback { call("touchback",rank:2) }
            else if result != .kickOut && play.ballSpot.x <= 300 { call("safety",rank:4) }
            else if result != .kickOut { returnStop(play,stopped:stopped) }
            return
        }
        if !m.tryPlay && mark <= 0 { call("safety",rank:4); effect("ref.safety",0.22); return }
        if result == .sack {
            sack(play,match:m)
        } else if !m.tryPlay {
            let converted = mark >= m.exactLine && mark < 99.95
            let net = m.exactLine-mark
            if converted {
                firstDown(play,match:m,stopped:stopped)
                if side == home { stadiumMusic("chant.first."+String(id),0.29) }
                if play.handoff && play.gained >= 15 { reaction("runVoices") }
                else { effect(play.caught && play.gained >= 15 ? "field.passTalk":"field.firstTalk",0.16) }
            } else if down == 4 {
                if stopped {
                    fourthStop(play,match:m)
                } else { call("turnover",rank:3) }
                effect("field.stopTalk",0.17)
            } else if stopped {
                if !boundary(play,match:m,mark:mark) { stop(play,match:m,remaining:net) }
                if play.impact != nil && side != home { reaction("fansHit") }
                else { effect(play.impact != nil ? "field.hitTalk":"field.tackleTalk",0.14) }
            } else if play.outOfBounds { _ = boundary(play,match:m,mark:mark) }
            if (converted || down < 4) && (stopped || play.outOfBounds) {
                breakdown(play,match:m,converted:converted)
            }
        }
        if !m.tryPlay && (play.outOfBounds || stopped) && m.downs != 4 {
            let yard = Int(mark.rounded())
            let spot = "pa."+role+(play.outOfBounds ? "Out.":"Spot.")+String(min(yard,100-yard))
            let gain = (play.gained < 0 ? "pa.loss.":"pa.gain.")+String(abs(play.gained))
            let key = play.outOfBounds || !available(gain) || Bool.random() ? spot:gain
            if available(key) && Int.random(in:0..<3) == 0 {
                later(0.85) { a in a.announce([key]) }
            }
        }
    }

    func setKick(_ kick: SpecialTeams,match m: Match,kicker: Athlete? = nil) {
        guard live, teams.count == 2 else { return }
        let margin = m.score[m.side]-m.score[1-m.side]
        if pro {
            if !kick.cpu { effect("meter.ready",0.22) }
            let name = kicker.map(NFLPlay.key) ?? ""
            if kick.punt {
                if m.downs != 4 || !say(["play.punt."+name]) { call("puntSet") }
                announce(["pa.punt."+name])
                return
            }
            reaction(m.side == home ? "homeFG":"blockKick")
            if m.stage == .conversion {
                if !say(["play.pat."+name]) { call("setPAT") }
                announce([available("pa.xp."+name) ? "pa.xp."+name:"pa.patSet"])
                return
            }
            if m.ot && m.otHalf == 1 && (-2...0).contains(margin) && call("otKick",rank:2) { return }
            if m.quarter == 4 && m.clock > 3 && m.clock <= 60 &&
                (-2...0).contains(margin) && call("lateKick",rank:2) { return }
            if m.quarter == 4 && m.clock > 3 && margin < 0 && m.downs == 4 &&
                m.distance <= 2 && call("lateShortFG") { return }
            let yards = String(117-m.ball)
            if !m.ot && m.quarter == 4 && m.clock <= 3 && (-2...0).contains(margin) && call("winKick") { return }
            if Bool.random() && call("kickFrom."+yards) { return }
            call("setFG")
            announce(["pa.kickDistance."+yards])
            return
        }
        if kick.punt {
            if m.ball > 45 { call("pin") }
            else if m.downs == 4 { call("puntSet",team:teams[m.side]) }
        } else if m.stage == .conversion {
            call(m.ot && m.otHalf == 1 && margin == 0 ? "winPAT":"setPAT")
        } else if m.ot && m.otHalf == 1 && (-2...0).contains(margin) {
            call("otKick")
        } else if m.quarter == 4 && m.clock <= 3 && (-2...0).contains(margin) {
            call("winKick")
        } else { call("setFG") }
    }
    func meterTap(_ kick: SpecialTeams) {
        guard scene == .nfl && live && !kick.cpu else { return }
        if kick.phase == .power {
            effect(kick.power >= 55 ? "meter.full":"meter.lock",0.22)
        } else if kick.phase == .direction { effect("meter.lock",0.22) }
    }
    func kickContact(_ punt: Bool,down: Int) {
        guard live else { return }
        generation += 1; clearSpeech(); band?.stop()
        effect("kick",0.6)
        if punt { call(down == 4 ? "puntFourth":"punt") }
    }
    func puntReturn(spot: Int? = nil) {
        guard live else { return }
        effect("hands",0.5)
        if pro, let spot, atYard("puntField",spot,rank:2) { return }
        call("puntReturn",rank:2)
    }
    func finishKick(_ kick: SpecialTeams,match m: Match,teams ids: [Int]) {
        guard live, let outcome = kick.outcome else { return }
        if pro && outcome == .blocked {
            if m.stage == .conversion { announce(["pa.patBlocked"]) }
            effect("deflect",0.57)
            if kick.punt { call("puntBlocked",team:ids[1-m.side],rank:3) }
            else { call(m.stage == .conversion ? "xpBlocked":"fgBlocked",rank:3) }
            return
        }
        if pro && outcome == .touchdown {
            nflScore(id:ids[1-m.side],detail:"puntTD")
            return
        }
        if outcome == .blocked {
            call("blocked",rank:3)
            if kick.punt { analyze("boothBlock") }
        } else if outcome == .touchdown {
            touchdown(ids[1-m.side])
            analysis((kick.landing.x-300)/20 <= 50 ? "shortPuntScore":"puntScore")
        } else if !kick.punt {
            if pro {
                let made = outcome == .good, pat = m.stage == .conversion
                if pat { announce([made ? "pa.patGood":"pa.patMiss"]) }
                if !pat && outcome == .short && 117-m.ball >= 50 {
                    call("fellShort",rank:3)
                } else if !pat && outcome == .wide && 117-m.ball >= 50 && abs(kick.ball.y-240) > 65 {
                    call(kick.ball.y > 240 ? "farL":"farR",rank:3)
                } else { call(made ? (pat ? "pat":"good"):(pat ? "patMiss":"noGood"),rank:3) }
                if made { effect("ref.good",0.13) }
                if !pat {
                    announce([made ? "pa.good":"pa.miss"])
                    if made && m.side == home { reaction("kickFans") }
                    if made && Bool.random() { analysis("boothFG") }
                }
            } else { fieldGoal(outcome,match:m) }
        } else if outcome == .tackled {
            if abs(kick.ball.x-kick.landing.x) < 10 { extra("puntZero",rank:2) }
            else if !atYard("punt",Int(((2300-kick.ball.x)/20).rounded())) && !extra("puntStop",rank:3) {
                call("returnStop",rank:3)
            }
        } else if outcome == .touchback { call("puntBack",rank:2) }
        else if outcome == .out {
            let spot = Int(((2300-kick.ball.x)/20).rounded())
            if let key = Self.puntSpot(spot), extra(key,rank:2) { return }
            call("puntOut",rank:2)
        }
    }

    // The model commits points after the whistle and any replay. Never infer a
    // lead change from the animation, the predicted landing or a pending try.
    static func newLeader(_ before: [Int],_ after: [Int]) -> Int? {
        guard after[0] != after[1] else { return nil }
        let side = after[0] > after[1] ? 0:1
        return before[side] < before[1-side] && after[side] > before[side] ? side:nil
    }
    private func scoreParts(_ score: [Int]) -> [String] {
        if score[0] == score[1] {
            let key = "pa.tied."+String(score[0])
            return [pro && !available(key) ? "pa.tiedAny":key]
        }
        let win = score[0] > score[1] ? 0:1, lose = 1-win
        return ["pa.winner."+String(teams[win]),"pa.wins."+String(score[win]),
                "pa.loser."+String(teams[lose]),"pa.loses."+String(score[lose])]
    }
    func resolved(_ old: Match,_ m: Match,play: PassingDrill? = nil,kick: SpecialTeams? = nil) {
        guard game, teams.count == 2 else { return }
        if pro && live && old.stage == .scrimmage && kick?.outcome == .good && kick?.punt == false &&
            m.stage != .final && drive.valid {
            let length = "call.fgDrive."+String(drive.plays+1)
            let distance = "call.madeFrom."+String(117-old.ball)
            if available(length) { nflFollow(length) }
            else if Bool.random() { nflFollow(distance) }
        }
        record(old,m,play:play,kick:kick)
        guard live else { return }
        if old.score != m.score {
            longWinner = old.stage == .scrimmage && m.stage == .final && 117-old.ball >= 50
                && old.score[old.side] <= old.score[1-old.side] && m.score[old.side] > m.score[1-old.side]
                && m.score[old.side]-old.score[old.side] == 3
            if pro && old.stage == .scrimmage && m.score[old.side]-old.score[old.side] == 3 {
                if let key = nflFieldGoal(old,m) { nflFollow(key) }
            } else if !pro && Self.newLeader(old.score,m.score) != nil {
                let key = old.quarter == 4 ? (old.clock <= 120 ? "finalLead":"lateLead"):"lead"
                if voice?.isPlaying == true { pending = ["call."+key] }
                else { call(key,rank:3) }
            }
            let parts = scoreParts(m.score)
            if m.stage != .final { later(0.65) { a in a.announce(parts) } }
        } else if m.stage == .scrimmage && old.stage == .scrimmage && old.side == m.side && !m.ot {
            if Int.random(in:0..<4) == 0 { effect("ref."+String(m.downs),0.17) }
        }
    }
    func final(_ match: Match) {
        guard game, teams.count == 2 else { return }
        enter(pro ? .nflPostgame:.postgame)
        let delta = match.score[0]-match.score[1]
        let win = delta > 0 ? 0:1
        if pro {
            if let finish = history.finish { call(finish,team:teams[win],rank:3) }
            else if delta != 0 { call("winTeam",team:teams[win],rank:3) }
            if let recap = nflRecap(match) { nflFollow("call.end."+recap) }
            let farewell = night ? "call.goodnight":"call.goodbye"
            let local = farewell+"."+String(venue ?? -1)
            nflFollow(available(local) ? local:farewell)
            let parts = scoreParts(match.score)
            later(0.75) { $0.announce(parts) }
            return
        }
        let pair = "rival."+String(teams[win])+"."+String(teams[1-win])
        if lastPlayTD && !match.ot { extra("winTD",rank:3) }
        else if longWinner { call("longWinner",rank:3) }
        else if match.ot { extra("winOT",rank:3) }
        else if closingMiss { call("closeMiss",rank:3) }
        else if !call(pair,rank:3) && !spotCall(pair) {
            if abs(delta) >= 28 { call("boothBlowout") }
            else if match.score[0]+match.score[1] <= 17 { call("boothLow") }
            else if abs(delta) <= 7 { extra("winClose") }
            else if (match.score.min() ?? 0) >= 35 { extra("loseHigh") }
            else { extra("win") }
        }
        let parts = scoreParts(match.score)
        later(0.75) { a in a.announce(parts) }
    }
}

// MARK: - NFL Exhibition
// Snapshot names in the same order as PassingDrill. The roster screen can
// change starters, so a club ID alone cannot select a player's voice.
private extension CollegeAudio {
    // Only resolved plays contribute to drive and postgame facts. Skips
    // invalidate streaks and full-game claims, even when audio is muted.
    struct NFLHistory {
        var lastReceiver: String?
        var consecutiveTDs = [0,0], started = [false,false]
        var otFirst: String?, finish: String?
        var runTD = false, secondHalf = false, clean = true, tracked = false
        var shortFG: Int?
    }

    var divisional: Bool {
        guard teams.count == 2, teams[0] != teams[1], let a = NFL.clubs[teams[0]]?.team,
              let b = NFL.clubs[teams[1]]?.team else { return false }
        return a.division == b.division && a.conference == b.conference
    }

    func nflRecap(_ m: Match) -> String? {
        let margin = abs(m.score[0]-m.score[1])
        guard margin != 0 else { return nil }
        if m.ot { return "ot" }
        if m.score.contains(0) { return "shutout" }
        if weather == 1 { return "rain" }
        if weather == 2 { return "snow" }
        if divisional && Bool.random() { return "division" }
        if history.tracked && history.clean && Bool.random() { return "clean" }
        return margin <= 8 ? "close":(margin >= 21 ? "big":nil)
    }

    struct NFLPlay {
        let qb: String
        let targets, defenders: [String]
        var inEndZone = false, moving = false
        func runner(_ index: Int?) -> String? {
            guard let index else { return nil }
            if index == -1 { return qb }
            return targets.indices.contains(index) ? targets[index]:nil
        }
        static func key(_ player: Athlete) -> String {
            player.name.lowercased().filter { $0.isLetter }
        }
        init(_ players: DepthChart? = nil,_ defense: DepthChart? = nil) {
            qb = players?.starters.first.map(Self.key) ?? ""
            targets = players?.receivers.map(Self.key) ?? []
            if let defense {
                // Tackler slots 0...6 are coverage, 7...10 are the four linemen.
                defenders = (defense.coverage+Array(defense.starters[11...14])).map(Self.key)
            } else { defenders = [] }
        }
    }

    func nflLineup(_ m: Match,first: Bool,distance: Double,mark: Int) {
        if first { effect("huddle",0.12) }
        if !effect("qb.set."+nflPlay.qb,0.22) { effect("qb.set",0.2) }
        let local = venue == teams[home]
        if offense != home && down == 3 && local {
            stadiumMusic("chant."+String(teams[home]),0.24)
            effect("field.third",0.13)
        } else if m.exactBall >= 90 && offense == home && local {
            reaction("redZone")
        } else if first && offense == home && local && Bool.random() { reaction("pump") }
        if local && offense == home && m.score[home] < m.score[1-home] && down >= 3 {
            effect("field.restless",0.12)
        }
        let debut = !history.started[offense]
        let firstAfterHalf = history.secondHalf
        history.started[offense] = true
        history.secondHalf = false
        let deficit = history.shortFG
        history.shortFG = nil
        guard voice?.isPlaying != true else { return }
        if first && down == 1 && m.quarter == 5 {
            if m.otHalf == 0 && local && call("otFirst."+location(offense)) { return }
            if m.otHalf == 1, let summary = history.otFirst, call(summary) { return }
        }
        if m.exactLine == 100 {
            if down == 2 && lastMiss && call("missGoal2") { return }
            if down == 4 && Self.late(m) && (1...16).contains(m.score[1-offense]-m.score[offense])
                && call("fourthRed") { return }
            call("goal"+String(down))
            return
        }
        if first && down == 1 && !m.ot {
            if firstAfterHalf && m.quarter == 3 && call("q3Team",team:team) { return }
            if Self.late(m), let deficit, call("afterFG."+String(deficit)) { return }
            let margin = m.score[offense]-m.score[1-offense]
            if m.quarter == 4 && margin >= 17 && history.consecutiveTDs[offense] >= 2 && call("repeatTD") { return }
            if margin <= -17 && Bool.random() && call("downBig") { return }
            if let recap = previous[offense], call(recap) { return }
            if debut && m.quarter == 1 {
                if offense != home && local && say(["call.awayQB."+nflPlay.qb]) { return }
                if say(["call.spotlight."+nflPlay.qb]) { return }
            }
            if call("driveTeam",team:team) { return }
        }
        if distance < 1 && call("inch"+String(down)) { return }
        if down == 2 && lastMiss && m.distance == 10 && Bool.random() && call("secondMiss") { return }
        if down == 1 {
            if m.distance == 10 { call("down1") }
            return
        }
        if down == 2 && call("atSecond."+String(mark)+"."+String(m.distance)) { return }
        if !call("need."+String(down)+"."+String(m.distance)) && down == 4 { call("down4") }
    }

    // New snaps and scene changes invalidate any queued continuation.
    func nflFollow(_ key: String) {
        guard pro, available(key) else { return }
        if voice?.isPlaying == true { pending.append(key) }
        else { say([key],rank:3) }
    }

    func nflFieldGoal(_ old: Match,_ m: Match) -> String? {
        let side = old.side
        let points = m.score[side], other = m.score[1-side]
        let suffix = "."+String(teams[side])
        let exact = "call.kickScore."+String(points)+"."+String(other)
        if available(exact+suffix) { return exact+suffix }
        let changed = Self.newLeader(old.score,m.score) == side
        let kind: String
        if old.score == [0,0] { kind = "firstFG" }
        else if m.score == [3,3] { kind = "tieFG" }
        else if changed { kind = "lead" }
        else if points-other >= 30 { kind = "up30" }
        else { kind = "addFG" }
        let key = "call."+kind
        if points > other || kind == "tieFG" {
            if available(key+suffix) && (!available(exact) || Bool.random()) { return key+suffix }
        }
        if available(exact) { return exact }
        if points > other && available(key) { return key }
        return nil
    }

    func nflCatch(_ p: PassingDrill,index: Int) -> Bool {
        guard nflPlay.targets.indices.contains(index), !p.catchHigh, let m = context, !m.tryPlay else { return false }
        let name = nflPlay.targets[index], spot = p.ballSpot
        let length = (spot.x-p.scrimmage)/20
        func named(_ key: String) -> Bool { say(["play."+key+"."+name],rank:2) }
        if m.stats[m.side].catches[index] == 0 {
            if (5...18).contains(length) && named("firstTarget") { return true }
            if named("firstCatch") { return true }
        } else if history.lastReceiver == name && named("again") { return true }
        if m.downs >= 3 && spot.x >= 300+20*m.exactLine && named("convert") { return true }
        if nflPlay.moving && call("onRun",rank:2) { return true }
        let lane = Self.passLane(spot.y)
        if lane == "M" && p.releasedAt <= 90 && (2...4).contains(p.scheme) &&
            p.coverage.filter({ ($0.pos-spot).length <= 32 }).count >= 2 &&
            call("trafficShort",rank:2) { return true }
        if abs(spot.y-240) >= 153 && named("boundary") { return true }
        if routeName(p) == "quick_slant" && length <= 12 && named("slant") { return true }
        if (18...29).contains(length) && spot.x < PassingDrill.goal-200 && named("intermediate") { return true }
        if snapState.open {
            if named("open") { return true }
            if length < 10 && Bool.random() && call("openShort",rank:2) { return true }
        }
        if lane == "M" && (15...29).contains(length) && Bool.random() && call("midThrow",rank:2) { return true }
        guard Bool.random() else { return false }
        if snapState.depth >= 15 && named("deep") { return true }
        return named(lane == "M" ? "middle":(lane == "L" ? "left":"right")) || named("catch")
    }

    func nflScore(id: Int,detail: String?,alternate: Bool = Bool.random()) {
        // These variants are filed under extra.* rather than the club-specific call.* keys.
        if let detail {
            let variant = ["endCatch","shortScore","breakScore"].contains(detail)
            if variant && alternate && extra(detail,rank:4) { stadiumScore(id); return }
            if call(detail,team:id,rank:4) { stadiumScore(id); return }
            if variant && extra(detail,rank:4) { stadiumScore(id); return }
        }
        call("score",team:id,rank:4)
        stadiumScore(id)
    }

    func nflPickResult(_ p: PassingDrill) {
        if p.pickTouchback { nflFollow("call.pickBack"); return }
        guard p.returnTackler != nil, !p.outOfBounds, p.pickYards >= 0 else { return }
        let spot = Int(((PassingDrill.goal-p.ballSpot.x)/20).rounded())
        let family = p.pickYards < 5 ? "Small":(p.pickYards < 20 ? "Medium":"Long")
        let key = "call.pick"+family
        let precise = key+"."+String(spot)
        nflFollow(available(precise) ? precise:key)
    }

    func nflMiss(_ p: PassingDrill,match m: Match) {
        effect("bounce",0.33)
        effect("field.missTalk",0.14)
        if p.defenseTip || p.deflections.count > 0 { effect("deflect",0.3) }
        if m.tryPlay { call("twoMiss",rank:3); return }
        if closingMiss && (1...8).contains(m.score[1-m.side]-m.score[m.side]) &&
            snapState.depth+m.exactBall >= 100 && (p.defenseTip || p.deflections.count > 0) {
            call("finalTip",rank:4)
            return
        }
        if m.downs == 4 { call("fourthMiss",rank:3); return }
        let detail: String?
        if p.missedPick { detail = "nearPick" }
        else if p.defenseTip { detail = "swatted" }
        else if p.deflections.count > 0 { detail = "tipped" }
        else if p.threwAway { detail = "discard" }
        else if contactAtRelease { detail = "contactMiss" }
        else if p.crowdDrop {
            detail = snapState.depth <= 10 ? "dropShort":(snapState.depth < 30 ? "dropMid":"dropDeep")
        } else { detail = missCall(p,match:m) }
        let opener = p.missedPick && drive.plays == 0 && drive.valid && call("nearFirst",rank:3)
        let thrownOut = p.threwAway && p.landing.x >= PassingDrill.goal && call("throwEnd",rank:3)
        if !opener && !thrownOut && detail.map({ extra($0,rank:3) }) != true {
            if m.downs != 3 || !call("miss3",rank:3) { call("miss",rank:3) }
        }
        if p.missedPick { analysis("nearBooth") }
        else if let i = p.deflector, nflPlay.defenders.indices.contains(i) {
            nflFollow("play.swat."+nflPlay.defenders[i])
        } else if !p.threwAway && p.deflections.count == 0, let i = p.intended, nflPlay.targets.indices.contains(i) {
            nflFollow("play.miss."+nflPlay.targets[i])
        }
        if !p.missedPick && pending.isEmpty && Int.random(in:0..<4) == 0 { analyze("boothMiss") }
        guard m.ot || m.clock > p.clockSeconds else { return }
        let next = "pa.next."+String(m.downs+1)
        if m.downs == 1 && m.exactLine == 100 {
            announce(["pa.missGoal."+String(100-m.ball)])
        } else if m.downs == 1 && m.distance == 10 && available("pa.missTwo."+String(m.ball)) {
            announce(["pa.missTwo."+String(m.ball)])
        } else if Bool.random() { announce([next]) }
    }

    func nflFinish(_ p: PassingDrill,match m: Match,ids: [Int],miss: Bool,stopped: Bool,mark: Double) {
        guard let result = p.result else { return }
        let side = m.side, attack = ids[side], defense = ids[1-side]
        if result == .touchdown || p.pickSix {
            if m.tryPlay {
                if p.pickSix { call("twoPick",rank:4) }
                else { call(p.caught ? "two":"twoRun",rank:4) }
                return
            }
            let detail: String?
            if p.pickSix { detail = "pickSix" }
            else if p.returning { detail = m.quarter == 1 && m.clock == m.duration && m.score == [0,0] ? "openingTD":"returnTD" }
            else if m.ot && m.otHalf == 1 && !p.caught && m.score[side]+6 > m.score[1-side] { detail = "runOT" }
            else if p.caught && snapState.caughtX >= PassingDrill.goal { detail = "endCatch" }
            else if !p.caught && m.exactBall >= 95 { detail = "shortScore" }
            else if snapState.daylight { detail = "breakScore" }
            else if !p.caught && Bool.random() { detail = "rushTD" }
            else { detail = nil }
            nflScore(id:p.pickSix ? defense:attack,detail:detail)
            if p.returning && p.returnYards == 104 { nflFollow("call.return104") }
            if !p.returning && !p.pickSix, let runner = nflPlay.runner(p.carrier) {
                nflFollow("play.scorer."+runner)
            }
            if !p.pickSix && Self.late(m) && m.score[side] < m.score[1-side] && m.score[side]+6 > m.score[1-side] {
                nflFollow("extra.lateScore")
            } else if !p.returning && !p.pickSix && detail != "runOT" {
                if p.carrier == -1 { nflFollow("extra.qbScore") }
                else if drive.valid && Bool.random() { nflFollow("call.driveTD."+String(drive.plays+1)) }
                else if p.handoff { nflFollow("extra.runTD."+String(p.gained)) }
            }
            return
        }
        if miss { nflMiss(p,match:m); return }
        if result == .pick {
            if p.returnSafety { effect("ref.safety",0.22); call("safety",rank:4); return }
            reaction("pickVoices")
            if !m.tryPlay {
                nflPickResult(p)
                let key = pickAnalysis(p,match:m)
                analysis(available("extra."+key) ? key:"badPass")
            }
            announce(["pa."+location(1-side)+"Pick."+String(defense)])
            return
        }
        if result == .fumble || result == .recovered {
            if p.outOfBounds && result == .recovered { extra("lostOut",rank:3); return }
            if result == .fumble {
                call("recoverDefense",team:defense,rank:4)
                reaction("fumbleVoices")
                announce(["pa."+location(1-side)+"Recover."+String(defense)])
                if p.caught && !m.tryPlay { analysis("lostCatch") }
                else if !m.tryPlay, let key = fumbleAnalysis(p) { analysis(key) }
            } else { call("recover",team:attack,rank:4) }
            return
        }
        if m.tryPlay { call(result == .sack ? "trySack":"tryRunFail",rank:3); return }
        if stopped && Bool.random() { effect("whistle",0.13) }
        if p.returning {
            if result == .touchback { announce(["pa.takeover."+String(attack)]) }
            else if result == .kickOut { call("kickOut",rank:3); effect("ref.kickOut",0.18) }
            else if p.ballSpot.x <= 300 { effect("ref.safety",0.22); call("safety",rank:4) }
            else { returnStop(p,stopped:stopped) }
            return
        }
        if mark <= 0 {
            effect("ref.safety",0.22)
            if result != .sack || !extra("qbSafety",rank:4) { call("safety",rank:4) }
            analysis("safety")
            return
        }
        if p.tookKnee { call("kneel",rank:3); return }
        if result == .sack {
            if m.downs == 4 && extra("fourthSack",rank:3) {
                effect("field.stopTalk",0.16)
            } else if let i = p.tackler, nflPlay.defenders.indices.contains(i),
                      say(["play.sack."+nflPlay.defenders[i]],rank:3) {
                effect("field.sackTalk",0.16)
                if side != home { reaction("fansSack") }
                if m.downs < 4 { analysis(m.exactLine == 100 ? "goalSack":"protection") }
            } else if Bool.random() && call("sack",team:defense,rank:3) {
                effect("field.sackTalk",0.16)
                if side != home { reaction("fansSack") }
                if m.downs < 4 {
                    if m.exactLine == 100 { analysis("goalSack") }
                    else if Bool.random() { analysis("protection") }
                    else { analyze("boothSack") }
                }
            } else if p.scheme == 0 && p.ticks <= 120 && extra("blitzStop",rank:3) {
                effect("field.sackTalk",0.16)
                if m.downs < 4 { analysis("blitzSack") }
            } else {
                if p.ticks < 360 || !extra("longPressure",rank:3) {
                    call(p.carrier == -1 ? "sackRun":"sack",rank:3)
                }
                if m.downs < 4 {
                    if mark <= 1.5 { analysis("sackOne") }
                    else if p.ticks >= 360 { analysis("lateSack") }
                    else { analyze("boothSack") }
                }
            }
            let qb = "pa.sacked."+nflPlay.qb
            var parts = [available(qb) ? qb:"pa.sack"]
            if let i = p.tackler, nflPlay.defenders.indices.contains(i) {
                let name = nflPlay.defenders[i]
                if available("pa.sacker."+name) { parts = ["pa.sacker."+name] }
                else if available(qb) && available("pa.by."+name) { parts.append("pa.by."+name) }
            }
            let loss = "pa.sackLoss."+String(-p.gained)
            if available(loss) { parts.append(loss) }
            announce(parts)
            return
        }
        let converted = mark >= m.exactLine && mark < 99.95
        if converted {
            nflFirst(p,match:m,mark:mark,stopped:stopped)
            if p.handoff && p.gained >= 15 { reaction("runVoices") }
            else { effect(p.caught && p.gained >= 15 ? "field.passTalk":"field.firstTalk",0.16) }
            if side == home && venue == attack && Bool.random() {
                effect("fans."+String(attack),0.16)
            }
        } else if down == 4 {
            if p.outOfBounds && !p.caught { call("out4",rank:3) }
            else if !p.handoff || !extra("fourthRunStop",rank:3) { call("turnover",rank:3) }
            effect("field.stopTalk",0.17)
            return
        } else if stopped && !p.outOfBounds {
            nflTackle(p,match:m,mark:mark)
            if p.impact != nil && side != home { reaction("fansHit") }
            else { effect(p.impact == nil ? "field.tackleTalk":"field.hitTalk",0.14) }
        }
        if !converted && p.outOfBounds && !p.caught && p.gained == 0 { call("outZero",rank:3) }
        if stopped || p.outOfBounds {
            nflPA(p,match:m,mark:mark,converted:converted)
            if p.handoff && (-6 ... -1).contains(p.gained) { analysis("runLoss") }
            else if p.caught {
                if p.gained >= 30 && yardsAfterCatch(p) >= 20 { analysis("longYAC") }
                else if contactAtRelease { analysis("throwHit") }
                else if ["out1","out2"].contains(routeName(p)) { analysis("outRoute") }
                else if routeName(p) == "drag" && (2...4).contains(p.scheme) &&
                    [0,1,3].contains(p.carrier ?? -1) { analysis("dragZone") }
            }
        }
    }

    func nflFirst(_ p: PassingDrill,match m: Match,mark: Double,stopped: Bool) {
        let y = p.gained, spot = Int(mark.rounded())
        if y >= 40 && mark >= 99 && call("close40",rank:3) { return }
        if down == 4 && mark < 90 && call("fourthWon",rank:3) { return }
        if p.outOfBounds && p.handoff {
            if (20...39).contains(y) && atYard("out20",spot) { return }
            if (10...29).contains(y) && atYard("out10",spot) { return }
        }
        if down >= 3 && Bool.random() && call("convertGain."+String(y)+"."+String(down),rank:3) { return }
        if stopped && !p.outOfBounds {
            if snapState.cut && extra("jukeFirst",rank:3) { return }
            if (10...19).contains(y) && Bool.random() && atYard("first10",spot) { return }
            if (20...39).contains(y) && Bool.random() && call("bigFirst",rank:3) { return }
            if y >= 40 && (atYard("huge",spot) || (p.caught && extra("hugePass",rank:3))) { return }
        }
        if Bool.random() && call("firstGain."+String(y),rank:3) { return }
        if !call("firstTackle",team:team,rank:3) { call("first",rank:3) }
    }

    func nflTackle(_ p: PassingDrill,match m: Match,mark: Double) {
        let y = p.gained, yard = Int(mark.rounded())
        if (2...3).contains(down) && p.handoff && (1...9).contains(y) &&
            m.exactLine < 100 && m.exactLine-mark <= 1 && call("runShort",rank:3) { return }
        if let i = p.tackler, nflPlay.defenders.indices.contains(i) {
            let suffix = "."+nflPlay.defenders[i]
            if y < 0 && say(["play.loss"+suffix],rank:3) { return }
            if y >= 0 && m.defenderStats(i,team:1-m.side).tackles == 0 &&
                say(["play.firstStop"+suffix],rank:3) { return }
            if m.quarter <= 3 && (1...4).contains(y) {
                if p.handoff && down <= 2 && say(["play.runStop"+suffix],rank:3) { return }
                if say(["play.stop"+suffix],rank:3) { return }
            }
        }
        if y < 0 {
            if !atYard("behind",yard) { call("loss",rank:3) }
            return
        }
        let nextDown = m.ot || m.clock > p.clockSeconds
        if y == 0 {
            if !nextDown || down != 3 || !p.handoff || !extra("thirdStop",rank:3) { call("noGain",rank:3) }
            return
        }
        if nextDown && m.exactLine < 100 {
            if down == 3 && (5...10).contains(Int((m.exactLine-mark).rounded())) &&
                (1...13).contains(y) && atYard("fourthLong",yard) { return }
            if down == 1 && p.handoff && Bool.random() && call("firstRun."+String(y),rank:3) { return }
            if Bool.random() && call("tackleGain."+String(y)+"."+String(down),rank:3) { return }
        }
        if p.handoff {
            if (4...9).contains(y) && atYard("rush4",yard) { return }
            if (7...9).contains(y) && atYard("rush7",yard) { return }
            if y <= 9 && extra(y <= 3 ? "rushSmall":(y <= 6 ? "rushMed":"rushGood"),rank:3) { return }
        }
        _ = atYard("mark",yard)
    }

    // Select only complete announcements. A spot tagged "own" cannot play on
    // the opposing half, and a down call cannot announce a conversion as a stop.
    func nflPA(_ p: PassingDrill,match m: Match,mark: Double,converted: Bool) {
        let y = p.gained, yard = Int(mark.rounded())
        let distance = min(yard,100-yard)
        var actions = [String]()
        if let i = p.carrier, nflPlay.targets.indices.contains(i) {
            if p.caught { actions.append("pa.complete."+nflPlay.targets[i]) }
            else if p.handoff { actions.append("pa.rush."+nflPlay.targets[i]) }
        } else if p.carrier == -1 && y > 0 { actions.append("pa.scramble."+nflPlay.qb) }
        if !p.outOfBounds, let i = p.tackler, nflPlay.defenders.indices.contains(i) {
            actions.append("pa.stop."+nflPlay.defenders[i])
        }
        let base = (p.outOfBounds ? "pa.out.":"pa.tackle.")+String(distance)
        if yard < 50 { actions.append(base+".2") }
        actions.append(base+".1")
        if m.clock > p.clockSeconds || m.ot {
            if converted {
                actions.append("pa.first."+String(team))
                if mark >= 90 { actions.append((offense == home ? "pa.goalAt.":"pa.firstAndGoal.")+String(distance)) }
                else if offense == home { actions.append("pa.firstAt."+String(distance)) }
            } else if m.exactLine < 100 {
                let kind = y > 0 ? "gain":(y == 0 ? "noGain":"loss")
                let pair = String(abs(y))+"."+String(down+1)
                if y > 0 {
                    let remaining = max(1,Int((m.exactLine-mark).rounded()))
                    actions.append("pa.distance."+pair+"."+String(remaining))
                }
                actions.append("pa."+kind+"."+pair)
                actions.append("pa.next."+String(down+1))
            }
        }
        if Bool.random(), let key = actions.filter(available).randomElement() {
            later(0.55) { $0.announce([key]) }
        }
    }
}

// MARK: - Exhibition broadcast context

private extension CollegeAudio {
    enum Previous { case none, run, catchMade, sack, incomplete }
    struct Drive {
        var start: Double?
        var plays = 0
        var valid = true
        var movedChains = false
        mutating func count(_ before: Match) {
            if plays == 0 { start = before.exactBall }
            plays += 1
        }
        func summary(including m: Match) -> [String] {
            guard valid else { return [] }
            let count = plays+1, yards = Int((100-(start ?? m.exactBall)).rounded())
            let both = "drive."+String(count)+"."+String(yards)
            let byPlays = "plays."+String(min(18,count)), byYards = "yards."+String(yards)
            if count <= 2 { return [count == 1 ? "quickTD":"twoTD",byPlays,byYards] }
            return [both,byPlays,byYards]
        }
    }
    struct SnapState {
        var caughtX = 0.0, depth = 0.0
        var escaped = false, cut = false, open = false
        var marker = false, daylight = false, runDirection = false, rolled = false
        var lastTruck = -100
    }

    // One record per resolved down. No counting on the play selection screen,
    // repeated frames, audibles, instant replays, kickoffs or conversion tries.
    func record(_ old: Match,_ m: Match,play p: PassingDrill?,kick: SpecialTeams?) {
        let side = old.side
        let change = m.side != side || m.stage == .receive || old.stage == .receive ||
            (m.ot && (m.quarter != old.quarter || m.otHalf != old.otHalf))
        afterFourthStop = false
        if old.stage == .scrimmage {
            let made = m.score[side]-old.score[side] == 6
            let goal = old.quarter == 4 && m.clock == 0 || old.ot && old.otHalf == 1
            let scorer = made ? side:1-side
            lastPlayTD = (made || p?.pickSix == true || kick?.outcome == .touchdown) && goal &&
                old.score[scorer] <= old.score[1-scorer] && m.score[scorer] > m.score[1-scorer]
            var recap: String?
            if let k = kick {
                if k.punt && k.outcome != .blocked {
                    recap = drive.valid && drive.plays == 3 && !drive.movedChains && old.downs == 4 ? "threeOut":"lastPunt"
                } else if !k.punt { recap = k.outcome == .good ? "lastFG":"lastMiss" }
            } else if let p {
                drive.count(old)
                if p.result == .pick { recap = p.pickSix ? "lastSix":"lastPick" }
                else if p.result == .fumble { recap = "lastFumble" }
                else if made { recap = "lastTD" }
                else if old.downs == 4 && old.exactBall+p.exactGain < old.exactLine && old.exactBall+p.exactGain > 0 {
                    recap = old.exactBall < 50 ? "lastOwn":"lastOpp"
                    afterFourthStop = m.side != side && m.stage == .scrimmage && m.quarter == old.quarter
                }
                if m.downs == 1 && !change { drive.movedChains = true }
                if p.result == .sack { priorPlay = .sack }
                else if p.result == .miss || p.result == .breakup || p.result == .out { priorPlay = .incomplete }
                else if p.caught { priorPlay = .catchMade }
                else if p.handoff || p.carrier == -1 { priorPlay = .run }
                else { priorPlay = .none }
            }
            if pro {
                history.lastReceiver = !change && p?.caught == true ? nflPlay.runner(p?.carrier):nil
                if made && old.quarter <= 2 && (p?.handoff == true || p?.carrier == -1) { history.runTD = true }
                let turnover = p?.result == .pick || p?.result == .fumble
                if turnover { history.clean = false }
                if change || m.tryPlay {
                    history.consecutiveTDs[side] = made ? history.consecutiveTDs[side]+1:0
                }
                let points = m.score[side]-old.score[side]
                if old.quarter == 5 && old.otHalf == 0 && m.quarter == 5 && m.otHalf == 1 {
                    history.otFirst = points == 3 ? "otField":(points == 0 ? (turnover ? "otSteal":"otStop"):nil)
                }
                if m.stage == .final, let kick, !kick.punt {
                    let before = old.score[side]-old.score[1-side]
                    if kick.outcome == .good && (-2...0).contains(before) && m.score[side] > m.score[1-side] {
                        history.finish = "walkKick"
                    } else if kick.outcome == .short && (-3 ... -1).contains(before) && old.quarter == 4 {
                        history.finish = "finalShort"
                    }
                }
                if points == 3 && Self.late(m) { history.shortFG = m.score[side]-m.score[1-side] }
            }
            if let recap { previous[side] = recap }
            else if pro && change { previous[side] = nil }
        }
        if change || old.tryPlay || m.tryPlay {
            if pro {
                history.lastReceiver = nil
                if old.stage == .receive && m.stage != .scrimmage { history.shortFG = nil }
            }
            drive = Drive(); priorPlay = .none
            newDrive = true; lastMiss = false; red = false
        }
        if m.quarter != old.quarter && (m.quarter == 3 || m.ot) { previous = [nil,nil] }
        if m.stage == .scrimmage && old.stage == .receive { drive = Drive() }
    }
    static func late(_ m: Match) -> Bool { m.quarter == 4 && m.clock <= 120 }
    static func tryCall(_ m: Match) -> String {
        let delta = m.score[m.side]-m.score[1-m.side]
        if m.quarter == 6 && m.otHalf == 0 { return "otTwo" }
        if m.quarter == 6 && m.otHalf == 1 && delta == 0 { return "tiedTwo" }
        if m.quarter == 5 && m.otHalf == 1 && delta == -2 { return "forceOT" }
        if m.quarter == 5 && m.otHalf == 1 && delta == -1 { return "trailTwo" }
        return m.quarter <= 2 ? "earlyTwo":"two"
    }
    static func fourthCall(_ m: Match) -> String {
        if m.exactBall <= 1 && m.quarter < 4 { return "ownOne" }
        if m.exactBall < 20 { return "deepFourth" }
        if (47...53).contains(m.ball) { return "midFourth" }
        if m.exactBall < 47 { return "ownFourth" }
        return m.distance >= 8 ? "longFourth":"goFourth"
    }
    static func followUp(_ m: Match,_ prior: Previous) -> String? {
        let medium = (4...7).contains(m.distance)
        switch (m.downs,prior) {
        case (2,.sack): return "secondSack"
        case (3,.sack): return "thirdSack"
        case (3,.incomplete): return "thirdMiss"
        case (2,.catchMade) where medium: return "secondPass"
        case (2,.run) where medium: return "secondRun"
        case (3,.run) where medium: return "thirdRun"
        case (3,.run) where m.distance <= 3: return "thirdShortRun"
        case (3,.catchMade) where m.distance <= 3: return "thirdShortPass"
        default: return nil
        }
    }
    static func formationCall(_ formation: Int) -> String? {
        switch formation {
        case 4,9: return "empty"
        case 5: return "bunch"
        case 3,8: return "pistol"
        default: return nil
        }
    }

    // All field coordinates are in the offense's frame, even after a flip.
    static func passLane(_ y: Double) -> String { y > 296 ? "L":(y < 184 ? "R":"M") }
    func releaseCall(_ p: PassingDrill,target: Point,depth: Double) -> String? {
        let lane = Self.passLane(target.y)
        if target.x >= PassingDrill.goal {
            return depth <= 20 && p.releasedAt <= 90 ? "goalThrow":nil
        }
        if depth >= 25, let m = context, Self.late(m), m.score[m.side] < m.score[1-m.side] { return "lateDeep" }
        if p.qb.velocity.length > 1.1 && abs(p.qb.pos.y-p.takeoff.y) > 35 { return "onMove" }
        if depth >= 25 && p.mode == .bullet { return "bullet"+lane }
        if depth >= 25 && p.mode == .lob { return "lob"+lane }
        if p.intended == 2 && (12...25).contains(depth) { return "teTarget" }
        if p.intended == 4 && (8...15).contains(depth) { return "rbTarget" }
        if p.releasedAt <= 65 && (8...20).contains(depth) { return "quick" }
        if (12...25).contains(depth) { return "mid"+lane }
        return nil
    }
    func readRunner(_ p: PassingDrill) {
        let spot = p.ballSpot, age = p.ticks-runStart
        if p.interceptor != nil {
            guard age >= 40, !p.pickTouchback else { return }
            if !room { room = true; call("pickReturn") }
            if !snapState.daylight && p.pickYards >= 20 && p.chaseMotion.count == 11 && p.wrap == nil &&
                p.chaseMotion.indices.allSatisfy({ p.pursuer($0).pos.x > spot.x+25 }) {
                snapState.daylight = true; extra("pickBreak",rank:2)
            }
            return
        }
        if p.handoff && !p.returning && !snapState.runDirection && spot.x >= p.scrimmage-15 {
            snapState.runDirection = true
            let lane = spot.y-p.takeoff.y
            if abs(lane) <= 38 {
                if pro { extra("inside") }
                else if Bool.random() { spotCall("goMiddle",rank:1) } else { extra("inside") }
            } else if !pro && PassingDrill.goal-spot.x <= 120 { spotCall("goEdge",rank:2) }
            else { extra(lane > 0 ? "outsideL":"outsideR") }
        }
        if p.carrier == -1 && !p.returning && !room {
            if spot.x >= p.scrimmage {
                room = true; call("rushLine")
            } else if !snapState.rolled && PassingDrill.goal-spot.x < 120 && p.scrimmage-spot.x < 30 {
                snapState.rolled = true; extra("scrambleGoal")
            }
        }
        if !pro && !snapState.marker && !p.returning && !p.caught, let m = context,
           !m.tryPlay && m.exactLine < 100 && spot.x >= 300+m.exactLine*20 {
            snapState.marker = true
            if p.carrier == -1 { extra("qbMarker",rank:2) } else { call("first",rank:2) }
        }
        guard age >= 45, p.wrap == nil, !snapState.daylight else { return }
        if spot.x > p.scrimmage+240 && !p.returning && p.coverage.allSatisfy({ $0.pos.x < spot.x-25 }) &&
            p.front.allSatisfy({ $0.rusher.pos.x < spot.x }) {
            snapState.daylight = true
            if pro, let runner = nflPlay.runner(p.carrier), say(["play.breakaway."+runner],rank:2) { return }
            extra("breakaway",rank:2)
        } else if !room && p.coverage.allSatisfy({ ($0.pos-spot).length > 110 }) {
            room = true; call("room")
        }
    }
    func catchCall(_ p: PassingDrill,index: Int) -> String? {
        let spot = p.ballSpot, length = (spot.x-p.scrimmage)/20
        let route = p.routes.indices.contains(index) ? p.routes[index].name:""
        let middle = Self.passLane(spot.y) == "M"
        if let m = context, !m.tryPlay && m.downs == 4 && spot.x >= 300+20*m.exactLine {
            return spot.x >= 500+20*m.exactLine ? "fourthBig":"fourthCatch"
        }
        if p.catchHigh { return length >= 30 ? "leapDeep":nil }
        if PassingDrill.goal-spot.x <= 70 { return "nearGoal" }
        if length >= 30 { return snapState.open ? "wideCatch":"deepCatch" }
        if p.coverage.filter({ ($0.pos-spot).length <= 32 }).count >= 2 { return "traffic" }
        if abs(spot.y-240) >= 153 { return "boundary" }
        if priorPlay == .incomplete && Bool.random() { return "rebound" }
        if !Bool.random() { return nil } // Retain player names and generic variations.
        if index == 4 {
            if length < 0 { return "checkdown" }
            return middle && length <= 10 ? "backMiddle":"back"
        }
        if index == 2 {
            if route == "corner" { return "corner" }
            if (0...5).contains(length) && p.scrimmage < 1900 { return "tightShort" }
            return "tight"
        }
        if route == "quick_slant" && length <= 12 { return "slant" }
        if route == "out1" || route == "out2" { return "quickOut" }
        if route == "dig1" && middle { return "quickIn" }
        if route.contains("comeback") { return "comeback" }
        if ["deep_over","drag","mesh_low","mesh_high"].contains(route) { return "cross" }
        if (15...29).contains(length) { return "mediumCatch" }
        if length <= 8 && p.releasedAt <= 90 { return "quickCatch" }
        return nil
    }
    func missCall(_ p: PassingDrill,match m: Match) -> String? {
        if p.defenseTip {
            if snapState.depth+m.exactBall >= 100 { return "zoneSwat" }
            if m.downs == 3 { return "thirdSwat" }
            if m.downs == 1 { return "firstSwat" }
            return nil
        }
        if p.missedPick { return "nearPick" }
        if p.threwAway { return "discard" }
        if p.crowdDrop { return "drop" }
        if p.result == .out { return "outMiss" }
        if pressured { return "hurryMiss" }
        // Only a targeted throw without a tip has a reliable short/long miss.
        if p.deflections.count == 0, let index = p.intended, p.receivers.indices.contains(index) {
            let delta = p.landing-p.receivers[index].pos
            if abs(delta.y) < 32 && abs(delta.x) > 30 { return delta.x > 0 ? "longMiss":"shortMiss" }
        }
        return snapState.depth >= 25 ? "deepMiss":nil
    }
    func pickCall(_ p: PassingDrill) -> String? {
        if context?.ot == true { return "otPick" }
        guard let point = p.interceptionSpot, p.deflections.count == 0 else { return nil }
        if point.x >= PassingDrill.goal { return "zonePick" }
        let nearby = p.coverage.filter { ($0.pos-point).length < 48 }.count
        if nearby >= 3 { return "trafficPick" }
        if nearby == 2 && p.receivers.contains(where:{ ($0.pos-point).length < 35 }) { return "pickDouble" }
        return p.mode == .bullet ? "bulletPick":nil
    }
    func pickAnalysis(_ p: PassingDrill,match m: Match) -> String {
        if m.ot { return "badOT" }
        if contactAtRelease { return "badHit" }
        if weather == 1 { return "badRain" }
        if weather == 2 { return "badSnow" }
        return p.mode == .lob && snapState.depth >= 15 ? "badLob":"badPass"
    }
    func fumbleAnalysis(_ p: PassingDrill) -> String? {
        if weather == 1 { return "wetFumble" }
        if weather == 2 { return "snowFumble" }
        if p.result == .recovered { return "ownFumble" }
        if p.returning { return "kickFumble" }
        if p.carrier == 4 { return "rbFumble" }
        return p.caught && p.carrier != 2 ? "wrFumble":nil
    }
}

extension CollegeAudio {
    // A CPU-only segment has no individual live play data. Do not carry a
    // previous human possession or manufacture a recap across the gap.
    func skippedSnap(_ old: Match,_ m: Match) {
        guard game else { return }
        previous = [nil,nil]; drive = Drive()
        if pro { history = NFLHistory() }
        drive.valid = old.side != m.side || m.stage == .receive || m.otHalf != old.otHalf
        context = nil; priorPlay = .none; lastPlayTD = false; afterFourthStop = false
        newDrive = true; red = false; lastMiss = false; closingMiss = false
    }
}

private extension CollegeAudio {
    func score(_ p: PassingDrill,match m: Match,team id: Int) {
        let scorer = p.pickSix ? 1-m.side:m.side
        let tied = m.score[scorer]+6 == m.score[1-scorer]
        let directCatch = p.caught && snapState.caughtX >= PassingDrill.goal
        var detail: String?
        if p.pickSix { detail = Bool.random() ? "six":nil }
        else if !p.returning {
            if directCatch { detail = snapState.open ? "openScore":"endCatch" }
            else if !p.caught && m.exactBall >= 95 { detail = "shortScore" }
            else if snapState.daylight && !p.caught { detail = "breakScore" }
        }
        // Keep school-specific calls in rotation alongside descriptive ones.
        let kind = p.pickSix ? "pickSix":(p.returning ? "score":(p.caught ? "passTD":"rushTD"))
        if !p.pickSix && !p.returning && detail == nil && Int.random(in:0..<4) == 0 {
            call(kind,rank:4)
            stadiumScore(id)
        } else {
            touchdown(id,kind:kind,detail:detail)
        }
        if p.pickSix { analysis("pickScore"); return }
        if p.returning {
            let yards = "kickYards."+String(min(100,p.returnYards))
            if m.quarter == 1 && m.clock == m.duration && m.score == [0,0] && m.side == home {
                analysis("openKickScore")
            } else { analysis(available("extra."+yards) ? yards:"kickScore") }
            return
        }
        let recaps = drive.summary(including:m).filter { available("extra."+$0) }
        let route = routeName(p)
        if tied { analysis("tieScore") }
        else if p.caught && p.carrier == 4 && route == "wheel" { analysis("wheelScore") }
        else if !recaps.isEmpty && (drive.plays < 2 || drive.plays >= 9 || Bool.random()) {
            let key = recaps.count > 1 && Int.random(in:0..<3) == 0 ? recaps[1]:recaps[0]
            analysis(key)
        } else if p.caught {
            if p.carrier == 2 { analysis("teScore") }
            else if p.carrier == 4 { analysis("rbScore") }
            else { analysis(yardsAfterCatch(p) >= 20 ? "yacScore":"wrScore") }
        } else if p.handoff {
            if p.gained >= 70 { analysis("rush70") }
            else if p.gained >= 40 { analysis("rush40") }
            else if p.gained >= 20 { analysis("rush20") }
            else { analysis("runScore") }
        } else if let key = recaps.first { analysis(key) }
    }
    func routeName(_ p: PassingDrill) -> String {
        guard let index = p.carrier, p.routes.indices.contains(index) else { return "" }
        return p.routes[index].name
    }
    func yardsAfterCatch(_ p: PassingDrill) -> Double {
        guard p.caught, snapState.caughtX > 0 else { return 0 }
        return (min(PassingDrill.goal,p.ballSpot.x)-snapState.caughtX)/20
    }
    func sack(_ p: PassingDrill,match m: Match) {
        let quick = p.ticks <= 120
        if !m.tryPlay && Self.late(m) && abs(m.score[0]-m.score[1]) <= 8 { extra("lateSacked",rank:3) }
        else if p.scheme == 0 && quick { extra("blitzStop",rank:3) }
        else if p.ticks >= 360 && abs(p.qb.pos.y-p.takeoff.y) < 50 { extra("longPressure",rank:3) }
        else if pressured && Bool.random() { extra("pressureSack",rank:3) }
        else { call(p.carrier == -1 ? "sackRun":"sack",rank:3) }
        if offense != home && Bool.random() { reaction("fansSack") }
        else { effect("field.sackTalk",0.16) }
        guard !m.tryPlay, m.downs < 4 else { return }
        if m.downs == 3 && m.distance >= 13 { analysis(p.scheme == 0 ? "blitzSack":"longSack") }
        else if m.exactBall+p.exactGain <= 1.5 { analysis("sackOne") }
        else if m.downs <= 2 && Double(m.distance)-p.exactGain >= 15 { analysis("bigSack") }
        else if p.ticks >= 360 { analysis("lateSack") }
        else if p.ticks <= 180 && (p.tackler == 7 || p.tackler == 10) { analysis("earlySack") }
        else if (180...300).contains(p.ticks) { analysis("sackTwo") }
        else if !pressured && p.ticks > 165 { analyze("boothSack") }
    }
    static func firstCall(yards: Int,down: Int,beyond: Double,stopped: Bool) -> String? {
        guard stopped else { return nil }
        if (20...39).contains(yards) { return "bigFirst" }
        if down == 3 && beyond >= 4 { return "bigThird" }
        return nil
    }
    func firstDown(_ p: PassingDrill,match m: Match,stopped: Bool) {
        let mark = m.exactBall+p.exactGain, yards = p.gained
        // A short live catch call must not suppress a confirmed first down.
        if let key = Self.firstCall(yards:yards,down:m.downs,beyond:mark-m.exactLine,stopped:stopped) {
            if !call(key,rank:3) { call("first",rank:3) }
        } else if p.outOfBounds && boundary(p,match:m,mark:mark) { return }
        else if stopped && m.downs == 4 { extra("fourthMade",rank:3) }
        else if stopped && yards >= 40 && Bool.random() && atYard("huge",Int(mark.rounded())) { return }
        else if stopped && yards >= 40 { extra(p.caught ? "hugePass":"hugeRun",rank:3) }
        else if stopped && mark >= 98.5 { extra("firstGoal",rank:3) }
        else if stopped && snapState.cut { extra("jukeFirst",rank:3) }
        else if stopped && p.carrier == -1 && (1...5).contains(yards) { spotCall("qbShort") }
        else if stopped && m.downs == 3 && atYard("third",Int(mark.rounded())) { return }
        else if stopped && m.downs < 3 && Bool.random() && atYard("first",Int(mark.rounded())) { return }
        else if stopped && p.carrier == -1 && yards >= 6 { extra(yards >= 16 ? "longQB":"firstQB",rank:3) }
        else if stopped && !p.caught && (10...19).contains(yards) { call("firstRush",rank:3) }
        else if !stopped || !call("firstTackle",team:team,rank:3) { call("first",rank:3) }
    }
    func stop(_ p: PassingDrill,match m: Match,remaining: Double) {
        let y = p.gained, stats = m.stats[m.side]
        let rb = stats.rush-stats.qbRush-(stats.sackYards ?? 0)
        if p.handoff && (-6 ... -1).contains(y) && rb >= 100 && rb+y < 100 { extra("rbUnder",rank:3) }
        else if p.handoff && (-5 ... -1).contains(y) && rb+y > 100 && m.downs <= 2 { extra("rb100",rank:3) }
        else if p.handoff && y == 0 && m.exactLine == 100 && (1...3).contains(down) {
            extra(down == 3 ? "goalStop":"goalStop"+String(down),rank:3)
        } else if spotStop(p,match:m,remaining:remaining) { return }
        else if down == 3 && y == 0 { extra("thirdStop",rank:3) }
        else if remaining > 0 && remaining < 0.6 { extra("inches",rank:3) }
        else if down == 3 && remaining <= 2 { call("thirdShort",rank:3) }
        else if down == 3 && y >= 0 { extra("thirdFail",rank:3) }
        else if y < 0 { if p.caught { extra("lossCatch",rank:3) } else { call("loss",rank:3) } }
        else if y == 0 { call("noGain",rank:3) }
        else if p.carrier == -1 && y <= 10 { extra(y <= 4 ? "shortQB":"medQB",rank:3) }
        else if p.caught && y <= 6 { extra(y <= 3 ? "catchSmall":"catchMed",rank:3) }
        else if p.handoff && (1...9).contains(y) && Bool.random() {
            extra(y <= 3 ? "rushSmall":(y <= 6 ? "rushMed":"rushGood"),rank:3)
        } else if p.caught && (6...10).contains(y) { call("mediumGain",rank:3) }
        else if (1...5).contains(y) { call("shortGain",rank:3) }
        else { call("tackle",rank:3) }
    }
    func breakdown(_ p: PassingDrill,match m: Match,converted: Bool) {
        let y = p.gained, stats = m.stats[m.side]
        let rb = stats.rush-stats.qbRush-(stats.sackYards ?? 0)
        if p.carrier == -1 {
            if converted && stats.qbRush < 100 && stats.qbRush+y >= 100 { analysis("qb100") }
            return
        }
        if p.handoff {
            let lead = m.score[m.side]-m.score[1-m.side]
            if (5...25).contains(y) && rb < 100 && rb+y >= 100 && (1...24).contains(lead) { analysis("rbMark") }
            else if snapState.escaped && y >= 5 { analysis("broken") }
            else if y >= 41 { analysis("longRun") }
            else if y < 0 {
                if let i = p.tackler, p.pickup.indices.contains(i), p.pickup[i] == -1 && !p.blocked(i) {
                    analyze("boothLoss")
                } else { analysis("loss") }
            } else if y == 0 { analysis("stuff") }
            else if converted && Bool.random() { analysis("moved") }
            return
        }
        guard p.caught, let slot = p.carrier, stats.receiving.indices.contains(slot) else { return }
        let total = stats.receiving[slot], route = routeName(p), yac = yardsAfterCatch(p)
        let isWide = slot != 2 && slot != 4
        let left = m.exactLine-m.exactBall-p.exactGain
        if (30...50).contains(y) && total < 200 && total+y >= 200 { analysis("rec200") }
        else if m.quarter == 1 && !night && (10...30).contains(y) && total < 100 && total+y > 100 { analysis("rec100") }
        else if (1...40).contains(y) && !m.ot && m.clock-p.clockSeconds > 60 &&
            stats.yards < 300 && stats.yards+y >= 300 { analysis(night ? "qb300Night":"qb300Day") }
        else if y >= 10 && m.quarter <= 2 && stats.yards < 200 && stats.yards+y > 200 { analysis("qb200") }
        else if y >= 30 && yac >= 20 && isWide && route == "drag" { analysis("dragYac") }
        else if y >= 30 && yac >= 20 && isWide && ["mesh_low","mesh_high","deep_over"].contains(route) { analysis("crossYac") }
        else if y >= 30 && yac >= 20 && m.quarter <= 2 { analysis("bigYac") }
        else if m.downs == 3 && m.distance >= 5 && !converted && left <= 2 && yac <= 2 { analysis("shortYac") }
        else if p.scheme == 0 && slot == 4 && snapState.caughtX-p.scrimmage <= 140 { analysis("hotBack") }
        else if p.scheme == 0 && !contactAtRelease && Bool.random() { analysis("beatBlitz") }
        else if (-6 ... -1).contains(y) { analysis("passLoss") }
        else if y == 0 { analysis("passZero") }
        else if slot == 2 && !converted && y <= 5 && yac <= 1 { analysis("tightStop") }
        else if route == "hitch" && isWide && yac >= 5 && converted { analysis("hitchYAC") }
        else if y > 0 && Int.random(in:0..<3) == 0 {
            if slot == 4 { analysis("rbCatch") }
            else if slot == 2 { analysis("teCatch") }
            else if route == "hitch" { analysis("hitch") }
            else if route.contains("slant") { analysis("shortSlant") }
            else if slot == 1 && [0,2,3,4,6,8].contains(p.formation) { analysis("slotCatch") }
            else { analysis("wrCatch") }
        }
    }
    static func puntSpot(_ spot: Int) -> String? {
        let yard = min(spot,100-spot)
        let near = yard <= 3 ? 2:Int((Double(yard)/5).rounded())*5
        guard (1...99).contains(spot), abs(near-yard) <= 1, near < 50 else { return nil }
        return (spot < 50 ? "puntOpp.":"puntOwn.")+String(near)
    }
    func fieldGoal(_ outcome: SpecialTeams.Outcome,match m: Match) {
        let pat = m.stage == .conversion, made = outcome == .good
        let distance = 117-m.ball, tied = m.score[0] == m.score[1]
        if !made && !pat && m.ot && tied && m.quarter <= 6 {
            extra(m.otHalf == 0 ? "otMissFirst":"otMissSecond",rank:3)
        } else {
            call(made ? (pat ? "pat":"good"):(pat ? "patMiss":"noGood"),rank:3)
        }
        if made { effect("ref.good",0.13) }
        guard !pat else { return }
        if made {
            if m.side == home { reaction("kickFans") }
            if m.ot && m.otHalf == 0 && tied { analysis("otFG") }
            else if distance >= 50 { analysis("longFG") }
            else if drive.valid && drive.plays == 1 { analysis("quickFG") }
            else if m.downs == 4 && m.distance == 1 { analysis("fourthOne") }
        } else if outcome == .post { analysis("missPost") }
        else if distance >= 58 && outcome == .short { analysis("missShort") }
        else if distance <= 29 { analysis("missChip") }
    }
}

// Yard-line banks contain whole sentences. Require an exact selector and
// fall back to a general call if no take exists on this side of midfield.
private extension CollegeAudio {
    @discardableResult
    func spotCall(_ key: String,rank: Int = 3) -> Bool {
        say(["spot."+key],rank:rank)
    }
    static func locationKey(_ key: String, yard: Int) -> String? {
        guard (1...99).contains(yard), yard != 50 else { return nil }
        return key+(yard < 50 ? ".own.":".def.")+String(min(yard,100-yard))
    }
    func atYard(_ key: String, _ yard: Int,rank: Int = 3) -> Bool {
        guard let group = Self.locationKey(key,yard:yard) else { return false }
        return spotCall(group,rank:rank)
    }
    static func secondDownKey(_ m: Match) -> String? {
        guard m.stage == .scrimmage && m.downs == 2 && m.exactLine < 100 &&
            m.exactLine-m.exactBall >= 1 else { return nil }
        let yard = Int(m.exactBall.rounded())
        guard yard > 0 && yard < 100 && yard != 50 else { return nil }
        return (yard < 50 ? "second.own.":"second.def.")+String(m.distance)+"."+String(min(yard,100-yard))
    }
    static func nextDownKey(_ m: Match,_ gain: Int,_ left: Double) -> String? {
        // These takes say both the gain and the remaining distance.
        guard (1...2).contains(m.downs), m.distance == 10, m.exactLine < 100,
            (1...9).contains(gain), left >= 1, gain+Int(left.rounded()) == 10 else { return nil }
        return "next."+String(m.downs+1)+"."+String(10-gain)
    }
    func boundary(_ p: PassingDrill,match m: Match,mark: Double) -> Bool {
        guard p.outOfBounds, !p.caught, !p.returning, !m.tryPlay else { return false }
        let yard = Int(mark.rounded()), y = p.gained
        if yard >= 90 && yard < 100 && p.tackler != nil && spotCall("pin."+String(100-yard)) { return true }
        if p.handoff && Self.late(m) && (4...7).contains(y) &&
            (1...8).contains(m.score[1-m.side]-m.score[m.side]) { return extra("lateOut",rank:3) }
        if y >= 40 { return atYard("rushHuge",yard) }
        if y >= 10 { return atYard("rushFar",yard) }
        return y >= 4 && atYard("rushOut",yard)
    }
    func fourthStop(_ p: PassingDrill,match m: Match) {
        let need = m.exactLine-m.exactBall
        if p.handoff {
            if p.gained == 0 && need < 1 && spotCall("fourthAndInches") { return }
            if p.gained == 0 && need >= 1 && m.distance == 1 && spotCall("fourthAndOne") { return }
            if p.gained == 1 && m.distance == 2 && spotCall("fourthAndTwo") { return }
        }
        if !extra(p.caught ? "fourthPassStop":"fourthRunStop",rank:3) { call("fourthShort",rank:3) }
    }
    func gangTackle(_ p: PassingDrill) -> Bool {
        guard p.tackler != nil, !p.outOfBounds else { return false }
        let point = p.ballSpot
        var count = 0
        for i in p.coverage.indices where !p.blocked(i) && p.motion[i].down == 0 {
            if (p.coverage[i].pos-point).length <= 22 { count += 1 }
        }
        for battle in p.front where battle.free && (battle.rusher.pos-point).length <= 22 { count += 1 }
        return count >= 2
    }
    func spotStop(_ p: PassingDrill,match m: Match,remaining: Double) -> Bool {
        guard !p.outOfBounds else { return false }
        let y = p.gained, yard = Int((m.exactBall+p.exactGain).rounded())
        if !p.caught && y < 0 {
            if y <= -10 && Bool.random() && spotCall("longLoss") { return true }
            if spotCall("loss."+String(-y)) { return true }
        }
        if snapState.cut && (1...10).contains(y) && spotCall(y <= 5 ? "afterCut":"afterCutMed") { return true }
        if gangTackle(p) {
            if m.downs == 3 { return spotCall("swarmThird") }
            return spotCall((1...3).contains(y) ? "swarmShort":"swarm")
        }
        guard m.exactLine < 100 && remaining >= 1 && (m.ot || m.clock > p.clockSeconds) else { return false }
        if m.downs == 3 {
            let need = Int(remaining.rounded())
            if (2...4).contains(need) && (4...13).contains(y) { return atYard("fourthShort",yard) }
            if (5...10).contains(need) && (1...13).contains(y) { return atYard("fourthLong",yard) }
        } else if let key = Self.nextDownKey(m,y,remaining), Bool.random() { return spotCall(key) }
        return false
    }
    func returnStop(_ p: PassingDrill,stopped: Bool) {
        let yard = Int(((p.ballSpot.x-300)/20).rounded())
        if p.outOfBounds && atYard("kickOut",yard) { return }
        guard stopped else { return }
        let fromEndZone = (p.kickoff?.received?.x ?? 300) < 300
        if fromEndZone && atYard("kickEZ",yard) { return }
        if !atYard("kick",yard) { call("returnStop",rank:3) }
    }
    func looseOut(_ p: PassingDrill,match m: Match) {
        let y = p.gained, short = m.exactBall+p.exactGain < m.exactLine
        var key = "lostOut"
        if y <= -11 { key = "fumbleHuge" }
        else if y <= -6 { key = "fumbleLarge" }
        else if y < 0 { key = "fumbleSmall" }
        else if m.downs < 4 && !m.tryPlay {
            if y == 0 { key = "fumbleZero" }
            else if y <= 5 && short { key = "fumbleGain" }
        }
        spotCall(key,rank:4)
        if m.downs < 4 && !m.tryPlay {
            analysis(m.downs == 3 && short ? "fumblePunt":"fumbleSideline",prefix:"spot.")
        }
    }
}

#if DEBUG && targetEnvironment(simulator)
extension CollegeAudio {
    private func checkEffects(_ group: String) {
        click()
        let clickSound = effects["click"]!
        click()
        precondition(effects["click"] === clickSound)
        precondition(player(last["click"]!,channel:"separate") !== clickSound)
        let choices = catalog.groups[group]!
        var used = Set<String>()
        for _ in choices {
            _ = effect("steps",0)
            precondition(used.insert(last[group]!).inserted)
        }
        precondition(used == Set(choices))
        let previous = last[group]
        _ = effect("steps",0)
        precondition(previous != last[group] && effects["steps"] != nil)
        // Warming and reuse must not consume a voice clip or a cooldown.
        precondition(voice == nil && recent.keys.allSatisfy { !used.contains($0) })
    }
    private func checkSituations() {
        var m = Match(minutes:3,receive:0)
        m.stage = .scrimmage; m.side = 0; m.ball = 25; m.line = 35
        precondition(Self.passLane(350) == "L" && Self.passLane(125) == "R" && Self.passLane(240) == "M")
        precondition(Self.puntSpot(6) == "puntOpp.5" && Self.puntSpot(65) == "puntOwn.35")
        precondition(Self.puntSpot(0) == nil && Self.puntSpot(50) == nil)
        precondition(Self.formationCall(3) == "pistol" && Self.formationCall(5) == "bunch")
        precondition(available("extra.rival.35.141") && available("extra.rainIntro"))
        precondition(available("spot.rival.61.62") && available("spot.rival.62.61"))
        precondition(Self.locationKey("first",yard:67) == "first.def.33")
        precondition(Self.locationKey("first",yard:33) == "first.own.33")
        precondition(Self.locationKey("first",yard:50) == nil)
        precondition(Self.nextDownKey(m,3,7.0) == "next.2.7")
        precondition(Self.nextDownKey(m,3,6.0) == nil)
        m.downs = 2; m.ball = 20; m.line = 21
        precondition(Self.secondDownKey(m) == "second.own.1.20" && available("spot.second.own.1.20"))
        m.downs = 1; m.ball = 25; m.line = 35
        precondition(call("bigFirst",rank:3))
        clearSpeech()
        var series = Drive()
        for _ in 0..<4 { series.count(m) }
        m.ball = 86; m.line = 96
        let recap = series.summary(including:m)
        precondition(recap.first == "drive.5.75" && available("extra.drive.5.75"))
        series.valid = false
        precondition(series.summary(including:m).isEmpty)
        m.downs = 2; m.ball = 90
        precondition(Self.followUp(m,.catchMade) == "secondPass")
        precondition(Self.followUp(m,.sack) == "secondSack")
        m.downs = 3
        precondition(Self.followUp(m,.incomplete) == "thirdMiss")
        m.downs = 4; m.ball = 1
        precondition(Self.fourthCall(m) == "ownOne")
        m.stage = .two; m.quarter = 5; m.otHalf = 1; m.score = [20,22]
        precondition(Self.tryCall(m) == "forceOT")
        m.score = [21,22]
        precondition(Self.tryCall(m) == "trailTwo")
        m.quarter = 6; m.otHalf = 0
        precondition(Self.tryCall(m) == "otTwo")
        m.otHalf = 1; m.score = [28,28]
        precondition(Self.tryCall(m) == "tiedTwo")
        GameDiagnostics.shared.event("AUDIO","verified bigFirst, drives, formations, pass lanes, punt spots and overtime")
    }
    func checkBundle() {
        precondition(Bundle.main.bundleIdentifier == "com.openbowl.heisman27")
        precondition(AVAudioSession.sharedInstance().category == .playback)
        let groups = catalog.groups
        precondition(groups["menu"]?.count == 57 && groups["title"]?.count == 1)
        let teams = groups.keys.filter { $0.hasPrefix("band.") }
        precondition(teams.count == 138 && teams.allSatisfy { groups["call.score." + String($0.dropFirst(5))] != nil })
        let ids = Set(groups.values.flatMap { $0 })
        precondition(ids.count == 8296 && catalog.samples.count == 8238)
        precondition(groups["call.bigFirst"] == ["CFB076285","CFB076286","CFB076287"])
        precondition(groups["call.first"]?.isEmpty == false)
        for yards in [20,27,39] {
            precondition(Self.firstCall(yards:yards,down:1,beyond:10,stopped:true) == "bigFirst")
        }
        precondition(Self.firstCall(yards:19,down:1,beyond:9,stopped:true) == nil)
        precondition(Self.firstCall(yards:40,down:1,beyond:30,stopped:true) == nil)
        precondition(Self.firstCall(yards:30,down:2,beyond:20,stopped:false) == nil)
        precondition(Self.firstCall(yards:14,down:3,beyond:4,stopped:true) == "bigThird")
        precondition(Self.newLeader([14,18],[20,18]) == 0)
        precondition(Self.newLeader([14,18],[14,21]) == nil)
        precondition(Self.newLeader([14,18],[18,18]) == nil)
        precondition(Self.newLeader([0,0],[0,3]) == nil)
        for id in ids {
            autoreleasepool {
                precondition((player(id)?.duration ?? 0) > 0, "Bad bundled audio: "+id)
            }
        }
        let test = CollegeAudio()
        test.setAudible(true)
        test.enter(.other); test.setField(true)
        precondition(!test.live && !test.effect("hands",0))
        test.enter(.exhibition)
        test.configure([141,35],home:1,venue:35,weather:1,light:1,wind:0)
        test.setField(true)
        precondition(test.climate != nil)
        test.checkEffects("steps")
        test.checkSituations()
        test.clearSpeech()
        let phrase = test.scoreParts([20,14])
        precondition(phrase == ["pa.winner.141","pa.wins.20","pa.loser.35","pa.loses.14"])
        precondition(phrase.allSatisfy(test.available))
        precondition(test.scoreParts([14,14]) == ["pa.tied.14"])
        test.announce(["pa.winner.141","pa.wins.999"])
        precondition(test.pa == nil)
        test.announce(phrase)
        precondition(test.pa != nil && test.paParts.count == 3)
        var before = Match(minutes:1,receive:0)
        before.stage = .scrimmage; before.side = 0; before.quarter = 4; before.clock = 42
        before.downs = 3; before.ball = 65; before.line = 73; before.score = [14,18]
        var after = before
        after.touchdown()
        test.resolved(before,before)
        precondition(test.last["call.finalLead"] == nil)
        test.resolved(before,after)
        precondition(test.last["call.finalLead"] != nil)
        precondition(test.live && test.hasBed && test.music == nil)
        test.touchdown(141)
        precondition(test.last["call.score.141"] != nil && test.last["band.141"] != nil)
        test.touchdown(-1)
        precondition(test.last["call.score"] != nil && test.band == nil)
        test.snap(PassingDrill(live:true,yard:25,contest:true))
        precondition(test.pa == nil && test.paParts.isEmpty && test.pending.isEmpty)
        test.setField(false)
        precondition(!test.live && !test.hasBed && test.voice == nil && test.climate == nil)
        let activePool = test.pool
        test.setField(true); test.setAudible(false)
        precondition(!test.live && !test.hasBed && test.pool !== activePool && test.effects.isEmpty)
        // Exercise both catalog switches on the same player, including a
        // muted entry and the final, where only the announcer and PA remain.
        test.enter(.nfl)
        let proGroups = test.catalog.groups
        let proIDs = Set(proGroups.values.flatMap { $0 })
        precondition(proGroups.count == 5508 && proGroups.values.allSatisfy { !$0.isEmpty && Set($0).count == $0.count })
        precondition(proIDs.count == 12936 && proIDs == Set(test.catalog.samples.keys))
        precondition(proIDs.isDisjoint(with:ids) && proGroups["menu"] == nil && proGroups["title"] == nil)
        for i in NFL.ids {
            for key in ["call.score","call.sack","call.firstTackle","call.winTeam","fans",
                        "call.venue","call.q2Team","call.q3Team","call.goodnight",
                        "pa.first","pa.homeTD","pa.awayTD","pa.homePick","pa.awayPick","pa.winner","pa.loser"] {
                precondition(test.available(key+"."+String(i)),key+" missing for "+String(i))
            }
        }
        for id in proIDs {
            autoreleasepool {
                precondition((test.player(id)?.duration ?? 0) > 0,"Bad NFL audio: "+id)
            }
        }
        test.configure([900000,900001],home:1,venue:900001,weather:1,light:1,wind:0)
        test.setField(true)
        precondition(!test.live && test.bed == nil)
        test.setAudible(true)
        precondition(test.live && test.hasBed && test.climate != nil && test.music == nil)
        test.checkEffects("steps.1")
        test.kickoff(kicking:900001,half:false)
        precondition(test.voice != nil)
        test.clearSpeech()
        var nflMatch = Match(minutes:1,receive:0)
        nflMatch.stage = .scrimmage
        nflMatch.side = 0
        nflMatch.ball = 25
        nflMatch.line = 30
        nflMatch.downs = 3
        let bills = DepthChart(NFL.clubs[900000]!.lineup)
        let dolphins = DepthChart(NFL.clubs[900001]!.lineup)
        test.lineup(nflMatch,players:bills,returning:false,formation:1,defense:dolphins)
        precondition(test.nflPlay.qb == "joshallen" && test.last["qb.set.joshallen"] != nil)
        precondition(test.last["call.need.3.5"] != nil && test.nflPlay.targets.count == 5)
        test.adjust()
        precondition(test.last["qb.check.joshallen"] != nil)
        test.snap(PassingDrill(live:true,yard:25,contest:true))
        precondition(test.last["qb.hut.joshallen"] != nil && test.band == nil)
        let attempt = SpecialTeams(punt:true,yard:40,skill:6,strength:6,difficulty:1)
        test.setKick(attempt,match:nflMatch)
        test.meterTap(attempt)
        precondition(test.last["meter.ready"] != nil && test.last["meter.lock"] != nil)
        precondition(test.nflPlay.defenders.count == 11)
        precondition(test.nflPlay.defenders[7] == NFLPlay.key(dolphins.starters[11]))
        precondition(test.nflPlay.runner(-1) == "joshallen" && test.nflPlay.runner(5) == nil)
        var variants = Set<String>()
        for (detail,count) in [("endCatch",4),("shortScore",1),("breakScore",6)] {
            let key = "extra."+detail
            precondition(proGroups[key]?.count == count)
            for _ in 0..<count {
                test.nflScore(id:900001,detail:detail,alternate:true)
                variants.insert(test.last[key]!)
            }
        }
        precondition(test.last["ref.score"] == "MDN245153" && test.effects["ref.score"] != nil)
        precondition(variants.count == 11)
        precondition(test.scoreParts([21,21]) == ["pa.tied.21"] && test.scoreParts([52,52]) == ["pa.tiedAny"])
        var tied = nflMatch
        tied.score = [7,10]
        var level = tied
        level.score = [10,10]
        precondition(test.nflFieldGoal(tied,level) == "call.kickScore.10.10")
        test.clearSpeech()
        var clock = nflMatch
        clock.quarter = 4
        clock.clock = 9
        test.timeout(1,match:clock)
        precondition(test.last["call.stopClock.9"] == "MDN164414")
        test.clearSpeech()
        var goal = nflMatch
        goal.line = 100
        goal.ball = 93
        goal.downs = 2
        test.lastMiss = true
        test.lineup(goal,players:bills,returning:false,formation:1,defense:dolphins)
        precondition(test.last["call.missGoal2"] == "MDN083829")
        test.clearSpeech()
        test.lastMiss = false
        var openingDrive = nflMatch
        openingDrive.downs = 1
        test.newDrive = true
        test.previous[0] = "lastPunt"
        test.lineup(openingDrive,players:bills,returning:false,formation:1,defense:dolphins)
        precondition(test.last["call.lastPunt"] != nil)
        test.skippedSnap(openingDrive,nflMatch)
        precondition(test.previous[0] == nil && !test.history.tracked)
        test.clearSpeech()
        test.offensiveChange()
        precondition(test.last["call.change"] != nil)
        test.nflFollow("call.goodbye")
        test.snap(PassingDrill(live:true,yard:25,contest:true))
        precondition(test.pending.isEmpty)
        test.nflScore(id:900001,detail:"shortScore",alternate:false)
        precondition(test.last["call.shortScore.900001"] != nil)
        test.nflScore(id:900001,detail:nil)
        precondition(test.last["call.score.900001"] != nil && test.last["band.900001"] != nil)
        test.announce(test.scoreParts([20,14]))
        precondition(test.pa != nil && test.paParts.count == 3)
        test.setField(false)
        precondition(!test.live && test.voice == nil && test.bed == nil && test.pa == nil && test.band == nil)
        test.configure([900000,900001],home:1,venue:nil,weather:0,light:1,wind:3)
        test.setField(true)
        test.kickoff(kicking:900001,half:false)
        precondition(test.last["call.opening"] != nil && test.climate != nil)
        nflMatch.score = [20,14]
        test.final(nflMatch)
        precondition(test.scene == .nflPostgame && !test.live && test.last["call.winTeam.900000"] != nil)
        precondition(test.available("pa.tied.21") && test.available("call.q2Team.900000"))
        test.enter(.exhibition)
        precondition(!test.available("call.score.900000") && test.available("call.score.141"))
        precondition(test.voice == nil && test.pa == nil && test.banks.isEmpty)
        precondition(test.last["call.score.141"] != nil && test.last["call.score.900001"] == nil)
        test.enter(.nfl)
        test.configure([141,35],home:1,venue:nil,weather:0,light:1,wind:0)
        precondition(test.scene == .other && !test.live)
        GameDiagnostics.shared.event("AUDIO","verified NFL samples=\(proIDs.count) clubs=32, cadence, scoring, mute and league isolation")
        test.enter(.menu); test.setAudible(true)
        guard let track = test.music else { fatalError("Missing menu music") }
        test.enter(.menu)
        precondition(test.music === track)
        test.setAudible(false)
        precondition(!track.isPlaying)
        test.setAudible(true)
        precondition(test.music === track)
        test.audioPlayerDidFinishPlaying(track,successfully:true)
        precondition(test.music != nil && test.music !== track)
        test.enter(.other)
        precondition(test.music == nil)
        GameDiagnostics.shared.event("AUDIO","verified tracks=57 schools=138 samples=\(ids.count)")
    }
}
#endif
