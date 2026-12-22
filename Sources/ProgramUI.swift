import UIKit

extension Desk {
    func hub() {
        let p = program!
        linked = true; screen(p.team.color)
        panel(box(0,0,480,38),0,0.3)
        logo(p.school,box(10,3,32,32))
        text(p.team.name.uppercased(),box(47,3,226,19),13,white,nil,.left)
        text(p.coach.uppercased()+"    "+p.record,box(47,21,225,14),8,dim,nil,.left)
        text(p.career ? "SENIOR YEAR":"YEAR \(p.year)   ·   \(p.credits) CC",box(283,2,189,17),9,gold)
        text(p.stageTitle,box(283,20,189,14),8)
        frame(p.phase>0 ? "OFFSEASON":"THIS WEEK",box(12,52,224,119))
        if let f = p.next {
            logo(f.away,box(30,65,58,53)); logo(f.home,box(158,65,58,53))
            text("VS",box(93,76,62,32),16,gold)
            text(Campus.team(f.away).abbr+"   AT   "+Campus.team(f.home).abbr,box(19,120,210,18),10)
            text((f.home==p.school ? "HOME   ":"AWAY   ")+Campus.team(f.other(p.school)).name,box(22,142,204,17),8,dim)
        } else {
            let summary = p.signed > 0 ? Campus.team(p.signed).name : (p.phase==0 ? "BYE WEEK":p.stageTitle)
            text(summary.uppercased(),box(19,67,210,38),13,gold)
            text(p.career ? "\(p.offers.count) OFFERS" : "\(p.prospects.filter(\.signed).count) COMMITS",box(20,111,208,24),10)
            text(p.history.first ?? p.team.mascot,box(18,142,212,18),8,dim)
        }
        let labels = p.career ? ["HIGH SCHOOL","OFFERS","SCHEDULE","STATS","ROSTER","THE FEED"] : ["ROSTER","RECRUITING","LEAGUE","FRONT OFFICE","SCHEDULE","STATS"]
        for i in labels.indices {
            let x: CGFloat = i%2 == 0 ? 249:360
            key(labels[i],box(x,48+CGFloat(i/2)*42,104,35)) {
                switch labels[i] {
                case "ROSTER": self.rosterPage(0,true)
                case "RECRUITING": self.recruits()
                case "FRONT OFFICE": self.office()
                case "LEAGUE": self.league()
                case "SCHEDULE": self.schedulePage()
                case "OFFERS","HIGH SCHOOL": self.offers()
                case "THE FEED": self.feed()
                default: self.statsPage()
                }
            }
        }
        let status = p.career ? "\(p.ability) STARS    GRADE \(String(format:"%.1f",p.grade))    \(p.offers.count) OFFERS    \(3-p.visits.count) VISITS" : "FANS \(p.fans)%    SECURITY \(p.security)%    #\((p.rankings.firstIndex(of:p.school) ?? 0)+1)    \(p.team.conference)"
        text(status,box(15,178,450,17),8,gold)
        let feedBar = key((p.news.first ?? "WELCOME TO "+p.team.name).uppercased(),box(14,199,450,22),ink,8) { self.feed() }
        feedBar.rim = dim
        symbol("house.fill",9,232) { self.home() }
        symbol("wrench.fill",49,232) { self.options { self.hub() } }
        if p.phase > 0 {
            if p.career {
                key(p.signed==0 ? "SIGNING DAY":"VIEW COMMITMENT",box(245,231,215,31),sand) { self.offers() }
            } else {
                if p.phase==5 { key("JOBS",box(96,231,86,31)) { self.jobs() } }
                key(p.phase==5 ? "SIGN CLASS · NEXT YEAR":"NEXT ROUND",box(210,231,250,31),sand) {
                    self.program.offseason(); self.save(); self.hub()
                }
            }
        } else if p.next == nil {
            key("NEXT WEEK",box(290,231,170,31),sand) { self.program.finish(nil); self.save(); self.hub() }
        } else {
            key("SIM GAME",box(194,231,113,31)) { self.loadGame(sim:true) }
            key("PLAY GAME",box(317,231,147,31),sand,10) { self.loadGame() }
        }
    }
    func loadGame(resume: Match? = nil, sim: Bool = false) {
        guard let g = program.next else { hub(); return }
        linked = true; drill = false; humans = [true,false]
        teams = [program.school,g.other(program.school)]
        stadiumID = g.home==program.school ? 0:1
        kits = [stadiumID,1-stadiumID]; ballKind = 0
        rosters = [program.roster,Campus.roster(teams[1])]
        newGame(resume,sim:sim)
    }
    // Card coordinates are in the original 480 x 270 menu space.
    func rosterPage(_ side: Int,_ season: Bool,_ requested: Int = 0) {
        let roster = season ? program.roster:rosters[side]
        let chart = DepthChart(roster)
        let pages = max(1,(roster.count+9)/10)
        let page = (requested+pages)%pages
        screen()
        let nfl = roster.first?.pro != nil
        let title = text(nfl ? Campus.team(teams[side]).abbr+" ROSTER":"ROSTER",box(158,5,164,22),16)
        title.shadowColor = .black; title.shadowOffset = CGSize(width:-2,height:2)
        if nfl {
            logo(teams[side],box(132,3,28,28))
            text("PLAYERS \(roster.count)",box(138,28,204,14))
        } else {
            for x in [CGFloat(146),312] { photo(FieldArt.graphic("badge"),box(x,7,22,22)) }
            text("PLAYERS \(roster.count) / 30",box(138,28,204,14))
        }
        text("\(page+1) / \(pages)",box(311,28,42,14))
        for direction in [-1,1] {
            let go = { [weak self] in self?.rosterPage(side,season,page+direction) }
            let arrow = UIButton(frame:box(direction < 0 ? 267:353,19,38,27))
            arrow.accessibilityLabel = direction < 0 ? "Previous page":"Next page"
            text(direction < 0 ? "<":">",box(0,9,38,14),8,white,arrow)
            arrow.addAction(UIAction { _ in Audio.shared.cue("click",0.18); go() },for:.touchUpInside)
            board.addSubview(arrow)
        }
        let indices = Array(chart.cards.dropFirst(10*page).prefix(10))
        for (n,index) in indices.enumerated() {
            let player = roster[index]
            let count = min(5,indices.count-5*(n/5))
            let x = CGFloat(240-count*36+4+(n%5)*72)
            let y = CGFloat(indices.count <= 5 ? 90:46+88*(n/5))
            let card = key("",box(x,y,64,80),0x555555) { self.player(index,side,season) }
            card.accessibilityLabel = player.position+" "+player.name
            photo(RosterArt.background(player.unit),box(2,2,60,36),card)
            photo(RosterArt.portrait(player),box(16,2,32,36),card)
            text(player.position,box(4,3,20,11),8,white,card,.left)
            if let pro = player.pro {
                text(String(pro.ovr),box(2,15,20,11),8,gold,card)
            } else { photo(RosterArt.year(player.year),box(5,14,14,11),card) }
            photo(RosterArt.mood(player.mood),box(50,3,11,11),card)
            if player.kickReturner == true {
                photo(RosterArt.returnBadge,box(41,2,7,8),card)
                card.accessibilityHint = "Designated kick returner"
            }
            panel(box(1,39,62,2),white,1,card).isUserInteractionEnabled = false
            text(String(player.surname.prefix(7)),box(3,42,58,12),8,white,card)
            photo(RosterArt.stars(player.rating,0xffff00),box(12,56,41,9),card)
            let status = chart.status(index,player)
            if status != "STARTER" {
                card.rim = player.eligible ? dim:(player.benched == true ? sand:0xff5555)
                text(status,box(3,66,58,11),7,card.rim,card)
            } else if season && player.xp >= 25 && player.traits != player.ceiling {
                text("LEVEL UP",box(3,66,58,11),7,gold,card)
            }
            card.accessibilityValue = "\(player.grade), \(player.rating) of 10, \(status)"
        }
        symbol("arrow.left",8,232) { if season { self.hub() } else { self.exhibition() } }
        for (j,name) in ["MORALE","OFFENSE","DEFENSE"].enumerated() {
            let x = CGFloat(264+j*72)
            frame(name,box(x,232,64,32))
            if j == 0 {
                let mean = roster.map { bound($0.morale) }.reduce(0,+)/max(1,roster.count)
                text("\(mean)%",box(x+5,241,32,13))
                photo(RosterArt.mood(max(0,(mean-1)/15)),box(x+39,242,11,11))
            } else {
                let stars = RosterArt.stars(chart.rating(offense:j == 1),j == 1 ? 0x60c7ff:0xff4040)
                photo(stars,box(x+11,244,41,9))
            }
        }
    }

