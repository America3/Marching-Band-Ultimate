import Foundation

func bound(_ n: Int, _ lo: Int = 0, _ hi: Int = 100) -> Int { min(hi,max(lo,n)) }

enum ExhibitionLeague: CaseIterable {
    case college, nfl, highSchool

    var next: Self {
        switch self {
        case .college: return .nfl
        case .nfl: return .highSchool
        case .highSchool: return .college
        }
    }
    var title: String {
        switch self {
        case .college: return "COLLEGE"
        case .nfl: return "NFL"
        case .highSchool: return "HIGH SCHOOL"
        }
    }
    var matchup: [Int] {
        switch self {
        case .college: return [141,35]
        case .nfl: return [900004,900011] // Denver at Pittsburgh
        case .highSchool: return [10001,10002]
        }
    }
    var stadiumKey: String { self == .nfl ? "nflStadium":"stadium" }
    func venue(_ saved: Int, neutralCount: Int) -> Int? {
        switch self {
        case .college:
            return (32...458).contains(saved) || (saved < 0 && saved >= -neutralCount) ? saved:nil
        case .nfl: return NFL.ids.contains(saved) || saved == -1 ? saved:nil
        case .highSchool: return nil
        }
    }
}

// Keep franchise UIDs out of Campus.schools and Campus.colleges. The source
// lineup slot already sorts each position by OVR and breaks ties by player ID.
enum NFL {
    static let ids = 900000...900031
    struct Team: Decodable {
        let teamUid: Int
        let team, exhibitionName, code, mascot, conference, division: String
        let primary, secondary, field, logo, endZone, uniformSheet: String
        let offenseRating, defenseRating: Int
        let stadiumOverride, roofOverride: String?
        var covered: Bool { roofOverride != nil }
    }
    struct Kit: Decodable {
        let helmet, mask, logo, shirt, sleeve, pants, stripe, socks1, socks2: String
        let stripX: Int
        var palette: [Int] {
            let colors = [helmet,mask,logo,shirt,sleeve,pants,stripe,socks1,socks2]
            return colors.map { Int($0,radix:16)! } + [0x40,stripX/16]
        }
    }
    struct Bio: Codable {
        let age, ovr, salary, portrait: Int
    }
    struct Player: Decodable {
        let firstName, lastName, position: String
        let lineupSlot, age, ovr, portraitIndex, salaryM: Int
        let skill, strength, speed, stamina, maxSkill, maxStrength, maxSpeed, maxStamina: Int
        var athlete: Athlete {
            var player = Athlete(name:firstName+" "+lastName,position:position,year:1,
                                 traits:[skill,strength,speed,stamina],
                                 ceiling:[maxSkill,maxStrength,maxSpeed,maxStamina])
            player.pro = Bio(age:age,ovr:ovr,salary:salaryM,portrait:portraitIndex)
            return player
        }
    }
    struct Club: Decodable {
        let team: Team
        let uniforms: [Kit]
        let players: [Player]
        var lineup: [Athlete] {
            players.sorted { $0.lineupSlot < $1.lineupSlot }.map { $0.athlete }
        }
    }
    static let clubs: [Int:Club] = {
        #if os(iOS)
        let url = Bundle.main.url(forResource:"NFL",withExtension:"json")!
        #else
        let url = URL(fileURLWithPath:"Sources/inspirational assets (nfl)/TeamData/NFL.json")
        #endif
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        do {
            let records = try decoder.decode([Club].self,from:Data(contentsOf:url))
            return Dictionary(uniqueKeysWithValues:records.map { ($0.team.teamUid,$0) })
        } catch { preconditionFailure("Cannot load NFL exhibition data: \(error)") }
    }()
    static let teams = clubs.mapValues { School(franchise:$0) }
    static func stars(_ overall: Int) -> Int {
        bound(Int((Double(overall-35)/6).rounded()),1,10)
    }
    static func overall(_ traits: [Int]) -> Int {
        min(99,45+Int((Double(traits[0]+traits[1]+traits[3])/0.55).rounded()))
    }
}

struct School: Identifiable {
    let id: Int, name: String, abbr: String, conference: String, level: String, state: String
    let mascot: String, color: Int, trim: Int, offense: Int, defense: Int, rival: Int
    let kits: [[Int]]
    var power: Int { max(1,(offense+defense+1)/2) }
    var stars: Int { min(5,(power+1)/2) }
    var high: Bool { level == "HS" }

    var nfl: Bool { level == "NFL" }

    init(franchise: NFL.Club) {
        let t = franchise.team
        id = t.teamUid; name = t.exhibitionName; abbr = t.code; level = "NFL"
        conference = t.conference+" "+t.division; state = ""; mascot = t.mascot
        color = Int(t.primary,radix:16)!; trim = Int(t.secondary,radix:16)!
        offense = t.offenseRating; defense = t.defenseRating; rival = 0
        kits = franchise.uniforms.sorted { $0.stripX < $1.stripX }.map { $0.palette }
    }

    init(_ a: [String], hs: Bool) {
        id = (Int(a[0]) ?? 0) + (hs ? 10000 : 0)
        name = a[1]
        abbr = hs ? String(a[1].prefix(3)).uppercased() : a[2].uppercased()
        conference = hs ? a[7] : a[3]
        level = hs ? "HS" : a[4]
        state = hs ? a[2] : a[5]
        mascot = hs ? a[3] : a[6]
        color = Int(a[hs ? 4 : 7],radix:16) ?? 0x0b3069
        trim = Int(a[hs ? 5 : 8],radix:16) ?? 0xffffff
        offense = hs ? 3 + (id*17)%7 : bound(Int(a[9]) ?? 5,1,10)
        defense = hs ? 3 + (id*31)%7 : bound(Int(a[10]) ?? 5,1,10)
        rival = hs ? 0 : Int(a[11]) ?? 0
        let p = color, t = trim, white = 0xffffff
        if hs {
            kits = [[p,p,t,t,p,p],[p,white,p,p,t,white],[t,t,p,p,t,t],[t,white,t,white,p,p]]
        } else {
            kits = Campus.uniforms[id] ?? a[12...15].map { raw in
                let chars = Array(raw.padding(toLength:36,withPad:"0",startingAt:0))
                return stride(from:0,to:36,by:6).map { Int(String(chars[$0..<($0+6)]),radix:16) ?? p }
            }
        }
    }
}

// Receiving totals travel with an athlete, even when a backup is promoted.
struct ReceivingLine: Codable {
    var catches = 0, yards = 0, scores = 0
    mutating func add(_ line: LineStats,_ n: Int) {
        catches += line.catches[n]; yards += line.receiving[n]; scores += line.scores[n]
    }
}

struct Athlete: Codable, Identifiable {
    var id = UUID()
    var name: String, position: String, year: Int, traits: [Int], ceiling: [Int]
    var energy = 100, morale = 78, gpa = 30, xp = 0, injury = 0
    // Optional fields keep pre-0.7 dynasty and senior saves readable.
    var pro: NFL.Bio?
    var benched: Bool?
    var kickReturner: Bool?
    var canReturn: Bool { ["WR","RB","DB","S"].contains(position) }
    var upgrades: Int?
    var seasonReceiving: ReceivingLine?
    mutating func spendXP(_ index: Int) {
        guard traits.indices.contains(index), ceiling.indices.contains(index), xp >= 25,
              traits[index] < min(10,ceiling[index]) else { return }
        xp -= 25; traits[index] += 1; upgrades = 1+bound(upgrades ?? 0,0,1000)
    }
    var rating: Int { pro.map { NFL.stars($0.ovr) } ?? ((traits.reduce(0,+)+2)/4) }
    var overall: Int { pro?.ovr ?? rating }
    var grade: String { pro.map { "AGE "+String($0.age) } ?? ["FR","SO","JR","SR","GR"][bound(year-1,0,4)] }
    var eligible: Bool { gpa >= 20 && injury == 0 && benched != true }
    var potential: Int {
        if pro != nil { return NFL.stars(NFL.overall(ceiling)) }
        return (ceiling.map { bound($0,1,10) }.reduce(0,+)+2)/4
    }
    var mood: Int { max(0,(bound(morale)-1)/15) }
    var surname: String {
        var parts = name.split(separator:" ")
        if parts.count > 1 && ["JR","JR.","SR","SR.","II","III","IV","V"].contains(parts.last!.uppercased()) {
            parts.removeLast()
        }
        return parts.last.map(String.init) ?? name
    }
    var unit: Int {
        if position == "K" || position == "P" { return 2 }
        return ["QB","RB","TE","WR","OL"].contains(position) ? 0:1
    }
    var role: String {
        ["QB":"QUARTERBACK","RB":"RUNNING BACK","WR":"WIDE RECEIVER","TE":"TIGHT END",
         "OL":"OFFENSIVE LINE","DL":"DEFENSIVE LINE","MLB":"MIDDLE LINEBACKER",
         "OLB":"OUTSIDE LINEBACKER","DB":"DEFENSIVE BACK","S":"SAFETY","K":"KICKER","P":"PUNTER"][position] ?? position
    }
    var attributes: [String] {
        let first: String
        switch position {
        case "QB": first = "THROW ACCURACY"
        case "K","P": first = "KICK ACCURACY"
        case "OL": first = "BLOCKING"
        default: first = unit == 1 ? "TACKLING":"CATCHING"
        }
        return [first,position == "QB" ? "ARM STRENGTH":(unit == 2 ? "KICK RANGE":"STRENGTH"),"SPEED","STAMINA"]
    }
}

// Keep the saved order intact. A teammate can fill only one position,
// and only a reserve of the same position can fill an open place.
struct DepthChart {
    private let pro: Bool
    let chosenReturner: Athlete?
    // A designated reserve can return kicks without changing the starting lineup.
    @discardableResult
    static func toggleReturner(_ roster: inout [Athlete],at index: Int) -> Bool {
        guard roster.indices.contains(index) else { return false }
        let select = roster[index].kickReturner != true
        guard !select || (roster[index].canReturn && roster[index].eligible) else { return false }
        for i in roster.indices { roster[i].kickReturner = nil }
        if select { roster[index].kickReturner = true }
        return select
    }
    let starterIndices: [Int?]
    let starters: [Athlete]
    let cards: [Int]
    static let receiverSlots = [2,3,5,4,1]
    static let coverageSlots = [18,19,17,20,15,16,21]
    var receivers: [Athlete] { Self.receiverSlots.map { starters[$0] } }
    var coverage: [Athlete] { Self.coverageSlots.map { starters[$0] } }
    init(_ roster: [Athlete]) {
        pro = roster.first?.pro != nil
        chosenReturner = roster.first { $0.kickReturner == true && $0.eligible && $0.canReturn }
        var available = roster.indices.filter { roster[$0].eligible }
        let slots: [Int?] = Campus.positions.map { pos in
            guard let j = available.firstIndex(where:{ roster[$0].position == pos }) else { return nil }
            return available.remove(at:j)
        }
        starterIndices = slots
        starters = slots.enumerated().map { n,index in
            if let index = index { return roster[index] }
            let pos = Campus.positions[n]
            return Athlete(name:"Backup "+pos,position:pos,year:1,traits:[3,3,4,4],ceiling:[3,3,4,4])
        }
        let order = ["QB","RB","TE","WR","OL","DL","OLB","MLB","DB","S","K","P"]
        cards = roster.indices.sorted { a,b in
            let x = order.firstIndex(of:roster[a].position) ?? order.count
            let y = order.firstIndex(of:roster[b].position) ?? order.count
            return x == y ? a < b : x < y
        }
    }
    func rating(offense: Bool) -> Int {
        let group = offense ? 0..<11 : 11..<22
        if pro {
            let total = group.reduce(0) { $0 + (starters[$1].pro?.ovr ?? NFL.overall(starters[$1].traits)) }
            return bound(Int((7+(Double(total)/11-80)/2).rounded()),1,10)
        }
        return (group.reduce(0) { $0+starters[$1].traits.reduce(0,+) }+22)/44
    }
    func status(_ i: Int,_ p: Athlete) -> String {
        if p.injury > 0 { return "OUT \(p.injury) WK" }
        if p.gpa < 20 { return "ACADEMIC" }
        if p.benched == true { return "BENCHED" }
        return starterIndices.contains(i) ? "STARTER":"RESERVE"
    }
}

struct Dice {
    var value: UInt64
    mutating func draw(_ limit: Int) -> Int {
        value = value &* 6364136223846793005 &+ 1442695040888963407
        return Int((value >> 24) % UInt64(max(1,limit)))
    }
}

