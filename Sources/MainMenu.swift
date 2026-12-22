import UIKit

extension Desk {
    // Menu artwork and buttons share a transform. Other screens keep their
    // original viewport and Tile renderer, including all three exhibitions.
    func menuPage(_ title: String = "", base: Int = MenuCanvas.navy, topBack: Bool = false,
                  layout: MenuCanvas.Layout = .menu,
                  caller: String = #function, back: (() -> Void)? = nil) -> MenuCanvas {
        screen(base,caller:caller)
        let canvas = MenuCanvas(board,bounds:view.bounds,base:base,layout:layout)
        menuCanvas = canvas
        view.insertSubview(canvas,belowSubview:board)
        board.backgroundColor = .clear
        fitBoard()
        if !title.isEmpty { canvas.label(title,240,9,15,white,limit:390) }
        if let back {
            canvas.tile("arrow.left",box(8,topBack ? 3:232,32,31),art:{ $0.back() },action:back)
        }
        return canvas
    }

    func home(_ tab: Int = 0) {
        guard [0,1,3].contains(tab) else { return }
        linked = false
        drill = false
        Audio.shared.college.enter(.menu)
        activeTab = tab
        let save = slots[current]?.program
        let base = save?.team.color ?? MenuCanvas.navy
        let sub = save == nil ? MenuCanvas.secondary:0xc0cddd
        let canvas = menuPage(base:base)
        func darker(_ channel: Int) -> Int { Int((Double(channel & 255)*0.72).rounded()) }
        let band = save == nil ? 0x082450 : (darker(base >> 16) << 16) | (darker(base >> 8) << 8) | darker(base)
        canvas.art { p in
            p.rect(box(0,0,480,40),band)
            p.label("HEISMAN ",12,13,16,white,.left)
            p.label("27",12+p.width("HEISMAN ",16),13,16,MenuCanvas.yellow,.left)
        }
        let tabs: [(String,CGFloat,CGFloat)] = [("HOME",196,62),("PLAY",264,58),("ONLINE",328,70),("EXTRAS",404,70)]
        for (i,item) in tabs.enumerated() {
            let action: (() -> Void)? = i == 2 ? nil : { self.home(i) }
            let b = canvas.key(item.0,box(item.1,9,item.2,22),i == tab ? sub:base,action:action)
            if i == tab { b.accessibilityTraits.insert(.selected) }
        }
        switch tab {
        case 0: homeTiles(canvas,save,sub)
        case 1: playTiles(canvas,save,sub)
        default: extrasTiles(canvas,sub)
        }
        canvas.tile("Options",box(5,230,32,31),art:{ $0.wrench() }) {
            self.options { self.home(tab) }
        }
        if tab != 3 { canvas.key("CREDITS",box(200,232,80,30)) { self.credits() } }
        let on = Audio.shared.enabled
        canvas.tile(on ? "Mute sound":"Enable sound",box(443,230,32,31),art:{ $0.speaker(on) }) {
            self.toggleMenuSound()
            self.home(tab)
            self.menuCanvas?.toast = on ? "SOUND OFF":"SOUND ON"
            DispatchQueue.main.asyncAfter(deadline:.now()+1.4) { [weak page = self.menuCanvas] in page?.toast = nil }
        }
    }

    private func careerTile(_ c: MenuCanvas, _ r: CGRect) {
        let x = r.width/2
        c.tile("Quarterback Career demo",r,art:{ pen in
            pen.qb(x-17)
            pen.label("CAREER",x,47,16)
            pen.label("DEMO",x,69,8,0xffda55)
        }) { self.slotPage(true) }
    }

    private func homeTiles(_ c: MenuCanvas, _ save: Program?, _ sub: Int) {
        let senior = current >= 5
        let heading = (save == nil ? "NEW ":"CONTINUE ") + (senior ? "CAREER":"DYNASTY")
        let opponent = save.flatMap { p in p.next.map { Campus.team($0.other(p.school)) } }
        let schoolLogo = save.flatMap { mark($0.school) }
        let opponentLogo = opponent.flatMap { mark($0.id) }
        let hero = c.tile(heading,box(14,48,226,176),art:{ p in
            p.label(heading,113,6,8,sub)
            if let s = save {
                p.mark(s.team,schoolLogo,box(12,18,44,42))
                let name = s.team.name.uppercased()
                p.label(name,64,20,name.count > 15 ? 11:16,white,.left,limit:156)
                p.label(s.record,64,40,8,white,.left)
                p.label("YEAR \(s.year) · \(s.stageTitle)",64,54,8,sub,.left,limit:156)
            } else {
                p.label("WELCOME",64,20,16,white,.left)
                p.label(senior ? "YOUR SENIOR YEAR":"PICK A SCHOOL",64,40,8,white,.left)
                p.label(senior ? "OFFERS AWAIT":"BUILD A PROGRAM",64,54,8,sub,.left)
            }
            p.field()
            if let s = save, let rival = opponent {
                p.mark(s.team,schoolLogo,box(32,76,40,38))
                p.mark(rival,opponentLogo,box(154,76,40,38))
                p.label("NEXT · VS "+rival.name.uppercased(),113,128,8,white,limit:214)
            }
            let prompt = save == nil ? "TAP TO START":(opponent == nil ? "OPEN HUB":"VS")
            p.label(prompt,114,89,16,0)
            p.label(prompt,113,88,16)
        }) { self.openSlot(self.current) }
        if let s = save { hero.accessibilityValue = "\(s.team.name), \(s.record), year \(s.year), \(s.stageTitle)" }
        c.key("SLOT \(current%5+1) ▸ SWITCH",box(44,190,166,26)) { self.slotPage(senior) }
        careerTile(c,box(250,48,104,84))
        c.tile("Play Exhibition",box(362,48,104,84),art:{ pen in
            if let pair = MenuInk.pair {
                // SVG images center their intrinsic aspect ratio inside the frame.
                let frame = box(24.65,11.8,54.8,26)
                let scale = min(frame.width/pair.size.width,frame.height/pair.size.height)
                let w = pair.size.width*scale, h = pair.size.height*scale
                pair.draw(in:box(frame.midX-w/2,frame.midY-h/2,w,h))
            }
            pen.label("PLAY",52,43,16)
            pen.label("EXHIBITION",52,65,8,sub)
        }) { self.exhibition(true) }
        let gray = 0x979797
        c.tile("Online head to head unavailable",box(250,140,104,84),art:{ p in
            p.label("1v1",52,12,24,gray,limit:100,tracking:0.5)
            p.label("ONLINE",52,42,16,gray)
            p.label("HEAD 2 HEAD",52,64,8,gray)
        },action:nil)
        c.tile("Mascot Mashup unavailable",box(362,140,104,84),art:{ p in
            for x in [CGFloat(24),54] {
                p.rect(box(x,8.6,26,26),0x2c2c2c)
                p.label("?",x+13,13.6,16,0x777777)
            }
            p.label("MASCOT",52,41.6,8,gray)
            p.label("MASHUP",52,52,8,gray)
            p.label("COMING SOON",52,67.4,8,gray)
            p.badge(62)
        },action:nil)
    }