    func player(_ i: Int,_ side: Int,_ season: Bool,_ more: Bool = false) {
        let players = season ? program.roster:rosters[side]
        let chart = DepthChart(players)
        guard let offset = chart.cards.firstIndex(of:i) else { return }
        let p = players[i], canEdit = !season || !program.career
        let status = chart.status(i,p)
        let peers = players.indices.filter { players[$0].position == p.position && $0 != i }
        func refresh(_ change: (inout Athlete) -> Void) {
            if season { change(&program.roster[i]); save() }
            else { change(&rosters[side][i]) }
            player(i,side,season,more)
        }
        screen()
        let showKR = canEdit && p.canReturn
        let heading = text(p.position+" - "+p.name.uppercased(),showKR ? box(59,5,362,22):box(14,5,452,22),16)
        if showKR {
            let tag = UIButton(frame:box(32,0,32,32))
            let selected = p.kickReturner == true
            tag.accessibilityLabel = "Kick returner"
            tag.accessibilityValue = selected ? "On":"Off"
            tag.accessibilityHint = "Use this player for kickoff and punt returns"
            tag.isEnabled = p.eligible || selected
            tag.alpha = tag.isEnabled ? 1:0.5
            let art = RosterArt.returnTags[selected ? 1:0]
            photo(art,box(9,0,15,art.size.height),tag)
            tag.addAction(UIAction { [weak self] _ in
                guard let self else { return }
                Audio.shared.cue("click",0.18)
                let enabled: Bool
                if season {
                    enabled = DepthChart.toggleReturner(&self.program.roster,at:i)
                    self.save()
                } else { enabled = DepthChart.toggleReturner(&self.rosters[side],at:i) }
                if enabled && !self.prefs.returns {
                    self.prefs.returns = true
                    self.savePrefs()
                }
                self.player(i,side,season,more)
            },for:.touchUpInside)
            board.addSubview(tag)
        }
        heading.shadowColor = .black; heading.shadowOffset = CGSize(width:-2,height:2)
        symbol("arrow.left",8,232) { self.rosterPage(side,season,offset/10) }
        for d in [-1,1] {
            let next = chart.cards[(offset+d+players.count)%players.count]
            let b = UIButton(frame:box(d < 0 ? 0:457,84,23,70))
            b.accessibilityLabel = d < 0 ? "Previous player":"Next player"
            for n in 0..<8 {
                let x = CGFloat(d < 0 ? n+6:16-n)
                panel(box(x,CGFloat(35-n),1,CGFloat(2*n+1)),white,1,b).isUserInteractionEnabled = false
            }
            b.addAction(UIAction { [weak self] _ in self?.player(next,side,season,more) },for:.touchUpInside)
            board.addSubview(b)
        }
        frame(p.role,box(24,40,208,176))
        frame("ATTRIBUTES",box(248,40,208,176))
        let xp = max(0,p.xp)
        if !more {
            let mood = ["TOXIC","BAD","POOR","OK","GOOD","GREAT","EXCELLENT"][p.mood]
            let condition = p.injury > 0 ? "INJURED":p.energy >= 100 ? "PERFECT":p.energy >= 85 ? "GREAT":p.energy >= 65 ? "GOOD":p.energy >= 40 ? "TIRED":"EXHAUSTED"
            let year = ["FRESHMAN","SOPHOMORE","JUNIOR","SENIOR","FIFTH YEAR"][bound(p.year-1,0,4)]
            var lines = ["YEAR: "+year,"MORALE: "+mood,"CONDITION: "+condition,
                         "GPA: "+String(format:"%.1f",Double(p.gpa)/10),"RATING:","POTENTIAL:"]
            if let pro = p.pro {
                lines[0] = "AGE \(pro.age)   OVR \(pro.ovr)"
                lines[3] = "SALARY  $\(pro.salary)M"
            }
            for (row,line) in lines.enumerated() {
                let y = CGFloat(51+12*row)
                text(line,box(41,y,170,12),8,row == 2 && p.benched == true ? sand:white,nil,.left)
                if row == 1 { photo(RosterArt.mood(p.mood),box(45+CGFloat(line.count*8),y,11,11)) }
                if row == 2 && (p.benched == true || p.injury > 0) {
                    photo(RosterArt.condition(p.injury > 0 ? 0:3),box(min(215,45+CGFloat(line.count*8)),y,11,11))
                }
            }
            photo(RosterArt.stars(p.rating,sand),box(96,101,41,9))
            photo(RosterArt.potential(p.potential),box(119,113,41,9))
            let state = panel(box(38,145,96,14),backdrop)
            state.layer.borderWidth = 2; state.layer.borderColor = UIColor.white.cgColor
            text(status,state.bounds,8,p.eligible ? white:gold,state)
            key("i",box(211,45,16,16)) {
                if let pro = p.pro {
                    self.notify(p.role,"\(p.name)  ·  Age \(pro.age)\n\(pro.ovr) OVR  ·  $\(pro.salary)M salary\n\n\(status)  ·  \(p.energy)% condition")
                    return
                }
                self.notify(p.role,"\(p.name)  ·  \(p.grade)\n\(p.energy)% condition  ·  \(p.morale)% morale\n\(xp) XP  ·  \(p.rating) OVR\n\nA GPA below 2.0, injury or benching moves the next eligible player up the depth chart.")
            }
        } else {
            photo(RosterArt.portrait(p),box(36,51,48,54))
            let extra = p.pro.map { "SALARY  $\($0.salary)M" } ?? "XP  \(xp) / 25"
            let values = ["\(p.grade)   \(p.overall) OVR","MORALE  \(p.morale)%","CONDITION  \(p.energy)%",extra]
            for (j,value) in values.enumerated() {
                text(value,box(92,CGFloat(53+13*j),130,12),8,white,nil,.left)
            }
            text(peers.isEmpty ? status:"DEPTH CHART",box(37,111,128,12),8,gold,nil,.left)
            if peers.isEmpty {
                text("NO OTHER "+p.position,box(37,126,130,13),8,dim,nil,.left)
            } else {
                let line = ([i]+peers).sorted().map { String(players[$0].surname.prefix(7)) }.joined(separator:" / ")
                text(line,box(37,126,182,14),8,white,nil,.left)
            }
            let info = p.pro == nil ? "GPA "+String(format:"%.1f",Double(p.gpa)/10):Campus.team(teams[side]).conference
            text(info,box(37,148,128,14),8,white,nil,.left)
        }
        key(more ? "BACK":"MORE",box(178,152,39,16)) { self.player(i,side,season,!more) }
        panel(box(25,180,205,2),white)
        if p.pro != nil {
            logo(teams[side],box(36,185,24,24))
            text(NFL.clubs[teams[side]]!.team.team.uppercased(),box(66,187,153,20),8,white,nil,.left)
        } else {
            text("XP LEVEL \(1+bound(p.upgrades ?? 0,0,1000))",box(89,175,78,12)).backgroundColor = rgba(backdrop)
            panel(box(32,188,192,17),0)
            panel(box(34,190,CGFloat(min(25,xp))*188/25,13),sand)
        }
        for j in 0...3 {
            let y = CGFloat(50+40*j)
            let caption = p.attributes[j]
            text(caption,box(257,y,161,12),8,white,nil,.left)
            let cap = bound(p.ceiling[j],p.traits[j],10)
            panel(box(256,y+14,192,20),0)
            let width = CGFloat(cap)*18.8
            let track = panel(box(258,y+16,width,16),0)
            track.layer.borderColor = rgba(sand).cgColor; track.layer.borderWidth = 1
            panel(box(258,y+16,CGFloat(p.traits[j])*18.8,16),sand)
            if season && xp >= 25 && p.traits[j] < cap {
                key("+",box(426,y-6,23,19),blue,11) {
                    refresh { $0.spendXP(j) }
                }
            } else {
                key("i",box(434,y-5,16,16)) {
                    self.notify(caption,"\(p.traits[j]) / 10   ·   Potential \(cap) / 10\n\n"+(p.traits[j] == cap ? "Fully developed.":(p.pro != nil ? "Exhibition uses opening roster ratings.":"Upgrade this attribute for 25 XP during a season.")))
                }
            }
        }
        if canEdit {
            key(p.benched == true ? "BENCHED":"BENCH",box(98,232,88,31),p.benched == true ? sand:nil) {
                refresh { $0.benched = $0.benched == true ? nil:true }
            }
            if season {
                key("TUTOR\n1 CC",box(196,232,78,31)) {
                    guard self.program.credits > 0 && p.gpa < 40 else { return }
                    self.program.credits -= 1
                    refresh { $0.gpa = min(40,$0.gpa+5) }
                }
                key("REST\n1 CC",box(284,232,78,31)) {
                    guard self.program.credits > 0 && p.energy < 100 else { return }
                    self.program.credits -= 1
                    refresh { $0.energy = 100 }
                }
            }
            if !peers.isEmpty {
                key("SWAP",box(372,232,90,31)) {
                    self.chooseTeammate(i,side,season,peers)
                }
            }
        }
    }
    private func chooseTeammate(_ index: Int,_ side: Int,_ season: Bool,_ peers: [Int]) {
        let roster = season ? program.roster:rosters[side]
        screen()
        header("SWAP "+roster[index].surname.uppercased()) { self.player(index,side,season) }
        let list = scroll(box(86,46,316,176),peers.count,33)
        for (n,j) in peers.enumerated() {
            let other = roster[j]
            key(other.position+"   "+other.name+"   \(other.overall) OVR",box(5,CGFloat(n*33),300,28),nil,8,list) {
                if season { self.program.roster.swapAt(index,j); self.save() }
                else { self.rosters[side].swapAt(index,j) }
                self.player(j,side,season)
            }
        }
    }
    func league(_ conf: Bool = false) {
        let p = program!
        screen(p.team.color); header(conf ? p.team.conference+" STANDINGS":"TOP 25") { self.hub() }
        let all = p.rankings
        let ranked = conf ? all.filter { Campus.team($0).conference==p.team.conference }:Array(all.prefix(25))
        let list = scroll(box(24,36,432,185),ranked.count)
        for (i,uid) in ranked.enumerated() {
            let t = Campus.team(uid), y = 26*CGFloat(i)
            panel(box(0,y,427,25),uid==p.school ? blue:ink,0.55,list)
            text("\(i+1)",box(4,y,24,25),8,gold,list)
            logo(uid,box(35,y+2,22,21),list)
            text(t.name.uppercased(),box(64,y,216,25),9,white,list,.left)
            text(t.conference,box(281,y,59,25),8,dim,list)
            text("\(p.wins[uid,default:0])-\(p.losses[uid,default:0])",box(350,y,65,25),9,white,list)
        }
        key(conf ? "TOP 25":"CONFERENCE",box(135,232,207,29)) { self.league(!conf) }
    }
    func schedulePage() {
        let p = program!
        screen(p.team.color); header("SCHEDULE   "+p.record) { self.hub() }
        let games = p.schedule
        let list = scroll(box(19,36,444,187),games.count)
        for (i,f) in games.enumerated() {
            let id = f.other(p.school), y = CGFloat(i)*26
            panel(box(0,y,438,24),f.week==p.week ? blue:ink,0.6,list)
            text("W\(f.week)",box(0,y,46,24),8,gold,list)
            logo(id,box(46,y+1,22,22),list)
            text((f.home==p.school ? "VS  ":"AT  ")+Campus.team(id).name,box(77,y,207,24),8,white,list,.left)
            text(f.title,box(287,y,70,24),7,gold,list)
            text(f.score(p.school),box(358,y,75,24),8,white,list)
        }
        text("YEAR \(p.year)   ·   \(p.team.name.uppercased())",box(59,231,397,31),9,dim)
    }
    func statsPage() {
        let p = program!, total = program.totals
        screen(p.team.color); header("SEASON STATS") { self.hub() }
        frame("OFFENSE",box(14,45,214,158))
        text("\(total.completions)/\(total.attempts) PASSING\n\(total.yards) YARDS\n\(total.touchdowns) TD   \(total.picks) INT\n\(total.sacks) SACKS\n\n\(total.rush) RUSH YARDS\n\(total.rushingTD) RUSH TD",box(22,54,196,140),10)
        frame("RECEIVERS",box(244,45,220,158))
        let chart = DepthChart(p.roster)
        let eligibleSlots = DepthChart.receiverSlots.compactMap { chart.starterIndices[$0] }
        let subs = p.roster.indices.filter { !eligibleSlots.contains($0) && p.roster[$0].seasonReceiving != nil }
        let receivers = eligibleSlots+subs
        // Older saves and generic backups only have anonymous team totals.
        // Keep the difference visible without assigning old catches to a
        // newly promoted starter.
        var remainder = ReceivingLine(catches:total.catches.reduce(0,+),yards:total.receiving.reduce(0,+),
                                      scores:total.scores.reduce(0,+))
        let list = scroll(box(249,54,208,139),receivers.count+1,23)
        func row(_ label: String,_ value: ReceivingLine,_ index: Int) {
            let y = CGFloat(23*index)
            text(label,box(1,y,114,20),8,white,list,.left)
            text("\(value.catches) / \(value.yards) / \(value.scores)",box(117,y,88,20),7,gold,list)
        }
        for (n,i) in receivers.enumerated() {
            let record = p.roster[i].seasonReceiving ?? ReceivingLine()
            row(p.roster[i].name,record,n)
            remainder.catches -= record.catches; remainder.yards -= record.yards; remainder.scores -= record.scores
        }
        if remainder.catches != 0 || remainder.yards != 0 || remainder.scores != 0 {
            row("OTHER / PRIOR",remainder,receivers.count)
        }
        text("REC / YDS / TD",box(253,211,200,14),8,dim)
        text("LAST GAME    \(p.last.yards) YDS   \(p.last.touchdowns) TD   \(p.last.picks) INT",box(55,231,406,30),8)
    }
    func feed() {
        screen(); header("THE FEED") { self.hub() }
        let rows = program.news + program.history
        let list = scroll(box(16,38,448,181),rows.count)
        if rows.isEmpty { text("YOUR SEASON STARTS THIS WEEK",box(22,93,436,70),9,dim) }
        for (i,r) in rows.enumerated() { text(r,box(0,26*CGFloat(i),445,25),9,i==0 ? gold:white,list) }
    }
    func office() {
        let p = program!
        screen(); header("FRONT OFFICE    \(p.credits) CC") { self.hub() }
        let labels = ["STADIUM","TRAINING","REHAB","OFF. COACH","DEF. COACH"]
        let paths: [WritableKeyPath<Program,Int>] = [\.stadium,\.training,\.rehab]
        let levels = [p.stadium,p.training,p.rehab]+p.staff
        for i in labels.indices {
            let y = 35+CGFloat(i)*36, price = levels[i]+2
            text(labels[i],box(25,y,120,26),9,white,nil,.left)
            for j in 0..<10 { panel(box(154+14*CGFloat(j),y+6,11,14),j<levels[i] ? gold:muted) }
            key(levels[i]>=10 ? "MAX" : "+ 1   \(price) CC",box(314,y,135,26),p.credits>=price ? blue:muted) {
                guard p.credits>=price && levels[i]<10 else { return }
                self.program.credits -= price
                if i<3 { self.program[keyPath:paths[i]] += 1 } else { self.program.staff[i-3] += 1 }
                self.save(); self.office()
            }
        }
        key("TRAINING  "+["LIGHT","NORMAL","HARD"][p.intensity],box(115,232,250,29),sand) {
            self.program.intensity = (p.intensity+1)%3; self.save(); self.office()
        }
    }
    func recruits(_ mode: Int = 0, _ offset: CGFloat = 0) {
        let p = program!
        screen(); header("RECRUITING   \(p.remaining) HRS") { self.hub() }
        for (i,title) in ["ALL","MY BOARD","PORTAL","COMMITS"].enumerated() {
            key(title,box(14+CGFloat(i)*114,32,106,23),mode==i ? sand:navy) { self.recruits(i) }
        }
        let indices = p.prospects.indices.filter { i in
            let r = p.prospects[i]
            return [!r.transfer,r.board,r.transfer,r.signed][mode]
        }
        if indices.isEmpty { text(mode==2 ? "THE PORTAL OPENS AFTER THE SEASON":"NO PROSPECTS YET",box(12,89,456,50),9,dim) }
        let list = scroll(box(12,64,456,157),indices.count,31)
        for (n,i) in indices.enumerated() {
            let r = p.prospects[i], y = CGFloat(n)*31
            let b = key("",box(3,y,270,26),r.signed ? 0x275f40:(r.board ? blue:ink),8,list) { [weak list] in
                if !r.signed {
                    self.program.prospects[i].board.toggle()
                    self.program.prospects[i].hours = 0
                    self.save(); self.recruits(mode,list?.contentOffset.y ?? 0)
                }
            }
            text(r.player.position,box(5,1,33,24),8,gold,b)
            text(r.player.name,box(41,1,123,24),8,white,b,.left)
            text("OVR \(r.player.rating)  \(r.interest)%",box(166,1,100,24),8,white,b)
            if r.signed { text("SIGNED",box(284,y,149,27),8,gold,list); continue }
            key("\(r.hours)H  +5",box(280,y,78,26),r.hours>=15 ? muted:blue,8,list) { [weak list] in
                guard p.remaining>=5 && r.hours<15 && p.phase != 5 else { return }
                self.program.prospects[i].board = true; self.program.prospects[i].hours += 5
                self.save(); self.recruits(mode,list?.contentOffset.y ?? 0)
            }
            let allowed = p.week>=5 && p.next?.home==p.school && p.lastVisit != p.week && !r.visited
            key(r.visited ? "HOSTED":"VISIT",box(366,y,81,26),allowed ? sand:muted,8,list) { [weak list] in
                if allowed {
                    self.program.prospects[i].interest = bound(r.interest+18)
                    self.program.prospects[i].board = true; self.program.prospects[i].visited = true
                    self.program.lastVisit = p.week; self.save(); self.recruits(mode,list?.contentOffset.y ?? 0)
                } else { self.notify("VISITS","Host one recruit per home week from week five.") }
            }
        }
        list.contentOffset.y = max(0,min(offset,list.contentSize.height-list.bounds.height))
        key("AUTO RECRUIT  "+(p.automatic ? "ON":"OFF"),box(129,232,221,29),p.automatic ? sand:blue) {
            self.program.automatic.toggle(); self.save(); self.recruits(mode)
        }
    }
    func jobs() {
        let p = program!
        screen(); header("COACHING OFFERS") { self.hub() }
        let candidates = Campus.colleges.filter { $0.id != p.school && $0.power <= p.team.power + (p.security-50)/15 }
        let choices = candidates.sorted { $0.power > $1.power }.prefix(6)
        for (i,t) in choices.enumerated() {
            key(t.name.uppercased()+"   "+t.conference,box(70,34+CGFloat(i)*31,340,25)) {
                self.notify("Move to "+t.name+"?","Your current roster stays behind. You will start the next season at the new school.","Accept") {
                    self.program.offseason(job:t.id); self.save(); self.hub()
                }
            }
        }
        text("RETURN TO SIGN YOUR CURRENT CLASS",box(67,230,386,30),8,dim)
    }
    func offers() {
        let p = program!
        screen(); header(p.phase==0 ? "HIGH SCHOOL":"SIGNING DAY") { self.hub() }
        text("GRADE \(String(format:"%.1f",p.grade))   \(p.ability) STARS    \(p.offers.count) OFFERS    \(3-p.visits.count) VISITS",box(7,29,466,20),8,gold)
        let ids = p.interest.keys.sorted { p.interest[$0]! > p.interest[$1]! }
        if p.signed != 0 {
            logo(p.signed,box(192,64,96,92))
            text("COMMITTED TO "+Campus.team(p.signed).name.uppercased(),box(10,163,460,39),13,gold)
            text("END OF THE HIGH SCHOOL DEMO",box(59,224,411,36),8)
            return
        }
        if ids.isEmpty { text("PLAY YOUR FIRST GAME TO ATTRACT SCOUTS",box(10,94,460,60),9,dim) }
        let list = scroll(box(13,51,454,170),ids.count,33)
        for (i,id) in ids.enumerated() {
            let team = Campus.team(id), y = CGFloat(i)*33, offered = p.offers.contains(id)
            logo(id,box(3,y,28,27),list)
            text(team.name,box(36,y,148,27),8,white,list,.left)
            text("\(p.interest[id] ?? 0)%",box(186,y,47,27),8,dim,list)
            text(offered ? "OFFER":"SCOUT",box(234,y,60,27),8,offered ? gold:dim,list)
            if p.phase == 0 {
                key(p.visits.contains(id) ? "VISITED":"VISIT",box(307,y,134,26),blue,8,list) {
                    if p.visits.count>=3 || p.lastVisit==p.week || p.visits.contains(id) { self.notify("VISIT","Three schools total, once per week and once per school."); return }
                    self.program.visit(id); self.save(); self.offers()
                    self.notify(team.name,"\(team.stars) stars · $\(team.stars*250) weekly NIL pitch. Interest rose to \(self.program.interest[id] ?? 0)%.")
                }
            } else if offered {
                key("COMMIT",box(308,y,133,26),sand,8,list) {
                    self.notify("Sign with "+team.name+"?","This completes the senior season demo.","Commit") {
                        self.program.signed = id; self.save(); self.offers()
                    }
                }
            }
        }
        text("OFFERS AT 60%   ·   REACH SCHOOLS AT 92%",box(56,230,407,30),8,dim)
    }
}