enum Campus {
    static let positions = ["QB","RB","WR","WR","WR","TE","OL","OL","OL","OL","OL","DL","DL","DL","DL","OLB","OLB","MLB","DB","DB","S","S","K","P"]
    static func rows(_ data: Data) -> [[String]] {
        String(decoding:data,as:UTF8.self).split(separator:"\n").map { line in
            line.split(separator:"\t",omittingEmptySubsequences:false).map(String.init)
        }
    }
    // Packed hex fields stay compact on disk. Expose the original nine
    // palette entries, the 5x5 helmet mask and the source kit number.
    static let uniforms: [Int:[[Int]]] = {
        var result = [Int:[[Int]]]()
        for row in rows(Pack.unpack(192743, """
7V1X1qWqEn62R0M0DMe05z+Eq4JaUAm7z+P9e506tWrzUUEkg951a5zXfhxn622E/O/6Szym5vwLx38EHiKTBMrT3423in4N7xT9kFJ4z+I3a6wbE91D+PUDhQ9/vO/2LfQmwJ+TBMpxmjeE+DecV5jdb7B0CGW8pt8R+KQNUh7vFbymPyjx0/yPf3zojHPL5IufgQT/Wj8CNoWYy/sIZLym33VM3oazpX4Esv8a/ogf/EM2Y1uqR0DhAQbz4O/A9wpes38g8F+e39i1PDMeP3UtZYbHz5T+D/4vf3zs
lnWxwxhXu7sN0/RroiiL/XwFMB6m4+Q33ir6NbxT9Gv2+062k/u78YHAf7Gfir8Jk18s5BOl8P0f33fbuO7DnChMxMnrWoxLAeU4zVuLYT2cLXQtJuM1+33Ghz4MYcoNycVDOa//foQ4XRs+di0x4/F9xz2ttuc3FPrXbYmTTRTLyVrsj7+z2J2xZoMUyqUihPEYiXN5i5CsX8M7Rb9m/9EXAelSFfpFf1DwnEV0Q4hzwbzUEGJtnEdvEeIi1Ba/scPpjl6xix7yUFI1hH982Zb+XJiMS9T4uAWXAYCn
i2CBRxgebwl8To14qQhyeE2/1+xHsaBrMTZ+Cj4q+jX/yyI4DGPwv34cnJ8SDylVhMu+WLYW8dkWAn/UYnd36hh8PX+Jh1SvxSC+qNoVvFX0c7mA7ryhNcMuMMy9DIEn8FC/hg8EHifk8bHDv32JX98xeRea+eHA0GGf5cjXDWEw3TguVZIkgXKc5i1C+Df8x+Otop/L/S1Csn4N71m8XdwclvRr4vVaCFuu6Y9di+d8/PquxVsePyh4zf6jCB21wL72ZyXlh9ViCn9laiGEL5tkGW81fE7N4Z1iP/SC
achE/Ro+/AlVW7qHzc6J2s0e/fSC1/sCCZ9KMcQAudgX4DSzeNV+Rf8Zwjc1xLT5Hwh8YbOCj5T+D/Hv/wTf2eBCGBPNxiOJ1BZzqffVrSbCHOlHyOlvwztFP86rfoSyfg1/V6Q4XZv9sZN1avp7As/lIlWksk4ePyr+a/qnjitzUML7P3fYQqyT17/8CaGLx/+dTzQPhJBEegXk1Nyv7ysg64eU6k45Sv8aNjMnqun3XYu3vP9lXwLbrOEjgf+iv6fwwP+Cqn0JrF+L3zMibtBJvwLY5i/Pf676QuMw
rpBq+o9XoJrXmLdt8ab1Ly2wIPyXR2gV/UnC2IVGZFg/N9KhR2QYD/Uz80rfYoZGZBj/RX+v4LX4D4r9WvyP7nT5FmYTgrHmXleFvNoXlFeX9L6g+MCN3hfkBtjSiIzQCXzW8KGTbf62RtcSOWleqOVZoFr08pbzX3v+I4Fn8yKnJsNdkUdn3DhhCn+ViiDGFM0Bi3+K4DrPfi5yuSTwV7EIIjybFz01CfCF6QhJN+Qp7AkPec3/2EGMnBc9Oy5HXtM/dDhChUTxf+y4CBN50Q25qF/Dz8UryPhpeP+P
hnzstu0oiOWK3iWBVFxjZFLAvKSGXNbP5VK/AtjmNvt9x+mUvahfAQ6v6Y8dNx3bVov33df2i+7LJjvHdTlKIKSa/0dDfo/IjA39PEKq9yXiPNcNOUDKOd54q+DnafHLmiiFd4T9OC/e/qMhx7YxXlD40HF62vRHBa/p77sUG5gOS3j80MEIY7wW/5HAQ20afuqwni/4mcB/sX/5E6+dFnZYrLOrHzAPaZInWuzUqDB5IgLlwu7UEPRDnZR+x+rHeHanhoBvnRH42iOla9Gk02wuhJCpjdP8S5SuRcdj
FO3ycvo8TvMYjbe9L3uXl4SsRf/EZ40wGutDosaFeTWJh7/qwxmYLuWCebovCXVinsc7wn6I1PR7Vn8bPlRb3mqMZv8znIGp8R8tT8MZlPeX+B9FwHVrWOKwmzEOfvxA373TCF+oUvBW0Z9+JdK8e6dF/RAvFoG/tD90cjp9XrBlmZufVOn/RN+dGy1doSpJoByneR8h/g3/8Xir4Llf30co24+9SJTerMJp4+0PnaxZsz8q+jV837V7zrzFoYtHR37fzB59sJAmeaIZBtO8s/sIn4d2CA8lYHYfShEe
83URwHjM8/r9B/8pPBU/2RemLWf0a/iewH/RPxD4L/EfFTy2qCw/R3dW9FnDzx3W/CV+R3c2douffv0xNAn9aiFNckjpWhDjcwqUC10LynitIaimZpH9Gt4T+C/6Q2H/dgwRXUwUWoHzek+wxL7b7RqG+LdtmSHwXxY4rKJffwSy/tZHkJcTrryKBY5LguX0iAKna11jhPhPfYmiL2J35+7RRRynYQ3aCZhy1+R3/eOfOHTW+p+bEz26b9buHC+NSMpcclewAW8VPPyV2amB7Oe9IHdqXGFPNKe+eLcf
laHBPHhMqQiZdYwhUZiiDX8WIWwzjggXv6M7OnbzbhdbTN5myb5sXq3IDIG/X6ATn37Fad5HKOP1WkDBQ9q4RtZcIzavkenzCkXkP/jfE/gvz29omheRdi3Gozth3G9ZVm8W637bfq3HnpL8Jl7y/CtZhDC+THf+CnPEK/UgBdKv4R2Bxw7z9vuuyBvgsU5umVXCa/a/DQmdWsPfRSh5WDyLpuc3dPhpQV7Djx1nZ1v8JkJ/vy9u94lq+HeNC5af+u+ODq4Clj/9UQsuy7aOifrZxcEnmt9LIGdqUYRP
KRKv4e+GkMNjnu7OcvZreP+nt910nuAp5q+TBMpxGjCvgX4j5gVYfBkCLjWPd52bj39joimdzCcKQnBuf46D8ZnmWhzxUIK2b9e/EUgWbyk8lyOzfftMXdT8AK9vWcL4zItWMOeQuCjqUzvcU1Di13dszBu3LLE+g7jw8Ru7Aglj2WT/VPZFUGpN/8zrb+oLHRXhuXHTDVPReUgSKJcGlRj/bdeejIe2MFNbCF/sgJB8AYNKTk/rK8DhNfsjgW+xRdpy9WVQeA8qobYv8RsJ/JdJhanrf0fRnX+TCfYY
LdnZuRb6vAJ/+rIW2rZojU207REaAo95oQj/6atlhvVoc+ZMc5cM8EyPGuHFbn75FCyBh/y+73FboVza+0rYz3jBDMoQXrM/8PY3bbyMCv7b5SKy5Q0Nyef4jRT+g/5J06+Uv1nRr8XvaEiOEAbXB5/oobE/MgE8K3lfAYS/J1iTJHvSG+YonIaH+slBpYjHcvQKEOlqn2GaTN9XQIwfmwucWnp/8wfdOFsofN9xKagnR78CNV72onz+zytQ4NvjPyl4rfyUGye3aTd7rkLc5n9hxTx6BY4QLGF+is3i
hjgmmuSQZxoihM9JIIbFWw0PraCHEzhvaLOC9wQee87jQ7fG/hcG4+wvBMgnuq3D6FyiUP6ukfRjd01IFFVdkmA5s0wlpmvoC1Sd+mVz191JAi+dg0npbk8uHuainoPBOhnNb1/gz2C6bTaufJBZ4rf+OWKP0oC9a+i3e0rixKdfJRdk/RreKfo1+58dwFeKIl0TPhD4L/GLlP4LWVz3wOLL7gzG6ytNReT9URkuX96C8c9wlkIbzhNnJ/0Nmz2v9aglWH7msKzj9Rag1PgPyW+8VfDFrwTeKfbzNOG9
Zj/wn9If/gyHCYsffdlbuSRmjDaMkGcGFQj/bWgu4zX9mv0fl9wT8gM+EPgv9kcF/21onrXJvLDei/0veHJozq5uyc/1OQ01+C4E6+x0NBq93RPlJHQRTL9BTD6JBTBQXhdBWT/Oty6CGA+RGt53XGrM00UQ47/YHwk8jJmm/54g5fRr8R8I/KctBwX++/M/iuD9Fi/b0eIXtOjjIUna2Ts+szsYyfEl3ip4jCzxTrFfw9+14H640rtEv9gfOnl1W9oNdOLLqZWkR+bhzurR9H+G2MXermPRhcASqVPO
pU5ySJk5ZhGvL7PI9mv6vYLXtywweRvsP30yvJjRBek4vp4dkz1Xl1n+DH23DEu/rInmfuXZg8+vfZJDyZPFeK3ZEXiYi4a3BB5iMJ/ojS8nSFO6XPLvdBX//F14z/rPWfHouPBB8R/zpf/xz/DMUXo3hAHyUKJPk8uppe4k1on149yfivTPMFZzNMvYDzIvDa1Tui/TrFbBYzneuCLhoeXMmSrat4zkfn0rEhmvxS8S+C/x6//xTNdRkUzdtlnnhnLJ5pRgOTM1IabTS7GM52wBUxOi/Rq+XGlh0jVv
f0v4b7eMYMu/DYpkz/W2ZHx6dP0xJHeQQrlekXFIDW8V/ZwV9d4d2XIe7/+M1fnm4M9rfS6K5fqSJ0zH8SgEcfNVy98geecYR9fZyW1hTHSP6zgbLEmUdgGnzltpm/BW0c9R+kBB+g3zrbMbWM+32Q2sX/M/dpy2Nv337MZvM6638bfue+75QD79qs8xJsxdK5wYgieXTO/jW+u0e47SQ8uxfARrNNb6RI//lvu6wySR3iKI5PIqJFVFAn/DGB7vCPth6mwt8AW1JddvGMPxaB+siMdytGqP8ByvtyX4
meG8MqX3wTLPnI/f+GcM9VbWuEz7WTQs5hsqYpAO5yK1RZx+mFfDsagLg3XyeK/Yr+GDol/zP3bwN6xfi39P4L/4PxD4L89/VOzX/L+28gsYDT93LTp5/PJnLI9F2d+8H43KRdsOJBgCnxsiwDeMKxk8pNIrwNmv4X2Hf/vif+g4P9v8L2d3sP/aDryewH/aQfhnvCviZVm2ZT1G6/uyJwrliYo9coDPKUBeUM70yBl8wz5qbP+Hk41eweuDMtl+LX6xgym4aEl9OYz/Ev9BwavrxYr9mv6Jwn+I//xn
HDqzjUsoKzkgSTyR5jxeMLtzagn9hpE83ir6+RAmfNWQI22afq/gNf2hkyOn4avPwyX9mCf+Er7/M1brnUf1FyKkSd5vc9z3hr4YwEAkljN9MZzukvD6Xcelhhge7xX9Gv7ozqM4fYlf7GBqnE7D9wQeUi1+A4HHpYDHj4p+7flPHcyb08zjZwL/Rf/RF7u6gzas628323sm75C0rrRhfEsuxclOQX/iKQpOdgr4JE+UwnvFfkiZHYhAw3f/I4Hn/KdfARnPW3e/AsEty17MoiYJ1pnk96/3iHaqth8e
fQ87yLy4ffFKd5+pasFbCg9y0fBO0U/w0lEGZDOjmTvKgPGK/qjZD3PUDwRhjIKvz8R9ff4jgf8S/4nCY5tZ/KzoJ+RVLTqVDbkN0boRUijXOxI4nYa3Cp7LkZmaRvZr+PN7JlI6DR86zmYuiomCqWlGQ1v8+m7r1y2Er168rwDGf4lf2RE96tdoj5Y77v0IaZJLrwDEfxrOZPv/9ksCxytwniw+nkf5wfBLYqyL0eodCQIPcmmY1JHxkNKvAPpt6iczuTa81/xX8OfU+JkOpi6Q+qSOiC9+pVuB67d8
uB7qbMLXU+MgXRN+VPDq3tMCP/Tr0f397eHIKfP3xOSPmdf8M1Uf2bRhOQeRbgh74qFcr8UJDMxRrcUxnrAFbRY5UxTpEBKmuSnoC9f4D/qDgtfiF+up/TdOTfiewGPPefzAbn+ewvibJv26rCl021rPAiYJ5pnNJkyKJNfwVsFzVoDNJiu90wbKt5ULgVf81/DPORjgLbaWt7/abLK2PgVmswnSr8V/IOz/Er97vxrnv4Yvj5J91z8X+nEsuF9BRyB2288MZk80g4GEo+AVQPjCEOZX8AqIeBPdHDJl
XgHG/oTBfGn/cxSM8bN1m0YLRnoFiAgDn/n49Qoe54Um1UCE5WfOTKohPNSG+UzfVwA94SKd8vxnAj8Oi98dppT+4xU4hhNmGYbcYEC+9d5NjC9egUuC5eAVEPH66pZsP9RPtwItXx+RXgHz939oRoTYu6rY33frvpl1+1v7hz/TOynif+fnSV5aArCkXuOukVxe3Bo3rV/DO0W/Zv9ZBCSfNf2h+6oZT4rpMeftv4ZDpppzbZG8RWDshtUMjt2pnH6FaepaAKYoRjdAjn99iwBOgXke7xT9+hq37L++
xo3xUHPrxmM5CvrGYznael8wGcRFno//yO59x2VGnxf9eOkTmhdtrwtBQzh127BsfZ5USLwdjmbTJJokiTLDIYT/uPce4Y2dtugxZRpCUb9mv1f85+jzCvyx5/LIzy2HlRe9l/poCbNCh1ITEWPxVsGz8ndWQrSflb8tCZDuy7wfXe0P+FDg7bZu3/Q/u9U+RuG9gdk+rfHorXUTpBCBJfTMEkzH8XRvAGvmbJF2vBVn1S4k5uk78zi8Zn/oOMs5ZN0b4FK0+X8+w3qN5P1OeP5sFeBb1njeb4PLn7ri
1njob5bzeKfgoRdMXQY/QCb6D38FR8lEvKY/dly6NvvPZ1jN8G7mXJVJFEj4JtVQeMRLxwEV/QreKfqfIxTMOhXlP8S0bjtk/VfiFxX9mv/VUvVn+wcCz0VRmp4j4txk/6Tg1etbjzJ8PIMtzNVq4iUJq/u5oeDpMozxaX9HE94W+JSOQCIdoAzL9kNb6DKM8IVOxf6g4RX9UYmf5n+vxV/RP3Q4cl+e36jgNfsnTb9i/0zhP5Tf5XgHqpWiEMd1hbT1BMHSL791w5gkT1Q/QYDxWj3kCPu/jGu84j8X
C3h1JPrtQ/xih1PLVmT61uMY/+0O4gsJnxB8Zpr/Yyd7q+HvehxqK/SrQ+tS8sSmeb+FPWLYj2bz/XX2zCWaJLc87wCMhvkmB8YX226LX6l3QMZr+p1iP/wVSt53QPP/lZDvwBHDsz8Qt3h0/Wc7m0SfW08OuT5Rj/F56wjg5d2vEv624qTcij+2/5Xo9YiM1/SHDlsO7Y9Db/slUboekfH6FB3GQ21QP6RvPYLx0FvN//EoQ3d7ap2b/J7ob1kGGyGfqTqm8L0f/EJIWLwl9Pe+P0o+lGAK73B9rc02
l9vJRPs9hUcSnC/Y+4fixEWRsj92WPMX+/uO8Bn/sfihYyOHywXdH0N5s6WI7o/BdJ/1z4X9wz5v2wKphj/boum9ftQ6iyn8VXoHOAxG0u8ATB2X4y3YMZXG1bLNvP2+w7998T90nIccEs2NMPo5PlEwN2Krq47OU+yfpvspfHPPDl+VdOGbc8FXJSFkS1so+f/xnhykH3skbePnUotzlLY6UOZiDEuirc+QW3LKeSnzE5R+zP/NPDPGMxsPGJ/b9IfuKxI9QxSnL2XofIZHOV7dGE2iGQckLH3fQ4Qv
bGV+Be+hqP88U3Rdxf+7vpOF9DtFf8N7SOCRNtb/oOCh/YUv9XpPkbo9fj2B//L8BkW/Fr+zPwq9lZ4f2Z84ymA5vxAGb9ycaLrpBPJ6n/ZOTeel1yOcZpivNE/OYXi8V+zX9AcVL+uPxzM4yrEPYesTXezq1hlKoJxpj+V0Ct7e+DTTkfR/mKNwin5oRcMcF/Jcsz8oeE1/7GQ7NfwxNt1nM6+J5n3kQJKotH0Etx/HWDAEJ1MwNrXnoZDg5y3Re8/Sxa/nQQj4a0HfMoTwd4Uafg0futLwkNLzGxgJ
8FzuTBmC6ZrsDwpe0/+0JSjCbfqPtgTHBuKV+A0dp4fIhW5LMB54TliRfq3Xuxj/m+dJ67LZPk9qj/F9f7R9c6LbtC6DgTyUlDGwJrr+vDYQ4fPIGuVI4e1bBobVHO3G7DYowby45ruEnzeJHuUr+OmZqXr46h04YnCeTzxyKtZzkgTLmX1YYjouL7APS9Sv4Z2i/9t6iaxTrwfabWGOpTQ/C+ZYCkpnN/sLY6LMHBX47Tt+JPCQaviJwEOMhq8+tXXhv9YD9XbKfggO8travSHwt6QFb6tN6bV+7RM7
7vDhiOPqhhCXYZnXmHgsSTztA06dSwDKq2EPEsJjXtyDxOjk8del6JXnEIP9qt9jjIdIDX/0y515v6VuzYBpLuNxm7eGfWAQU7zjLN52WJtsS/0MOJ1t+n2XfuP0pF95fCDwX+yPGb95E21M1PklbkPiNfv7In44naZ/OMrA8Qxm85yxb+HrdUOcLmtn+KoMHDacn5/09nlP93W0Y5Jk+SXJlB4fIny5Bg7youszEa/P9RF4QDX9XvNfn+tD+Lj1frCYNuxl+6y/J/CEhH1+wz/qfz+f+ZYWiNfiP3W4
tHA2S/uAWD2K/qNNd7479024ZbXLb80tcJJk/pLDX+t3AKYuaoGUL6BMXYx+43Jk6mKkAfO8ftJ/xPP+h46NHMiXx8eM56Kl4XtC/xf7Bw2vxG9U/NeeX/kOfMff7wAbP8X+8x2o5igmF8OaKJToaz44tZwLs+aD9Gt4p+jX7D/aAVGnhg9di828/bGTY67p749neLclPrrBrpAedalxLtEsEZ5hgbzbhRMPfpWeIYtX9DvNfkW/p/QDzRo+KHhsi7T2yq3V8WOz8xm+n6pxfRi21cZzAfnl4a/y+LLG
tOEtgYdWaHin2J94Hv/cewA041ygL/Qz5PzX9B/jAqThi/6+41K0xX/oeA0t+seOeGZ23/cI+UzpdTt3fVL93PV4niMcMeX2asIyWOOp3Zz8nlD4G8S36S/bAkp/2zwf7/+XeT6M4fLi6pHTzy/zVD2B/7KvvBoTEHty5fiPHZ8aU6o/hCPEPQtIYX9IihnUz8zzubGzR13vfon+5nUyIdP0B3l6jgzjAZKQV+8AxrO2kO+AbL+m3yv2c1EA+zFF+zX9UdMPc6HHxSBFka5J/0DgcS4wlomCd0DUr9l/
1sPlOa89ruv4g/y3vXQyRp9rxvoxL+2lwxhI9QtgUrrBDr7fE/22l47ThuNC18NYP6TiHp6/vQCm+3imRbwSt70sSFc/fPF/7phnSzx/Zlzqj77EtHoTEzVHVW97SOGvRcq3L4KQhTIFbwn9LJ7ui8j4T/tJl23Z18a+wP19BIzn+gL1ujP+PkLGm30wCn2+j6DgNfuHLmGw5Vr8En4k8OL+00r/UQenksPFH5ZIAj8/n+F+rfjy/M53oL6aPKxmyBSuFl6SlqvRXyTE8HhKv8zLV6PX+gleeAew/xjJ
jQlpmzX9kcB/sb+n8NhmFj8o9hN21f1x9Gy+2D91zLNtfP6zpl95fuc74KrPLjrnZkhb96RD/Le+kIznbKHHpNh+De872WYNH7p2m+l3oD1mrX2hb1/7st53677McUz0qHOHLSSax5ngV2adBuHv3fkvL5UBGa/pdxmf7nFK/OgWf+/81PD+iEHoxuk8c5Mv2L72XycJ3JF9S6gYYHxKAXPh8fawIXbLtXev2FAGJPjX2gYuRZJreMvqz6004OnnIOM5L8D+EdF+DR86rA1bDnn6SjoYLfmJ0O8ih9fi
P3Tc02rzfyTw0GcNX32nAOWi4ct9YA0xx/NDvu+2eTVj3kfqe7tNLtEkTzRJmL2QCH/vzqZ5tBdS1A95Zi+kqF/D330yqA3mhflqbH7E8Ojbx6VfbKJTb+JRxw/HvylR+CtTjwBkokXJUPCWwEOq4Z2C5+wC9Yhovz7P3I5h2nRRs2Z/r+Dhs6TrEYyHGE1/9SlulE7TP3Wct23P7x7b/e3zO+uRsZvDUeO4uz2+JgiT5KJQQr8DGI//ePzZnk/d0htb3m+RJFCO04D3EP1GtI0s3ir6udzpvjWXmtd/
9KvCPT6w1vkwQvrb4ur9sy3x5YXxRUZiDIs/nkM4xhh92N9RvXfLkiiUJx7+mqbULhsQXsnrtWG/xjgYD7Rh/pYkvFPsx3xpv1fsx3xp/3Xb8/ubaDmlv1p3e30zIF0lf6c0z/owrGH059+5Q+BKJ/OJcl8O+er/qMUPRoHAT93u+9FbWJfYGMepGBmlNHR9mFInPEzH8ag+DEe/xL/9ttzHuCSZrtu2/WAa1K9CeGJfMou3Cl7TT9lffkxDxldnTBhbePzRrwrn+fUwr2U9c0mgnEhzTmeeV20SeJwX
XR+feNsR2oo5UxnvCP3Lb123gvL2a/5r+p/5Qjk1qz92nM42/b2C1/SXZz4zkrgLgZKf+PEYn65xNX9r/5TxSi+ItX8+yvB5v+J21IzhsHD6JXq/FKcc/sq0xzL++uPxlsDn1E367z5Jgfmg3xN4nBePD5R+ZDOPj8czuMtxOPqO1kAK5fqcq4zEudRzrhxe0+8U/GbWZXO8fq/4r9kfOjm1pj92Ldp4fN9xEWqL/8Di257/qNiv4Sd2PyXHV+sORxmu9kKty24WyENK1YXleb2cOk/XAl5oCzEe8/Rf
agsLbchaTb9X9Gv4ox5BdspI1BYyfrb531P6P8R/0PCQEvixYz3n8q3aQrn8af7PlH5ghab/7FMf/YFlmvY8R7A7Y+2SaNs8hSHwOcUlb9hHhPAysq7HYWps/zKvZj3vpVkDN1d5/ZZo1g9SJzyOSHEXUIX/oj8q+vW1M4yHsWjdR4Qxbc9vJPBfnt9E4L+Uv7nbjoKz7fA5QarF/3wHyvd42E1vR8gnBJRLeyg4DI+3BL4Byeyh4JC8fq/Yj3n0Doj2a/rLPRSy//r6McZr9g8E/ov/I4H/Ev9JwWv6
5w7+xvnM4893oLpz3Q0/EwoK5eS8AIHHfyzeavqZHMG8AGztrtREv4KUp76QN++/lO6arfOZ/53/Mg9Sgr4QsDOF3wBfjOL/MaaKpguD7cvzQ0mCKd0W49++7WOR9ettsZxOs/8ZUzXolMa1qS/RnktdD7XEnGmLv93HiM5WrPs6TivUiSWYgvu4olVs+LYv/G/KUEsM9rAs9IcxnaIf4qUyxOm5t5Zx+KDgNf2xk+3UyxDU+T3+A4H/ti+8RT/v/9ThmMHUmAfp07g8VmVgW4dc0WYe0oY9rSn1PUVP
YeQ9rQBPWEHPLSE9X/C+4+zE/utlmI2FWg8Sb2ITnq8H2+JP3UsoPvO6DB9lqKwH1vNzlgvk8zAd8PT8JIfBcnp+ksPDXKT5SYjHGF6/V/Rr+LJPj33GfN2nx3icmtffK3hGM1OGvvs/KnjN/ukog/X9oLOf47e2GOP/fl8yxmeLsJy+NwGkxlRfr5Qxehlk9Ah3hUcCz1L1rCyTrrkeI/CK/lGzX9E/dYpORf/cwZh/P6N2jCvjeV+5DbHcW3NJFPq25Qj/sT8q6tfHNBj56YzWEYOjHMVwzkJdNP+O
eChBfXIuBZDzeKvob5hjFfWrMeg4m9v8Dx2ns01/VPS3nk+Qnxxvf1UPpNQyL9UDn/0/26JzP61x5TlEKMG/4v20dIok1/BWwXNWwP20kv0a/i6D0FpsOY8PHedtGz6y+tvif7dFEIkLCyNPZ2TiPU8Z93PWIFH+HgS+PwLxeSQ3z6OJiUI53R/h8Jin62KIT7QN7xX9OC+6DHD6NXxU8Fr8+g5j5mEe5xlTsh46ysA9z7vO5mfPL8IeahOfaEZccqkMQDxMB3ORygDEQ6rpr9pjlE7DewKPKfaiLgOc
/xo+Kvq1+PWFfo4K80N/bG+6NS6hD2G31m6QYjldBlK6PFsK0kG5VAZk/ZDSZYCzs81+33GYNvtDx8WsTX8k8F/i12f/ca3NydE8s4iHVLo7Iv2Ni1nskOhvWbeg2n/XQZz/WvzK7/t+L3/HuKS35/kSX37vLkmgXGoLMZ48JeO5byrK+PSrND8k26/hyzVfmLpBjsbmjJ+G9/8em2Obsf3S2JxLreGHjosZtJm3f+y4MtP2/CcFrz2/WbFfw5/vwFGPbss0rHF247LLlGkHEB6m0/BW0Q9/ZdqBK0Ue
Fl3pvszPeAL/N+uN0Nov/kcCz2GkvgCnX4vf0Ml2tu79+dvyc4xL+/Ncj7OuvP/hkhRUmiMFKdg5KpQL6I+K+rUxkSP0E1aw+lX/FXwg8IV+JX71uaY68pr/PYX/MEdbn2vSIyftP/v+/KciflOc1rlPNMkhr/dF2JLL4s96uLoT0vl5XiH9tk4AMYnXnoFV8JwtzJ2aCN86P9jisz4/iG3W7I8EPn81pcn+cv8Zxmv6hw7+xiF5/Ejgvzy/qeP8bPN/7rg3vq38ne9A7HpvvSvm1qEE/1q/A1yKJNfw
VsFzVrzvgGy/hi/nJbDNmv2ha7GZ1x+PZ9B323kGtOhDJUleggc8/QwwHiNxLuB8JcJDK8Q9Qel8pWi/pt8r+jX8/QxSCpiOiwVdD3F4Lf78nZJt8ePvlMR4el6A04M94vqD1d6PsKxuhfzH/WsA0zbHbRX92pjCKfpb28K/xQcC/yV+UcHr90tz6drwA4H/4v94lKGxi6P/TRtEJEmiehnC+G9rzjKes+UtQxj/ZZ3GK/5r+su2RI6ZXoY4zbz+vrB//y3Rjl+e3znHPXX2KAihWAdZpuvOHkTpMoDx
8C/9itO8ZUDG62vuGA91avq9gm+tR1p06n3q9ljQa+6cFbz/g6Jfwx9tmVnGYU57yXG69GuidJ8a4yHV8PfZPogh7oGl5alPPZhuXYwwHtfqYgpfzC9dvzI60vwe+o3DMPN7V7pixyPAa/o9gf82rpTxWvyqPZDis2jYAwls+Zv9Zzhm+l5wGS/mhb9dJT4zfVwpY5hx5VD155bV+vEfzkNc+C/P0Cr4hr1XGM9RdZ0H+6+VgaMdaI4Z0w6IOqH9TH/ym824Pynarz2/UfNfif+knadR8LN2nkfBn+9A
9X3vPfTXjcz93+1DzvgPfXKr4YFF+vxii+VoTIXy/qI/UPgP8Yuafr0vBLSRN2WL9g8KXm8HML7Qpug/xvXD2RZvZgtxtc4ukN61+/srs9aI8Hl8wvC4L1LjsbM83in2Jz6l4foikv0a/iyDa3B7vn/NRutMppf87tZeEnp+bwjd/lv3Kddl3po99onmx3j9KtUDGA+RGt4q+rGErgc4/RreK3guCvTcCqeNx8f621frdSf3et7X5uJi1XrgeIZHn3JwQ7jn2OLqzZwkOS3iQfrUn0F4nFrcTy/qx1ag
/oyoX8OXz5CzmccHAv9Ff1TwWvzOZ1jO01rjlthD2toeQ/y3+amy9dmMM1/0u8OHZ664D5svaV76QZJqbInxXI6iD0gPly9TlzD2w1/FcsghlbnyoPmvzNVHRb9mf6/o1/DDUQaO8eEQfDWmvSSYMmMr9BuXF1cXSfiGsZVof+tcPef5t3Xrdl+YvcTNvtTzC3lGa15d/Lh3I68OXchEv501L2bUPuufCHzLOA+Mra7Y/K3959hq6vZp3YYp9ctMcP5oAwBNvybK9KkQvuhNKHir6IdUqgc5/RreE/gv
+oOC19+BlI6741zT3yt4da2hwKdn8cX/sfDfzeO4BUjVvdR/7Gi64Ow4Bljqk6TYJ40k4N4YhMcYHm8V/RhZl0FZv4b3HWPb/aoq+KDgYS76PC+2n7NCui/hS/yHjusttOkv6+H5t/iFqEd5/ETgv9hfznExcRbif9TDYznPuk1HN/ZTXW4I/N/P82L9ScLYheZ5sX69LyLr1/sisn5ov76PFKaWbQHjorEc3/+msB1D4osWuCRXx0VFOpCLvg+S1Y9tkeYpkX7Nfk/oJ2xm8UHTr9hf1WOf49cT+L9f
ryJ0Sjmi9Sroc4MteK4e4bX4zUcZrscEbogm0fVo4icLeX2uPaXm8tLn2mWMXoah/oSHtGVMVOMb6iExZpr/UcFr9vcdF7M2+wcFr9k/djBmMIpt+qn1pnma5zlCuwgdoAxX9chyfR/ookXZX/jvDhF4mZfWi7B+bItUDyOd2tyKP2JwlKPdjfG5QXQ9d6RdksRnRJaQcxsIX2JgjmR/QsHL+p2Ch5TpTyB8DPU/LAfvsRI/2f9I2l/nwuOrvbCFty+Sxw8EnvNf6lNDPLaZ1//cCcuWOdn/WcXL+s8+
df9+98r4LdGtN9atiYe/SvUAxOfeJMgl8VI9APFYM493Cl6z3yv2a/hwxHDo/GSHMa9xLG6Z5z1LtvXXsvaO8Xm17JJDSsdQxmcrkC1vDFO6fL/Ihc/rX0AunbGU/dfsDwQe6oeUHpsr/jfuQ4T+f7F/UPDqfmYC/+X5TQpes38u1zxBurb4nfXI0adxflp8or997/0I+YJWeSxr+uZUjc8pkkSw4cRbBV/8SuCdYr+G9xS+8e/EB81/JX6x6VspvP5zbH6Xo2Ewzg6Ytq5ZtmCY/Ru/ZR4WTn/6NVFm
/wbCF2vxCv7oE06mW+d13wZj/bA8N+XQPLOHBeFbcgExEPVreKfo1+z3BH5Yh3CEE1GmPZxsZ4Nd/J5oP0/TNmOJFEM5tYbX9Ccq7ssX9Wt437V4K42PZfvV9ZLjGbhuG7ZpOz8vOcYJ0/RrovQzwPhv7zLGQ51cvuCcn2g/S99zfqJ+zf+g+K/Z/34DkLazuU/yl/4PnWKnYv+o4BvWrCbfDfNq9tkcpTbERJOkXL075XQZxHiIYXN8yiDGE9pY/U7RjzXX9YCM1/QHNn5t+qPivxa/o08wvd/CdC7E
bTLROcwnKs7XAwyUNO9jAnjOCnEPEGO/hvcKvnX/B+e/pj8q/mvx7zvuObXpHzpOW1v8RgL/5flNiv36+RIZr8XvGNtMsdvOY1h3f3w8ajYPJZBn2lKEh0gNbwk8zAXyTFvK4Nv0e8V/LgqgLRX91+yv9kB91t8T+C/6BwWv6R8V+zX9Z1vaV/s519EOkP+2n1TGtOwnrfGiHO3rvtNxVF03FTH6nmAKAyOq7QlOqUc/DvdO98Qn2rL/Az8/2f+BwH+J/6jgv645vdZSHmn7P3jky6P9H9PQWe+OTkui
8Tf3u+F4ZlyJ8Pl8BsOjcaWoX8M7Rb9mvyfwsmY0rhT1a/io+K/hq/PeF/KL/wOBh7lo+JHFtz2/SbFf839W9Gv48x043+MQ3Zbob1t7Y7EkU3rNEqcu0nHydw+UpF/DO0X/3ZhzeK/hFf+DFj9Ff+xw6sEOts+RS3yi3Jhq6vzuVnf3G9ajDMxQkngoQetFCI+RPN4q+vX9I7J+fR/bGo5/O+e53pZjPETCX+lnKOvX8P0fd75HmxvCkOg4r/OvxzxB3/cQ4bOWS6L3x2Q8pMx7KOKTBMrReyj6r+GD
gv92LuJ7/HoCL2uW2qLv9o+K/Vr8pqMMHuPC+eDxWoZJcsgz41L0233O4pXzeEp/iwSMS8XUnHVgXCr6r+GD4r+Gjwpei/9Zjzz7F5ZhjTZR4g6YS17nYU3/7r8AeGwPj7cKXtNP2Y/z4vFewWv6wxFD3w3ReLtye7nTr0yaNM+MfsN/PN4SeKhT0+8UvKbfK/Zr+s8YnmtOLsYp0fm86X9L9F7zeuXcml2Nv0+9nLyGtwSe47k1O0k/5vGanaRfw5f7Kb/7Hwn8F/29ol/DDwQep+bx41GGDh9inH1x
iwSUFDw9R4XxzE4GZo4K4TkrmDkqEa/Z7xX/Nf1B8V/DRy1+iv295n8e7HL6h6MMPPsJRxeCxxT+Ku4nRBhZjvYTMvo1vFP0a/Yf9QjjbZv+0LVo5vHxeAZDF6dlvvccbKO1xiUKJdJcccJjJJRLYxOsH+K5XMDdmCIe8/UzwHioU9Nf3Y0p6mT6hShvHH9e/9kvHLvNXTsQLnqMCfajL3TRnAf4lenbI/wzvtijesbAKvqxBPXtRbw+RyDbr/l/9mmm6i6WOBg3jbOfN+PdL2Y+UXHN5Eqd8Fhy88Ka
SYGvKY93Kh7+KqyZMNZiJLNmwvov66/3JNZ4Lf49gf/y/AZFv+b/0aex577U3oU90WtXuOF4Zr4V4Z86geGreR4CDzXLeKfqx3lV8zyi/xo+KPq1+B3tmbVd/7POjVyPKP2aKP0MMP7b2ifGQ53692MwfjaLWQO2mX4Gsn59vlTGa/GLSvw0fM/6jyn9Hsv69fsdZbymf1Ken+b/fJThuy4frxngRM8bwa5vQlZUaosgHko0vCXwEInzpdsiTv+9x5jT7xW8pv9oz225B2CbrHeeo/oeCJzu2x4IjNf0
u8OHdx9CGJcAaZsNhsC35Ih9oPH62o+sTdPvjxjccx3hPPXac1SPAZdaw1tFf2sMWjDcGiY9Qk956feKybc+6PeKyfrVtZPjGZ59s2Xwc2nlKYFy6RlifJmOzguuQ0t4/RnK9mv6PYmHuWh3Lmv65TYtKvq3/hjhhkSZfaEgRanzxfP+DwT+S/zHCl/7r+mfSDwdf65NPu/MXX/m6ORH4yOkSQ5/ZeohhM9JmvBWwRe20PUQxjMSZq4KeVvYn2acWPuDgtf0x46NdhO+p/R/8H84ysDY+d3EqbgvIEkg
/f3W3UzcXowaD3PBPN6LQeNLJKffKXhNv1f81/Bnv6y6o8+a3e6JYrnUnuN0XF5iv+xKDXlNv1P0a3iv4LEt0nwj9lnzP3ZytDV837U8Ld7+oeM0tD2/cm8qjhnmpTt9vj+/WcFrz2/541y653RZE/2tR+oAJcWvdH8IIDOF6RS8JfDYIiLful/P2Kzp951ip4IPCr55PxDjp+Z/X+gn4qfuB7o3G4BofbonNdfAUDOU6PdafYwcegcQ/ov/5ztw18Nxt6MPkOab94FEagdwOpyj3g4Ud/4DK/Q7hTj9
+rhO9r/1jAKnXx8TcHa24XsC/+X5DYp+DT8qeP2Mgmy/OiZQ8C3vwF2Gjh7TOlhMW+d3WjDSO1Dgzx6wz7RxboOzn7Orfge4dBo+KPZr+Hg8A99t3i73tzdy631JEoUSZu0U/Ub0bVi8VfRreKfgOevA2qlov4YPCl6LX7mXicuLx/fHM7zLwXL+bdadxyMShZLES+8RTJ3Hsygv6T3i9MO8pPeI06/h/RGDY3y8uSn6RDMi8cFY+8O/oj15TIqE1+sSGa/pdxQeak48sgXMT4j+a/ig4T/tMS/yasL3
BF5GSnvycBS1+I8KXovfpOG1PuVRhssYDHbZf2Oiv2Gd7zM2WaLODcB0XF70e8xhNLxT9Be5qHMDBF7xP2jxU/Sf7eHQ2Wgn3yf663cfQqbFMm4tAfUIxmMMi7eKfiLfuh4R9Wv4sy6tvkNxrnoSVO+XQbwskcphSh3nfh8ipDgXZo6KsZzH+67FWh4fjhhO9bdCJ/dpjGsI/Le+rYzXx3cYD6mG9wpeHd/9cd50IbowFvOtSYJ5uhxiPERqeKvgOSvAdxxE+zX88S76+11wJs5nVi+FCCyp30WM5PKi
30VOv4Z3in7Nfk/gx206mldMuXJUlmXTh7j1iXJzINK7WCBTXgreKviW9VdkP+aFO0cV/5FEale/2x8JvIyU+obf7R8U+zX8SOlHz1KYaznKoC+/SeK3eZyy5OKhnNsDUOOVvMj2gMNoeKfo1+yv7iT5jA8E/kv8oqJf879X9Gv44SgDtw/2/PrR/Dtbwj7xWQJ/FepyiC/n7d8cpbqc049toetyVr9iv1fwmv62+En1UJE66WeiwKyhi3gt/gOB5yR0PUTo//D8JwWv+T9r9utzvr7aT2WvbxHY9ysE
2n4sQ+HRvqbW7xJhvKbfafqt/C0GT+C5WDB7xMX4afjI62/aD9f/Y/zOerBqz73vlxXS1nl/iP+beX9OP2cL800YnE7BV/0xOp1pLQNZG/OnlwHCc/27RqLPmv9D1x4zZg8ETHdd4/4l/md/bOiO12YeylFUkqzrYFzicZq3DOLfnlq4AW8VfOvaU04NMU34co4D5sLaJYwJCmST/+WYoEjXhO8JPNSvzxcXqZH/mv7xKEPje/7VRINpaz3GYTg5cX73STfYYRiHRFvLUIvNYn+O8V+zPyj2c77UZYjD
a/p7xX9N/9Bh5Bf7x06OvGb/ROC/xH8+yvDUmdXuwSX668PmAuQb9qYj/Md5SlF/8SvdHxP1a3j/59DRTWdORYuXJG0+UHiYC6R0DGT9Gt4p+r+1BVjzt7aAs5y3P3ZczBrnh45naLtxsr9y/zuUJF66TwPjIVLDWwWvjUscgc+3pQLNkK/n+GT9EE8/Qzl+Gj7+Y/x6Rb8Wv2NcEa47Q23ol34Jy5wolOjvMcYX9fH1a6LM2t3127TPZl4ThRgN7wj8t/YY+gwpltNlQE6nzq8cz6CsS/xip36G9NvY
TsboYzusn7MFnBEQdWp4T+C/6H/2dEnpjH73MofX9PfZ/uKMA8Do36yV8erY7ihDdwyGza7eJfplfGsI/N+UIQ7Pyet+NUzHUak95vxvbY9bdEplSLRT/Ha1C3cecfLGTpAWO0aRBO1vRkiOp58hh8dI+hly9mt43+3j6octpYN8m/+BwH/x/6yL7/HNNE7rPFpjf2FKtOhvXb9KzwDic0sIeB5vFf3YFvoZcPo1/Nm3L+812XoTXIT029pvwhS7QEBe+nwz1vlt7ZfR07z224BpOD+No8j7f5bDsfuN
dvN+XpZtvUvKJckTPm71q3XORW5vJoFHufB4q+jX8E7Rr9l/1+cZnzR/8D9Q+A/+RwWv6e9Z+yGGx59983J/pNnCsvhEl2kZ1h7KG+b8QTqOF+f8EQbbIs75I4yGP++ARrZ9wAcFr/kfCfyX+PUKXrP/KAOxvFNkX6xxLtEkxxK6DEA8RvJ4q+AxX5WBw4frTv9+tb+4Ds9NxRzPrF8i/Md9fTU+SSDFuRffFBDsz78K/RpZv+Z/6LR0sv1Ri7+6l0ixX103UJ6f4v8xvollXWL7GLeRo3pdiNNpeKvg
m9eeAD7fPd1kv1fw3+YbZZ1MnyT6bt23fs93ZsfNh3mHNP2aKP0MMP7LGMkqeE2/U/DQF/oZyP7ra9Cyfn2MKevX7D/GmPGoS5bzg3SpX9Kvm/3tSYJ5pi5G+JSC41FdjPBQs6bfKfbn1JeEqYsZ+yGGx/PxK1Kz+PM9KvfVWR+G4BI93kQX1b2RhsDnEtyEt4p+KOHmXM/fYEn/gvcEHtqv4YOiv6Uuq9bCnR2PZ3bRo/BO1hYStT0p0l14ghfaE6xfwzsCf5Y6X1Ae7xX7Nf+D5j/IhXsG5R7jfV1G
681sFz8k+m3eO+H/ft4b6+dsoZ8B1q/hfZP/RL7kM+D08/jY5D+P75viz+PP8c3YDXGZ97sOjq6Pq5vjMG7RjNOypV9hmroMYHyeiQVyHm8JfJIkHlK6DMj6Nfu9ol/DV+f3kM8aPhL4L/p7Rb8W/0HRr+HPscHUGWtXPyf62zdrd8jfBRHwdZ8G4XMKRo76NLJ+KKH7NFgPyoXHe0W/Zn9Q9Gv4yMavzf/nnADnhfL8BgL/5fmPlH6MYfGThlf8nxW8Fv/lj+vftR/nJy9Tee2ITjeea+srj7eKfvir
vHZE69fw5zcZzt+I+WYx3/cdwPgv8YuKfs3+vkvIRGFemOfmWK5RIbCTuKeIlqd6tC/7Q+Mw2XMvRZirT00iCd0fu/EQg/Pi+2MUXtbvDh+ee8ac/YXz7v5x7ROfaPPYCuD/pk8JdS67m0JIVJ0nOnzwXd+73xQTzZ1qIMG/1j5wKXKlMm5uWnm8VfCafqfgYS70uyz7r+HDEcPQbesahi2vAQIeShKlY4jx3+aqZP36WXIZr+9rku1X5wuPGN59w/381uD0+50fn008ptK7BPF/8y5xeE2/U+xv3eMJ
MXGOS28SbYlhuQ549GmnbfrNwViTaWN9VODvsYKQVx1DVr+CdwQe0tYYYvsby6Hmf/6Zsz82xR/bBdY+rt9gu46jwOMHAv9F/6jhlec3HWVwKM/hztenLQH/bb4RYtrqMkvhOSqUQRbfWAY5+/UyWHj42f9I4QFtODuG8JgX9vkq9qv7CxX7tef37GPA6Zqe36zhFf3n+Oi5/9Qaf15t9dLqbKa37HftEf7eWPXkwuMtgYcSDe8U+wueWYOW7Cd48h1g9Sv4cp6J9ZnF9wT+i/8Dhf/w/Mr7LH792j97
CJvsnyj8h/jNmn7F//MdOG1Yo/Em+n6ZIE3yktLtQI0v31gZb1U8zIVuB2j7oRc4X9gO6Pbz+Oc+jb+0PxJ4Ki8O3/9xg+nWceu383If5y2m6dechl6Dx3hou4K3PJ7JEa3By3itLT9i8Mw19Xafh98eZ7dzvDjXhdNxvDBPwepk8a7LqWWdLN4reM3/QOC/xC8ez+C91yRsfv5ty25C4jGVngHEExIgp58BxmNbpD4loQ3plPqUrP2N4xpWv+J/VOKv7uk6nuG5F8LuYbvvgT/GRwRNabi9IAhfVCYy
3ir6MxLlC/eCSPo1vNfsh7nQzzDZmT8LdOUFqOZ/VPCa/T2B/xL/4SgDdzkczzstPKRQro8NOaSGtwqeswJ9N5CxX8Of7cnxHMy6BLxPwSR5w9kphL+TtOCtor9hb6Go/+P4GGKa7A8dF7M2fGS/q9CG7zt2TrbJ//M96Lu4mtFNif62dbUhUSxhygBInTG5PQIYFm81/QreEXgoKfKl+xSifsKvuk+B8PlJcHGp189EvL5HGesh8Kz/g4LnbAHjQyZabfGfFP81/TNV/j6U32N8OBwxWMJorFn6cIpO
miQEpd8BjId/Ct5q+vV6EOFZL+h6UNTP+QXqQUY/YRFdD8rx098B2U5Ff3Xn5+fnN1L4D+Vn0vCN84QQWeSi4M93YHy/SW/DhCn8VZwrFzE83rL4sj8zjvI+inUxozWczvSr2BcA+mFeOF+mLyDaL+1xl+PP5QjvWdN18vEbCHw/9r9hSPLEJ8rMlXMWNj3/ScFr/s8FPs6r3SOOX5Jz78D9HtrD0Rgg/fXHG7VCXhzbQ2QOZQveKvphXsw7kH4D2go8tIIeE4ymOwZNds53FofRzdOcJInPO1EAX8cA
4yEG51XHAOMh1fBOwUNK1wOy/Zr/QYmfZn/s0m/53CFI3WZ/T+C5XOh6AOOhzxp+PMpQdW/q9aE9jpfWnHC6cizE4S2J56zg15w4/LfvGWD71XHlEcPKhvO2Qc/xDTGE6TheimFKl6h12zOWYfFOw+O8pBiC1PeKFeD1tWukX4tfVOKv2d9r8Vfwg6Zfif/5Hh5j28Hb+Z6TmNfRLUmS6L2WfMrpMoTxxa5OnFc9thf163vBFPuTRaz9mv+a/dW9pUBPW/wigf8S/57Vz+ZVz++MIX3L3A/rsv/2RDkJ
06fBqe8DLs/XAwt53aeR8Ziv+zSi/Zp+T+Dt6lxwiWr4oOC1+EUCz3nBlAExfhp+UPRr/o9K/MdtHMeVx999atZz5fnPFP6D/0e/foxd78zs5rzT/Df/liVLLl7fB4bxuSt+ybm8wL5iEY95tK9YtF/T7wl8/iTJJYe8Xg9inzX9kcB/8b9X9Kvz3EVbiv3/tg/se/yq+R34eZ0m/TOBh7HQ9J/vQLkfN0Zvxx7Sb/txZQz5Dhw2HHXRFHpbnhJJEkxpGzAe/7F4S+D7o/kcZkh5vNPsV/R7zX7F/3Nc
MHZrMOclzeDvGC1s3iaqr9lh/Le96RifJHK+YB8MSgdz+Tq2et+INjx1R9mX8w3luCDp/DZXzUWuzf6hiB+xBwvkRddlMl7Tf9dlci56XcbhNfvPumxiy0CYjkpw/PhdGPDXhrcEPiHl3cXgW3+MniSHedHvAMZDjIYv23NOJ5bQ7Tmnmcf3f47xd9cbOyzE92SSPFGxT4bwz/Tog8S5gD4ZwuPUPN4p9kOe6ZOJ+jX/g+K/ho+Kfs3+cu8B9lnDDx2np+35jV1LmeHxU9fyzHj8rNivxf+oxybb7TP6
RrR3MeSRTPoVStBc+0x/LzrJNbxV8NM+TVPk8U7BYx7NtYv4pJnHBwKPkbz9UcFr9vfK89Pwg4LHedXvgGy/9vwmVn/b858V/drzO98B101+stNudhdCnyiUQJ5+BzC+SIck9Tsg4zX9lP2YSm25rL91P62ijbU/KnjN/57A47x4/KDgtfiNRxkC3/11PiYa+7j2o13dGGziE5XGthAP03Fy4rvHTzrjotmcGaZjTNmwf0fU07qPEeI5KpWhFgxdhnC6L/E/+4PVPY1HAM9vS5wUSrbZ9U6cn4CpMRLK
pbMNWH/eRsfqd4p+De8VvOZ/OGJ4vMvz6sNR34ZxzjufM3/JC0rHEOGLdJcc/wpiKOrX8E7R3/AeYDz2nPU/aHh9D49sv6K/V/Rr8Ru056/Ncx5lqFpz+kV/3m+cKCfh30MKqc0vafrb6lJev2z/+R5y2lrsDyS+3f6o6pftP+vSt02Na3AsDT70UdzLB1KXvQkZbxV86zPkLFfrgSMG1Z7MGLdtML+jOxsyD6hejmE64+0vDJDq5bjAQ1suqpfjjEGaef1e81/RH3j7URTJcnw8g+n8RtV0n0NYpmmI
S5JwfKLFN7Yq/N0mvnLIM/vpQN6yFYnWe1iQbYbj6+9pYN+wL5Cv23R/3dF3/rtHV3O6+eD4x/H5H7jjr8bfLcMrhzzzLoO8ZSuypN4HVNtmWL6KIfYN+wJ5HMNzvtZPczX+eCWYv+k7X1zj5VyYGIK8v+DfvVSVbYbnyxhy+hvHmEcMXWdDP5YzWlCC+UTBu4zwci7Muwzy/oJ/3uXaNsPxdAyx/vYY+s7EY0R079216xmXJGH4TN9yiPB3/fzKizR0OQR5y1ZkSV0Oa9sMy9cxRL5hXwoexfBcv7P9
8LRZ/Za+BXBKaP6m77tc428tr7xMQ7/Lb96yFbekfpcr2wzP1+Ww9g37UvJ1DGM3bsu0zrBmTxKOz5L3+6cIn88XADnk6RgWeYtWlG3aHUNkm+F49J0r5NuXNvGMYd+NveufrzKt46EpSTg+URBDhM9RAXLIMzEEectWJIpiWNtmOL6OIfYN+wJ5HMOh268ppqd1MuOQJBx/S571D4TP/QEghzwdwzJvyYqbljFEthmOx99bq33DvkAex3DspsUN9/z8uE1m8knC8YmC+XOEzzO/QA55OoYwb9mKROsY
ItsMx6NvGSPfsC+QxzGcunW0przzA0ownyi8W6bGy7nQMYR5f8HfMUS2GY6n+zZYf3Pfxh7laHLuved1O3pRt4TmEwXlEOFzyQLyMg1ZDkHeshWJonJY22Y4Hsew9g37UvJ1DG13tOjeL3fNPoXplyQcnyj4JgDC592zQA55OoYwb9mKROsYItsMx6N3GfmGfYE8jqHr+p+3vuj/QgnmEwX7ShBezoWOIcz7C/6OIbLNcDz9LmP97e+y75bZrO4H+0FJwvFZ8sQQ4/NcB5BDno5hkbdoBd0/RLYZjqf7
hxD/sX9oz3FKtPVa0yvB/E3fcUqNl3Phxilv3l/w7zilss3wPD3nUOtvL4f3XsunNd28e8/UUTz9PV6Ixzv0Wu9vlTXfuT8SdAbu4999b99Gf8/79aXk6xj23fqbl/vcUCqzScLxWfL2bRA+awVyyDN9G5i3aAX9LiPbDMfT7zLEf32Xz/WUsNbzpqeE47MErCVgfN4lub7PFPL0WgLIW7SCjiGyjeXpGEL81xiO3T7Y3t/zjuvys0OWMHyiYKyH8Hn0BuRFGnqsB/KWrUgUjfVq2wzHo3cZ+YZ9KXgU
w6mqz86r2G8Jzcv14XuV+7/Uh5IVQPIf1Ye1b9iXkq9i6K5v6i71ePqVYP6m4Ju8FV7OhYvhm/cX/BvDyjbD83S7XOtvbped7ewSf/M9zzeO0zgnCccnCtYCED5P/QI55Jm1AJC3bEWiaC2gts1wPBqnIN+wL5DHMXTdPNnJj/ds7VklJAnHJ/rGEOPzhhEghzwdQ5i3bEWidQyRbYbj6xhi37AvkMcxPOfP3Da8/aDhXHdIEpq/6fsu1/hbyysv09Dv8pu3bMUtqd/lyjbD86h/WPmGfSn5Ooah673b
3imV0R+jyyyh+UTBeBnh87MD8jINOV4GectWJIrGy7VthuNxDGvfsC8lX8fwHKe4pf5O4ivB/E1BOazwci5sOXzy/oIH5bC0zfA83abU+tvblPNcnA1jntgJYzxvtrgkHH9TsK5X4Z+VukcOeXZd78lbtuKWoHW90jbD82UMsW/YF8jjGA7deK7uP/dbbz72WcLwicI1qRp/z7m98iINsyb15i1bkShek6psMxyPyiHyDftS8CiGY7fNbrIr7OkmCccDSfp+FsI/e38fOeTpGKK8WSvKGNwx/Fu8J/Bf
xghnDM9xivd9jvE0jC7MScLxNwX7bSr8sxb2yCHP7rd58patuCVov01pm+H5MobYN+wL5FEM/VGOFhN8X5TDS8LxQJLKIcLnkgXkkGfKYZ03awVTDv8S7wn8x3LobbfMNtxn6Udz/ksSjk8UzmPX+Htm+pVDnpvHfvOWrUj/8Dx2ZZvheDROQb5hXyCPY+i6xZnxGUOsx4OwWcLwiYIYInyOCpAXaegYgrxlKxJFMaxtMxxPzNtUvmFfCh7F0Hfz4qb79z2c/5KE4xMFYz2Ez6M3IIc8M9YDectWpH9o
rFfbZjge7eFEvmFfII9jeIxTfna+v5MyrdPSxyTh+EThul6Nv1fKXjnkuXW9N2/ZikTxul5lm+F41KYg37AvkMcxjN149m+LtX0owXyioH+I8HIuTP8Q5P0F//QPa9sMx9PjFKy/eZzi+2IOdd8Xe399iuOlOdiU7l/nYGUrgOQ/mYPFvmFfII9jOHTrz9q3rtrGYbslNJ8oXJOq8fcq0ysv09BrUm/eshWJ4jWpyjbD8cRekco37EvJ1zEcOzPa33MNpF1C3JOE4zN9yyHCZy1ADnmmHIK8ZSuypC6H
tW2G5ev9h8g37AvkcQynoyz7+Tltvznnf0nC8Vnyrkkh/F3+XznkmTUpmLdoRab1mlRtm+F41MdGvmFfII9iGM7zJf2vOkMEJJjPFJxPqfFyLtz5lDfvL/j3fEplm2F5eu4L6W9uU8J5P6Bdhnv9fDrqzjFLGD5ReD9hjc+9FSAv0tB9G5C3bEWiqG9T22Y4HsUQ+YZ9KXgUQ5f20lbz9K8E8zcFcw4VXs6FnXN48v6CB3MOpW2G55kzPpX+9nJ4raessZ6BfiSYvymYx14jqYXOhZ3HfvL+ggfz2KVt
hueZeexKf3sMQzccgb+/H7KMc+jnJOH4RMEeToTPuzKBHPLMHk6Qt2xFomgPZ20by6Mzj8g37AvkcQzLfV9LmIaY12E5Xupjp3T/2seWrQCS/6SPjX3DvkAex7DvtnPmMc+ZpU+OJgnHJwrmDxE+90qBHPLM/CHIW7YiUTR/WNtmOL6OIfYN+wJ5HMOhc7/eL8VaB5RgPtE3hhgv58LcKwPy/oK/Y4hsMxxP14dYf3t9OBbv4hSG8TnTwfDSu5zS/eu7LFsBJP/Ju4x9w75AHsdwKs5wj+tgw5pPsDG8
dAY8pfvXM+CyFVnyn50Bx75hXyCPYhhN9wuDf9ayVjdFkyQcnyXvHk6Mz4uyr7zg6T2cMG/RikzrPZy1bYbj0VgP+YZ9KfxCMTzP0bupn57Zk3DuuT0lHH9T0D+s8E+P65FDnu0fPnnLVtwS1D8sbTM8X805IN+wL5DHMXT/37P0r3uW4lEfHPWEG2DNniQcDyRpHhvhcx0C5JBn5rHrvFkr6LXRv8V7Av9xbTSGzjk39s987drbOUk4PlHQt0H43FsAcsgzfRuQt2xFoqhvU9tmOB7PY9e+YV8gj2MY
u/W8GTHP0V77TLck4fhEwTw2wufSD+SQZ+axQd6yFYmieezaNsPxqF1GvmFfII9j2Hc/F4MLRZm9JBwPJKldxvhctF55wdPtcp03awX9Lv8t3hP4r+/y0K3rucvk3kl5/ksSjk8UlEOEv8/vv3LIM+UQ5C1bkf6hcljbZjge7SVGvmFfII9jeIxT5uMh3O9cXA5RknB8pm+7jPBZC5BDnmmXQd6yFVlSt8u1bYbl674N8g37Ankcw6m4J2mf05e3TgnHS/cspXT/es+SbMUt+a/uWcK+YV8gj2LYHzFw
0U93/9evP79nCcNn+sYQ4bMWIC/S0DEEectWZEkdw9o2w/J1/xD5hn0peBRD252vxbunaRuMuSU0nyjoHyL8vVfKgH1Thtk39fQPQd6yFYmi/mFtG8sT68uVb9iXkq9j6LrQW3/XAfu4HuPFJOH4RN8YYnweAAM55OkYwrxlKxKtY4hsMxyP3mXkG/YF8jiGRx6T3VyEbXiScDyQpPVlhM96gRzyzPpynTdrBd23+Vu8J/Af+zb9tZ4yj3fffO0HNyYJxydarKdU+GeF5JFDnl1PefKWrUiUWE8pbTMc
j8oh8g37Ankcw+t+bjMN8K7EJOH4RMFYD+FzpxnIIc+M9UDeshX0HZLINsPx9B2SEP/xDsm+70zsR/+0mdtu+1tC85mCu/tq/H0b3ysv09B39715y1ZkCbq7r7LNsDxuUyrfsC8lX8fwGKdE+7v75uaoOsOaJByfJe84BeHvfukrhzwzToF5i1ZkWo9TatsMx+M52No37AvkcQzHLmzO3ns8t/H8tHSScHyioF1G+NzSAjnkmXYZ5C1bkShql2vbDMfXMcS+YV8gj2M4dePiQllGoATziYL+IcLLuTD9
Q5D3F/zTP6xtMxzP7INF+pvX9YZrHtpPTxlJI9EkofmbgnnsCv/MTD/yMg0zj/3kLVtxS9A8dmmb4fk6hrVv2JeSr2Nou9k7c383Y1/mo+ZNEo5PFJwLQPi80x/IIc+cCwB5y1Ykis4F1LYZjkftMvIN+wJ5HMPThiHWY8FXgvmbvuWwxsu5cOXwzfsL/i2HlW2G5+k9S7X+9nf5qFNnO5d3IyUJxwNJPvNY4+9TjK8c8tyZxypv1gruzOPf4T2B/zhOGUI393Yq702EEswnCt5lhJdzYd5lkPcX/PMu
17YZjqfLIdbfXg5jt8Wjh1mevb0kHA8kqRwifC5ZQA55phzWebNWMOXwL/GewH8th31x995vXSc7ZAnDS3f3pXT/enefbEWi/93dfdg37EvBoxgO1/nj2ZQ7h04Jzz+S5/zybKhnB+Uvz59fnlXNfDn8W7wn8F/L4Yju3oM36FG8dnef+WQDd3cfzwPJf3Z3XynGvpR8HcOpM1P07zh7DS7eEprP9I0hwmctQF6mIWMI8patyJI6hrVthuVxDCvfsC8lX8VwPMvROMZcCQR7/HNJwvE3fcthjb+1vHLI
c+XwzVu24pbU5bCyzfB8da8I8g37Ankcw2OcstreFXuok4TjgST1bRA+9xaAHPJM36bOm7WCrg//Fu8J/Mf6cDxtGO39/cMtzP15h8kp4fibgnJY4Z+S9cghz5bDJ2/ZiluCymFpm+H5at4G+YZ9gTyO4XmO/l3bX9bzX5JwfKLwHH2Nv0/Gv3LIc+fo37xlK9I/fI6+ss1wPDoXgHzDvkAexzB0dnRDeYc6lGA+UXB3H8LLuTB394G8v+Cfu/tq2wzH0+MUrL95nDLGLk5uvc9XLfO02SFJOD7RN4YY
n2eLgBzydAxh3rIVidYxRLYZjkflEPmGfYE8jmHfWRcGn2O/2WUcxyTh+ERBOUT4/GSBHPJMOQR5y1YkisphbZvheFQfIt+wL5DHMRy6aN363mGw9nG8JTSfKCiHCJ9LFpCXachyCPKWrUgUlcPaNsPxRP+w8g37UvJ1DMcuzM4O93lxt/brlCQcnyhYT0H43KcCcsgz6ykgb9mKRNF6Sm2b4Xi07wv5hn2BPI7hdJQjsw7P/qx53F2ScPwtecthjb9L1iuHPFcOYd6SFTety2Flm+F43D+sfcO+QB7F
cDLddMD2987CX2+ShONvyR1DjM9ni4Ac8nQMy7wlK25axhDZZjgex7D2DfsCeRxD2513Fr1nL84zBLeE5hMF+20Q/r6b6JWXacj9NiBv2Qr6bAWyzXA8fbai1P/pbMXkuria3wjTzreE5hMF7zLC57cTyMs05LsM8patSBS9y7VthuPJGM6l/tqXkq9j6LvzIJx77sUZ+mNQf0k4PlHQt0H43FsBcsgzfRuQt2xFoqhvU9vG8vhsRe0b9gXyOIbn91P8PFT+vRLM3xTMwVZ4ORd2DvbJ+wsezMGWtgk8
c59Dpb95nDLF7nifn3sg5mEe5zlJOD7RN4YYn7ffAjnk6RjCvGUrEq1jiGwzHF/HEPuGfYE8jmE5TpFHGPo4pSUXfZzyBf/v4xROf3s5HDpzXizo7mtc1mVfkoTjM33fZYTPWoAc8sy7DPKWrciS+l2ubTMsX58BR75hXyCPYzh2ZX1/tj+3hOalNgW2X3/fpshW0O3y37cp2Lev7fJ1PiVO4T4vPv4mmyQcf1PQplT4p5Z+5JBn25Qnb9mKW4LalNI2w/P1OfraN+wL5OsYhrMcRTBXce2ZTRKOTxSU
Q4TPJQvIIc+UQ5C3bMVG7iVGthmOR/M2yDfsyybsJQ6HD+fXme/yuxwVZJyShOMTBfd9IXw+4wbkkGfu+wJ5y1Ykiu77qm1jeTR/iHzDvkAex/CwYbfL8x3Lcxm1zxKGz/R9lxE+awHyIg39LoO8ZSuypH6Xa9sMy6N9DrVv2JeCRzE8x9xhq+8deSWYv+lbH9Z4OReuPnzz/oIH30IqbTM8T/exa/2tfZtwfo9+9va+82/b5vMszCXh+EzBudEaf58EfeWQ586NvnnLVmQJOjda2WZYvq4PkW/YF8jj
GMZuH/vh/j3dyZQkHJ8omLdB+Pt81iuHPDNvA/KWraDvqkK2GY6n76qC+G93VQXTd8fgZu/vs3RLP9gtSxg+U3AfbI2/b3h95UUa5j7YN2/ZiixB98FWthmWr99l5Bv2peBRDIdu3M3s7vpyXiY/ZAnDJwrOBSB87lMBeZGGPhcA8patSBSdC6htMxyPYoh8w74UPIrh2IXxXDvMPw3nLGSWMHyiYD0F4fMKCZAXaej1FJC3bEWiaD2lts1wPIoh8g37UvAohlO37ja4Yu9nknA8kOR7RWr8fVPIK4c8
d69IlTdrBb3f5m/xnsB/228TrOnc3I9hgTdTJAnHJwrOPCJ8roeBHPLMmUeQt2xFeSfHc+axts1wPFrXQ759udPjjKHtzjP67+/r2ve3hOYTBWtSCJ/nOoC8TEOuSYG8ZSsSRWtStW2G44k5h8o37EvJ1zF0XZhcNZ6GEswnCupDhJdzYepDkPcX/FMf1rYZjqf72Fh/cx/b+s6PNprh3gU4Ob8mCccnCuaxET7PTAM55Jl5bJC3bEWiaB67ts1wPJrHRr5hXyCPYxjq/dT3uqPheGU/9vCtTmb2YwtW
cPfO/cN+7Mq3b2ujwcbuqGvHuXyXgQTziYJ3GeHlXJh3GeT9Bf+8y7VthuOZdxnpb3+X+87aOIRi//stoflEwfwhwucZQSAv05DzhyBv2Qr6XACyjeXpcwGl/i/nAoIdOrcMJhaxhxLMJwr6Nggv58L0bUDeX/BP36a2zXA8cy8x0t9eDuvzKWF/awWal+vDM92/14eSFUDyH9WHtW/Yl5KvY1h+j36dzs8o5p47w0sxTOn+NYayFUDyn8QQ+4Z9gTyKobvOcNv7bvIpTP00JgnHJ1qcAa/wz6nuRw55
9gz4k7dsRaLEGfDSNsPx+H7s2jfsC+RxDG1Zjn7WPHdXMrxYDq90/1wORSuA5L8ph8g37AvkcQyvc/TzM77xm7lOk58Shr8pOEdf4Z+T6Y+8SMOdo3/ylq24JegcfWmb4fn63rnaN+xLwaMY+i4czwDsF9vPNYUkoflE4d0sNf6+beWVl2nou1nevGUrEsV3s1S2GY4n+jaVb9iXkq9jGDo7Bzc+a/jb7IZbQvOJgv4hwuceH5CXacj+IchbtiJR1D+sbTMcT9yzVPmGfSn5Oobn91PCsCww3reE5m8K
1vUq/LNS9sjLNMy63pO3bAVdDpFthuepcljq/1YO+240rncTrNmThOOBJN8hWePvWyFfOeS5OySrvFkrmDvG/xLvCfzHOVg3/H8P5z/u4Tze/s6F6J979czq/ZIlDJ8oGOshfB49AXmRhh7rgbxlKxJFY73aNsPxKIbIN+xLwaMYTkcf2fzKO12ShOOBJPexa/zda37lkOf62FXerBXM+eW/xHsC//Fd9ke72vfTM54Y5uk8B31KOD5R0C4jfG5pgRzyTLsM8patSBS1y7VthuOJvcSVb9gXyOMY2m48
SvC9X2xfT+uShOMTBW0KwudWAsghz7QpIG/ZikRRm1LbZjge32Va+4Z9gTyOoSvO6Izz+S9JOF4645PS/esZH9mK9O+/O+ODfcO+QB7H8KwP4vbseV9XY39ZwvA3fdvlGn9reeVFGqZdfvOWrbgldbtc2WZ4Ht0RVPmGfSl4FMPQ7T46U97tfEk4HkhSOUT4XLKAHPJMOazzZq1g7nb+S7wn8F/blNjF0Y7lN12hBPOJgrNmCC/nwpw1A3l/wT9nzWrbDMfT/UOsv7l/6PsuODs9Tea+7NZkCcMnCuYc
ED7PIgB5kYaecwB5y1YkiuYcatsMx6MYIt+wLwWPYjgc76Id/VC+y6eE44Ekv8s1/n47XznkuXe5ypu1gnuX/w7vCfzXd3ns1nNf5F7sWbokHA8kac8Swt/zlq8c8syepTpv1gpmz9Jf4j2B/xrD6fq2W/+MIbarN58kNH9TcKduhb+1vPIyDd0uv3nLVtwSdKduaZvheTT3VfmGfSn5Koah+vbvMp7fskl3BjK8tBaQ0v3rWoBsBZD8N98ORr5hXyCPY1iup/yG+Wm9OF5cG73S/fPaqGgFkPw3a6PI
N+xLwaMYnjYcY8S7rornJzezhOFv+sawxt9aXnmRhonhm7dsxS2pY1jZZni+iiHyDftS8CiGHu05gjuHKF7bs/Sf3CEpWAEk/9meJeYOyYHm6xie+77cr7/3/K5pJHpKOP6moE2p8E8r8cghz7YpT96yFbcEtSmlbYbn632wtW/YF8jjGJ7rKf0cqvfslWD+puBdrvByLuy7/OT9BQ/e5dI2w/P0PHatv3mcEvpzPzK4i3ezts8Shk8U9A8R/hmmP/IiDd0/BHnLViSK+oe1bYbjifN6lW/Yl4JHMfz/
eso/r6dc36MPsT4j/kowf1OwNlrh5VzYtdEn7y94sDZa2mZ4njnzWOlvj+E5Tukd2As/nOeJkoTmbwrqwwr/1DDu3SsC0zD14ZO3bMUtQfVhaZvheWIvcV/qr30p+SqG0XTnOYUbt03nvyTh+ETBGXCEz6e6gRzyzBlwkLdsRfqHzoDXthmOR+dGkW/YF8jjGNounmfHn0vp1/0ozknC8ImC+UOEz91SIC/S0POHIG/ZikTR/GFtm+F4fOax9g37UvAohq5zwf/ubygtv2Vf9iTh+ETh+nKNv1eMXznk
ufXlN2/ZikTx+nJlm+F4NF5GvmFfII9jeI5TnInF+aok4fibgj52hX96zY8c8mwf+8lbtoI+a4ZsMzxPnTWD+I9nzeI5TgnL853wbVm8yRKGvylolyv809I98iIN1y4/ectW3BLULpe2GZ6v3mXkG/al4FEMYxeN24ZyJQRIMJ8oqA8RXs6FqQ9B3l/wT31Y22Y4nllPQfqb+zax78xgt/DcQTL7fkoSjs/0LYcIn7UAOeSZcgjylq3Ikroc1rYZlkd3s9S+YV8gj2M4dPNgp7ucxj7OcU0Sjk8U7LdB
+Ht/xSuHPLPfBuQtW5Eo2m9T28bydQyxb9gXyOMYjp0b+lDeTQ4lmE8UtMsIL+fCtMsg7y/4p12ubTMcz5zxQfob3+X/AQ==
""")) {
            let id = Int(row[0])!
            result[id] = row.dropFirst().map { code in
                let bytes = Array(code)
                var colors = stride(from:0,to:54,by:6).map { Int(String(bytes[$0..<($0+6)]),radix:16)! }
                colors.append(Int(String(bytes[54..<61]),radix:16)!)
                colors.append(Int(String(bytes[61..<63]),radix:16)!)
                return colors
            }
        }
        return result
    }()
    static let colleges = rows(Pack.colleges).map { School($0,hs:false) }
    static let schools = rows(Pack.highSchools).map { School($0,hs:true) }
    static let collegeIndex = Dictionary(uniqueKeysWithValues:colleges.map { ($0.id,$0) })
    static let highIndex = Dictionary(uniqueKeysWithValues:schools.map { ($0.id,$0) })
    static let players = Dictionary(grouping:rows(Pack.players)) { Int($0[0]) ?? 0 }
    static let schedules = Dictionary(grouping:rows(Pack.fixtures).map { $0.map { Int($0) ?? 0 } }) { $0[0] }
    static func team(_ id: Int) -> School {
        if NFL.ids.contains(id) { return NFL.teams[id]! }
        return (id > 10000 ? highIndex[id] : collegeIndex[id]) ?? colleges[0]
    }