    private func playTiles(_ c: MenuCanvas, _ save: Program?, _ sub: Int) {
        c.label("FRANCHISE",14,48,8,sub,.left)
        c.label("QUICK PLAY",14,152,8,sub,.left)
        let school = current < 5 ? save?.team:nil
        let logo = school.flatMap { mark($0.id) }
        c.tile("Dynasty",box(14,58,222,84),art:{ p in
            if let school { p.mark(school,logo,box(94,7,34,34)) }
            p.label("DYNASTY",111,school == nil ? 27:47,16)
            p.label("BUILD A PROGRAM",111,school == nil ? 49:69,8,sub)
        }) { self.slotPage(false) }
        careerTile(c,box(244,58,222,84))
        c.tile("Exhibition",box(14,162,222,62),art:{ p in
            p.label("EXHIBITION",111,16,16)
            p.label("ANY TWO SCHOOLS, ONE GAME",111,38,8,sub)
        }) { self.exhibition(true) }
        c.tile("Mascot Mashup unavailable",box(244,162,222,62),art:{ p in
            p.label("MASCOT MASHUP",111,16,16,0x979797,limit:212,tracking:0)
            p.label("COMING SOON",111,38,8,0x979797)
            p.badge(180)
        },action:nil)
        c.key("PRACTICE",box(58,232,100,30)) { self.practice() }
    }

    private func extrasTiles(_ c: MenuCanvas, _ sub: Int) {
        let groups = [("HOW TO","PLAY","CONTROLS · TIPS"),("TROPHY","ROOM","RECORDS"),("SAVES &","BACKUPS","IMPORT · EXPORT")]
        for (i,item) in groups.enumerated() {
            c.tile(item.0+" "+item.1,box(14+CGFloat(i)*154,48,144,84),art:{ p in
                switch i {
                case 0: p.label("?",72,9.6,24)
                case 1: p.trophy()
                default: for j in 0..<3 { p.rect(box(62,15.6+CGFloat(j)*5,20,2),white) }
                }
                p.label(item.0,72,41)
                p.label(item.1,72,51.4)
                p.label(item.2,72,66.4,8,sub)
            }) {
                switch i {
                case 0: self.guide(0)
                case 1: self.trophies()
                default: self.slotPage(false,true)
                }
            }
        }
        let debug = c.tile("Export Debug Log",box(14,140,222,84),art:{ p in
            p.logIcon()
            p.label("EXPORT DEBUG LOG",111,42,12)
            p.label("HOLD FOR PRACTICE FIELD",111,65,8,sub)
        }) { self.debugLogPage() }
        debug.accessibilityHint = "Tap to export. Hold to open Practice Field."
        debug.enableMeter()
        let hold = UILongPressGestureRecognizer(target:self,action:#selector(holdForPractice(_:)))
        hold.minimumPressDuration = MenuCanvas.holdDuration
        hold.cancelsTouchesInView = true
        debug.addGestureRecognizer(hold)
        c.outline("COMMUNITY",box(244,144,222,80))
        for (i,name) in ["KO-FI","DISCORD"].enumerated() {
            c.key(name,box(256,160+CGFloat(i)*32,198,26)) { self.communityPage(name,i) }
        }
        c.label("HEISMAN 27 · \(GameDiagnostics.version)",429,248,8,sub,.right)
    }

    private func communityPage(_ name: String, _ index: Int) {
        let c = menuPage(name) { self.home(3) }
        c.outline("COMMUNITY",box(36,64,408,88))
        c.label("OPEN \(name) IN A NEW TAB?",240,90,10)
        c.label(Self.communityLinks[index].replacingOccurrences(of:"https://",with:"").uppercased(),240,119,8,MenuCanvas.secondary)
        c.key("CANCEL",box(70,177,150,35)) { self.home(3) }
        c.key("OPEN",box(260,177,150,35),sand,10) { self.community(index) }
    }
}