// A compact lossless atlas from the supplied *_co portrait frames,
// co_year, attitude, condition, star_rating_cb and star_rating_cbn.
// The data table has no face IDs. Select a stable variant per name.
enum RosterArt {
    // spr_tag_kr (both states) and spr_hof_s frame 1, at native scale.
    static let returnTags = [
        UIImage(data:Data(base64Encoded:"iVBORw0KGgoAAAANSUhEUgAAAA8AAAAMCAYAAAC9QufkAAAAYUlEQVR4nNXR0Q2AMAgE0DvjVI6A89YRWOv8am0UmvDpfdGQRwilJB3XiWrcGraymvJTvGcNtzbq7KAhdmsgyf7OfuSz9hsCAEnOm4Q4gqsBA69gNoCS1BsrOKebpyhGkm4x3iu/XHo+FwAAAABJRU5ErkJggg==")!)!,
        UIImage(data:Data(base64Encoded:"iVBORw0KGgoAAAANSUhEUgAAAA8AAAAUCAYAAABSx2cSAAAAi0lEQVR4nOWSXQ7EIAiEmU1P5RHwvHgErzX7ZJcUtPWtyU5igj8fkBGQZGlVdtXV5LNNOb0E7moh7mrnelS5q4k3sbQqpdWQ4LgDfRfX81A5qzCrnLadPcyEPxyS8FVD3rCZJync1QQAxn5mamj7CoqIAMDteGbgKsEJr8BZApDkuFiBXoP5BZsiyS849FMbbMuAxgAAAABJRU5ErkJggg==")!)!
    ]
    static let returnBadge = UIImage(data:Data(base64Encoded:"iVBORw0KGgoAAAANSUhEUgAAAAcAAAAICAYAAAA1BOUGAAAAP0lEQVR4nK2KwRHAIAzDbMZihDBvGCFrqS+uHO0TvXySDdDn0ElFqn3sxqVYkf+xImXb+8EAkmTbSy73jgOAB7RMHFC/SMR8AAAAAElFTkSuQmCC")!)!
    static let atlas = UIImage(data:Data(base64Encoded:"""
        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
        SQAAAABJRU5ErkJggg==
        """,options:.ignoreUnknownCharacters)!)!.cgImage!
    static func crop(_ x:Int,_ y:Int,_ w:Int,_ h:Int) -> UIImage {
        UIImage(cgImage:atlas.cropping(to:CGRect(x:x,y:y,width:w,height:h))!)
    }
    static func background(_ unit:Int) -> UIImage { crop(unit*60,336,60,36) }
    static func year(_ n:Int) -> UIImage { crop(77+bound(n-1,0,3)*14,288,14,11) }
    static func mood(_ n:Int) -> UIImage { crop(bound(n,0,6)*11,288,11,11) }
    static func condition(_ n:Int) -> UIImage { crop(133+n*11,288,11,11) }
    static func portrait(_ player: Athlete) -> UIImage {
        let n = player.pro?.portrait ?? player.name.utf8.reduce(0) { ($0*31+Int($1))%96 }
        return crop(n%12*32,n/12*36,32,36)
    }
    #if DEBUG
    static func validateRatings() {
        // Both strips contain transparent margins. A card background
        // overwriting an icon would produce a solid rectangle.
        for n in 1...10 {
            for y in [300,318] {
                let tile = crop(n%8*41,y+(n/8)*9,41,9).cgImage!
                let format = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
                let ctx = CGContext(data:nil,width:41,height:9,bitsPerComponent:8,bytesPerRow:41*4,
                                    space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:format)!
                ctx.clear(box(0,0,41,9))
                ctx.draw(tile,in:box(0,0,41,9))
                let data = ctx.data!.assumingMemoryBound(to:UInt8.self)
                let count = (0..<369).filter { data[4*$0+3] != 0 }.count
                precondition(count > 0 && count < 369,"Bad half-star tile")
            }
        }
    }
    #endif
    static func potential(_ n:Int) -> UIImage { crop((n%8)*41,318+(n/8)*9,41,9) }
    static func stars(_ rating:Int,_ tint:Int) -> UIImage {
        let n = bound(rating,0,10)
        let src = crop(n%8*41,300+(n/8)*9,41,9)
        let format = UIGraphicsImageRendererFormat(); format.scale = 1
        return UIGraphicsImageRenderer(size:src.size,format:format).image { ctx in
            let rect = CGRect(origin:.zero,size:src.size)
            src.draw(in:rect)
            rgba(tint).setFill()
            ctx.fill(rect,blendMode:.multiply)
            src.draw(in:rect,blendMode:.destinationIn,alpha:1)
        }
    }
}