    static func create(_ position: String, _ quality: Int, _ year: Int, _ dice: inout Dice) -> Athlete {
        let pool = players[141] ?? []
        let first = ["Alex","Max","Cameron","Isaiah","Jaylen","Devin","Joe","Cole","Josh","Will","Kai","John","Aiden","Luke","Marcus","Aaron"]
        let last = ["Lewis","West","King","Davis","Reed","Burke","May","Watkins","Young","Moss","Evans","Clark","Wells","Frost","Moore","Baker","Swift","Starr"]
        let family = dice.draw(4)==0 && !pool.isEmpty ? String(pool[dice.draw(pool.count)][1].split(separator:" ").last ?? "Hill") : last[dice.draw(last.count)]
        let name = first[dice.draw(first.count)] + " " + family
        let traits = (0..<4).map { i in bound(quality+dice.draw(5)-2 + (i==2 && position=="WR" ? 1:0),1,10) }
        let maxes = traits.map { min(10,$0+dice.draw(4)) }
        return Athlete(name:name,position:position,year:year,traits:traits,ceiling:maxes)
    }

    static func roster(_ uid: Int) -> [Athlete] {
        if NFL.ids.contains(uid) { return NFL.clubs[uid]!.lineup }
        var dice = Dice(value:UInt64(max(1,uid)))
        let school = team(uid)
        var rows = players[uid] ?? []
        // Roll the profile separately to preserve the existing generated
        // names, ratings and ordering for schools without community rows.
        var profile = Dice(value:UInt64(max(1,uid)) ^ 0x52424327)
        let group: [Athlete] = positions.map { pos in
            let yr = 1+dice.draw(4)
            var p = create(pos,school.power,yr,&dice)
            if let index = rows.firstIndex(where:{ $0[3] == pos }) {
                let row = rows.remove(at:index)
                p.name = row[1]; p.year = bound(Int(row[2]) ?? yr,1,5)
                for j in 0..<4 {
                    p.traits[j] = bound(Int(row[j+4]) ?? p.traits[j],1,10)
                    p.ceiling[j] = bound(Int(row[j+8]) ?? p.ceiling[j],p.traits[j],10)
                }
            }
            p.morale = p.year == 1 ? 40+profile.draw(61):1+profile.draw(100)
            // Normalize the web roster's 0...99 progress to the native 25 XP bar.
            p.xp = p.year == 1 ? 0:profile.draw(100)/4
            let u = Double(profile.draw(10000))/10000
            let maximum = profile.draw(100) < 2 ? 100:bound(90+Int(10*u*u),93,100)
            let grade = 82+profile.draw(maximum-81)
            p.gpa = grade <= 82 ? 27:grade <= 86 ? 30:grade <= 89 ? 33:grade <= 92 ? 37:40
            return p
        }
        // Order fresh teams within each position, keeping custom swaps
        // and existing saves untouched.
        var pool = group
        return positions.map { pos in
            let i = pool.indices.filter { pool[$0].position == pos }.max {
                pool[$0].traits.reduce(0,+) < pool[$1].traits.reduce(0,+)
            }!
            return pool.remove(at:i)
        }
    }
}

struct Fixture: Codable, Identifiable {
    var id = UUID()
    var week: Int, away: Int, home: Int, title: String = ""
    var a = -1, h = -1
    var played: Bool { a >= 0 }
    var winner: Int { a > h ? away : home }
    func involves(_ id: Int) -> Bool { away == id || home == id }
    func other(_ id: Int) -> Int { away == id ? home : away }
    func score(_ id: Int) -> String {
        if !played { return "" }
        return (winner == id ? "W " : "L ") + (id == away ? "\(a)-\(h)" : "\(h)-\(a)")
    }
    mutating func sim() {
        let x = Campus.team(away), y = Campus.team(home)
        a = max(0, Int.random(in:7...38) + (x.offense-y.defense)*2)
        h = max(0, Int.random(in:9...40) + (y.offense-x.defense)*2)
        if a == h { h += 3 }
    }
}

struct Prospect: Codable, Identifiable {
    let player: Athlete
    var id: UUID { player.id }
    var interest: Int, hours = 0, board = false, signed = false, visited = false
    var transfer: Bool { player.year > 1 }
}

struct Program: Codable {
    var school: Int, coach: String
    var year = 1, week = 1, roster: [Athlete]
    var credits = 15, fans = 52, security = 65, stadium = 2, training = 2, rehab = 2
    var staff = [2,2], intensity = 1, automatic = false
    var prospects = [Prospect](), phase = 0, news = [String]()
    var games = [Fixture](), wins = [Int:Int](), losses = [Int:Int]()
    var totals = LineStats(), last = LineStats(), history = [String]()
    var grades = [Double](), interest = [Int:Int](), offers = [Int]()
    var visits = [Int](), lastVisit = 0, signed = 0, favorite = 64, ability = 3
    var pool = [Int](), seeds = [Int](), bracket = [Int]()
    var team: School { Campus.team(school) }
    var career: Bool { school > 10000 }
    var schools: [School] { career ? Campus.schools.filter { $0.state == team.state } : Campus.colleges.filter { $0.level == team.level } }
    var seasonEnd: Int { career ? 10 : (team.level == "D2" ? 11:14) }
    var remaining: Int { 30 + training*5 - prospects.reduce(0){$0+$1.hours} }
    var schedule: [Fixture] { games.filter { $0.involves(school) } }
    var next: Fixture? { games.first { $0.week==week && $0.involves(school) && !$0.played } }
    var record: String { "\(wins[school,default:0])-\(losses[school,default:0])" }
    var grade: Double {
        var weight = 0.0, sum = 0.0
        for (i,g) in grades.enumerated() { let w = 1+0.5*Double(i); weight += w; sum += g*w }
        return sum/max(1,weight)
    }
    var rankings: [Int] {
        var points = [Int:Int]()
        for uid in pool {
            points[uid] = 12*wins[uid,default:0] - 8*losses[uid,default:0] + 2*Campus.team(uid).power
        }
        return pool.sorted { points[$0,default:0] > points[$1,default:0] }
    }
    var stageTitle: String {
        if career && phase > 0 { return signed == 0 ? "SIGNING DAY" : "COMMITTED" }
        if phase > 0 { return ["","PORTAL 1","PORTAL 2","OFFER 1","OFFER 2","SIGNING DAY"][phase] }
        return next?.title.isEmpty == false ? next!.title : "WEEK \(week)"
    }
    init(school: Int, name: String, stars: Int = 3, favorite: Int = 64) {
        self.school = school; coach = name; roster = Campus.roster(school)
        ability = stars; self.favorite = favorite
        if career { roster[0].name = coach; roster[0].traits = Array(repeating:min(10,stars+4),count:4) }
        startYear()
    }
    mutating func startYear() {
        games = []; wins = [:]; losses = [:]; week = 1; phase = 0; bracket = []; seeds = []
        totals = LineStats(); last = LineStats(); prospects = []
        for i in roster.indices { roster[i].seasonReceiving = nil }
        let clubs = schools
        pool = clubs.map(\.id)
        if career {
            let local = clubs.filter { $0.id != school && $0.conference == team.conference }.shuffled()
            let rest = clubs.filter { $0.id != school && $0.conference != team.conference }.shuffled()
            let rivals = local + rest
            for w in 1...10 {
                let other = rivals.isEmpty ? (school==10001 ? 10002:10001) : rivals[(w-1)%rivals.count].id
                games.append(Fixture(week:w,away:w%2==0 ? school:other,home:w%2==0 ? other:school))
            }
            return
        }
        if team.level == "D2" {
            for w in 1...11 {
                var pending = clubs.shuffled()
                while let t = pending.popLast(), !pending.isEmpty {
                    let options = pending.indices.filter { i in !games.contains { $0.involves(t.id) && $0.involves(pending[i].id) } }
                    let j = options.first { pending[$0].conference == t.conference } ?? options.first ?? 0
                    let other = pending.remove(at:j)
                    games.append(Fixture(week:w,away:t.id,home:other.id))
                }
            }
        } else {
            for row in Campus.schedules[(year-1)%16+1] ?? [] where row.count == 4 && row[1] > 0 {
                games.append(Fixture(week:row[1],away:row[2],home:row[3]))
            }
        }
        addProspects(transfers:false)
    }
    mutating func addProspects(transfers: Bool) {
        var random = Dice(value:UInt64(year*100000+school+(transfers ? 55000 : 0)))
        for i in 0..<(transfers ? 16 : 48) {
            let rating = 3 + random.draw(6)
            let age = transfers ? 2+random.draw(3) : 1
            let p = Campus.create(Campus.positions[i%24],rating,age,&random)
            prospects.append(Prospect(player:p,interest:bound(26+team.power*3-rating*3+random.draw(20))))
        }
    }
    mutating func recruit() {
        if automatic {
            let choices = prospects.indices.filter { !prospects[$0].signed }.sorted { prospects[$0].interest > prospects[$1].interest }
            for i in choices.prefix(6) where remaining >= 5 {
                prospects[i].board = true; prospects[i].hours += min(10,remaining)
            }
        }
        var count = prospects.filter(\.signed).count
        for i in prospects.indices where prospects[i].board && !prospects[i].signed {
            var p = prospects[i]
            p.interest = bound(p.interest + p.hours + (p.hours > 0 ? training : -2))
            p.hours = 0
            if week >= 6 && p.interest >= (phase > 2 ? 65:88) && count < 8 {
                count += 1; p.signed = true
                news.insert(p.player.name+" committed",at:0)
            }
            prospects[i] = p
        }
    }
    mutating func addResult(_ i: Int) {
        let g = games[i]
        wins[g.winner,default:0] += 1; losses[g.other(g.winner),default:0] += 1
    }
    // roster-overhaul.js rb27XpTarget for the statistics tracked by
    // NativePass. The unmodeled development multiplier defaults to 1.
    func earnedXP(_ slot: Int,_ match: Match) -> Int {
        let line = match.stats[0]
        var base = Double(training)*2
        var bonus = 0.0
        switch slot {
        case 0:
            bonus = Double(line.yards+line.qbRush)*0.1
            bonus += Double(line.touchdowns+line.qbTD-line.picks-line.sacks)*2.5
        case 1:
            bonus = Double(line.rush-line.qbRush-(line.sackYards ?? 0))*0.3
            bonus += Double(line.receiving[4])*0.25
            bonus += Double(line.rushingTD-line.qbTD+line.scores[4])*5
        case 2...5:
            if let n = DepthChart.receiverSlots.firstIndex(of:slot) {
                bonus = Double(line.receiving[n])*(slot == 5 ? 0.3:0.2)+Double(line.scores[n])*5
            }
        case 6...10: base += 6
        case 11...21:
            let n = DepthChart.coverageSlots.firstIndex(of:slot) ?? (slot-11+7)
            let stops = match.defenderStats(n,team:0)
            bonus = Double(stops.tackles+stops.sacks)*5
        case 22: bonus = Double((line.fieldGoals ?? 0)*4+(line.extraPoints ?? 0)*2)
        case 23: bonus = Double(line.punts ?? 0)*2
        default: return 0
        }
        let factor = [0.6,1.0,1.5][bound(intensity,0,2)]*0.8
        return bound(Int(((base+max(0,bonus))*factor).rounded()),0,200)
    }
    private mutating func receivingTotals(_ chart: DepthChart,_ line: LineStats) {
        for (n,slot) in DepthChart.receiverSlots.enumerated() {
            guard let i = chart.starterIndices[slot] else { continue }
            var record = roster[i].seasonReceiving ?? ReceivingLine()
            record.add(line,n)
            roster[i].seasonReceiving = record
        }
    }
    mutating func finish(_ match: Match?) {
        guard phase == 0 else { return }
        let current = next
        let chart = DepthChart(roster)
        if let m = match {
            last = m.stats[0]; totals.add(last)
            if current != nil { receivingTotals(chart,last) }
        }
        for i in games.indices where games[i].week == week && !games[i].played {
            if let m = match, games[i].involves(school) {
                games[i].a = m.score[games[i].away == school ? 0:1]
                games[i].h = m.score[games[i].home == school ? 0:1]
            } else { games[i].sim() }
            addResult(i)
        }
        let won = current != nil && (match?.score[0] ?? 0) > (match?.score[1] ?? 0)
        if let f = current {
            let opponent = Campus.team(f.other(school))
            news.insert("W\(week)  " + opponent.name + "  " + (games.first { $0.id==f.id }?.score(school) ?? ""),at:0)
            if career { seniorGame(won) }
            else {
                fans = bound(fans+(won ? 6:-5)); security = bound(security+(won ? 4:-6))
                credits += (won ? 3:1) + fans/40 + stadium/4
            }
        }
        if !career {
            recruit()
            for i in roster.indices {
                var p = roster[i]
                let slot = chart.starterIndices.firstIndex(of:i)
                let active = current != nil && slot != nil
                p.energy = bound(p.energy+rehab*2+9-(active ? 10+intensity*5:0))
                p.morale = bound(p.morale+(active ? (won ? 4:-3):-1))
                p.injury = max(0,p.injury-1)
                if active, let slot = slot, let match = match {
                    p.xp += earnedXP(slot,match)
                    p.gpa = bound(p.gpa+Int.random(in:-2...1),10,40)
                    if p.energy < 45 && Int.random(in:0..<8)==0 { p.injury = 2 }
                }
                roster[i] = p
            }
        }
        if career && week == 10 {
            phase = 5
            if offers.isEmpty { offers = Array(interest.keys.sorted{interest[$0]! > interest[$1]!}.prefix(3)) }
        } else if !career && week >= seasonEnd { postseason() }
        week += 1
    }
    mutating func postseason() {
        if week == seasonEnd {
            let ranked = rankings
            let count = team.level == "FBS" ? 12 : (team.level == "FCS" ? 24:32)
            seeds = Array(ranked.prefix(count))
            bracket = seeds
            if !seeds.contains(school), team.level == "FBS", wins[school,default:0] >= 6,
               let other = ranked.dropFirst(count).first(where:{$0 != school}) {
                games.append(Fixture(week:week+1,away:school,home:other,title:"BOWL GAME"))
            }
        } else {
            let results = games.filter { $0.week == week && $0.title != "BOWL GAME" }
            bracket = bracket.filter { uid in results.first(where:{$0.involves(uid)})?.winner == uid || !results.contains(where:{$0.involves(uid)}) }
        }
        if bracket.count < 2 {
            let title = bracket.first == school
            history.insert("Y\(year)  \(team.abbr)  \(record)  " + (title ? "NATIONAL CHAMPIONS" : (seeds.contains(school) ? "PLAYOFF":"SEASON")),at:0)
            if title { credits += 30; security = 100 }
            phase = 1; addProspects(transfers:true); return
        }
        let skip = bracket.count == 12 ? 4 : (bracket.count == 24 ? 8:0)
        for i in 0..<((bracket.count-skip)/2) {
            let title = bracket.count == 2 ? "NATIONAL TITLE" : (bracket.count == 4 ? "SEMIFINAL":"PLAYOFF")
            games.append(Fixture(week:week+1,away:bracket[bracket.count-1-i],home:bracket[skip+i],title:title))
        }
    }
    mutating func offseason(job: Int? = nil) {
        guard !career && phase > 0 else { return }
        if phase < 5 { recruit(); phase += 1; return }
        if let job = job, job != school {
            school = job; roster = Campus.roster(job); security = 65; fans = 50
            training = 2; stadium = 2; rehab = 2; staff = [2,2]
        } else {
            roster.removeAll { $0.year >= 5 || ($0.year >= 3 && $0.rating >= 9 && Double.random(in:0..<1)<0.35) }
            for i in roster.indices {
                roster[i].year += 1; roster[i].benched = nil; roster[i].energy = 100; roster[i].injury = 0
            }
            roster += prospects.filter(\.signed).map(\.player)
            var start = [Athlete]()
            let depth = Campus.roster(school)
            for (i,pos) in Campus.positions.enumerated() {
                let best = roster.indices.filter { roster[$0].position == pos }.max { roster[$0].rating < roster[$1].rating }
                if let index = best { start.append(roster.remove(at:index)) }
                else { var p = depth[i]; p.year = 1; p.xp = 0; p.name = "Walk-on \(i+1)"; start.append(p) }
            }
            roster = start + Array(roster.prefix(6))
        }
        year += 1; startYear()
    }
    mutating func seniorGame(_ won: Bool) {
        let g = last.qbGrade
        grades.append(g + (won ? 2:0))
        let before = ability
        if g >= 11 && ability < 5 { ability += 1 }
        if g < 4 && ability > 1 { ability -= 1 }
        let push = (g+(won ? 2:0)-9)*2.5
        let scout = interest.keys.randomElement()
        for uid in Array(interest.keys) {
            let d = push*(uid == scout ? 2:1) + Double((ability-before)*8) + Double.random(in:-3...3)
            interest[uid] = bound((interest[uid] ?? 0)+Int(d.rounded()))
        }
        let choices = Campus.colleges.filter { interest[$0.id] == nil && $0.stars <= ability+2 }.shuffled()
        for school in choices.prefix(3) { interest[school.id] = bound(41 + (ability-school.stars)*9 + Int(push)) }
        if week == 1 { interest[favorite] = 38 }
        checkOffers()
    }
    mutating func checkOffers() {
        for (uid,n) in interest where !offers.contains(uid) {
            if n >= (Campus.team(uid).stars - ability > 1 ? 92:60) { offers.append(uid) }
        }
    }
    mutating func visit(_ uid: Int) {
        if !career || visits.count >= 3 || lastVisit == week || visits.contains(uid) || phase > 0 { return }
        visits.append(uid); lastVisit = week
        interest[uid] = bound((interest[uid] ?? 0)+10+(uid == favorite ? 12:6))
        checkOffers()
    }
}
