import UIKit
import SpriteKit

// The target copies only the resource folders and roster JSON it uses.
// Paths below are relative to the app bundle, preserving the supplied PNGs.
enum NFLArt {
    private static let images = ArtworkCache(megabytes:8)
    static func image(_ path: String) -> UIImage {
        images.image(path) {
            let url = Bundle.main.resourceURL!.appendingPathComponent(path)
            guard let result = UIImage(contentsOfFile:url.path) else {
                preconditionFailure("Missing bundled NFL artwork \(path)")
            }
            return result
        }
    }
    static func logo(_ id: Int) -> UIImage { image(NFL.clubs[id]!.team.logo) }
    // FOX fits the painted part of each logo into 120 × 84. A square
    // frame clips circular marks and leaves wide marks too small.
    private static let foxMarks = NSCache<NSNumber,UIImage>()
    static func foxLogo(_ id: Int) -> UIImage {
        let key = NSNumber(value:id)
        if let mark = foxMarks.object(forKey:key) { return mark }
        let source = logo(id)
        guard let cg = source.cgImage else { return source }
        let w = cg.width, h = cg.height
        let flags = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        guard let pixels = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:w*4,
                                     space:CGColorSpaceCreateDeviceRGB(),bitmapInfo:flags),
              let bytes = pixels.data?.assumingMemoryBound(to:UInt8.self) else { return source }
        pixels.draw(cg,in:CGRect(origin:.zero,size:source.size))
        var left = w, top = h, right = -1, bottom = -1
        withExtendedLifetime(pixels) {
            for y in 0..<h {
                for x in 0..<w where bytes[(y*w+x)*4+3] != 0 {
                    left = min(left,x); right = max(right,x)
                    top = min(top,y); bottom = max(bottom,y)
                }
            }
        }
        guard right >= left, bottom >= top,
              let mark = cg.cropping(to:CGRect(x:left,y:top,width:right-left+1,height:bottom-top+1))
        else { return source }
        let result = UIImage(cgImage:mark)
        foxMarks.setObject(result,forKey:key)
        return result
    }

    static func preview(_ id: Int,_ variant: Int) -> UIImage {
        let strip = image(NFL.clubs[id]!.team.uniformSheet)
        return UIImage(cgImage:strip.cgImage!.cropping(to:box(CGFloat(16*variant),0,16,16))!)
    }

    static func field(_ id: Int, home: Int, away: Int, championship: Bool, weather: Int) -> UIImage {
        // Home fields already include every painted marking. Only weather
        // and the neutral field need a drawing pass, always at native size.
        let path = championship ? "Fields/Shared/NFL.png":NFL.clubs[id]!.team.field
        let turf = image(path)
        if !championship && weather != 1 && weather != 2 { return turf }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size:turf.size,format:format).image { output in
            let c = output.cgContext
            c.interpolationQuality = .none; c.setShouldAntialias(false)
            turf.draw(at:.zero)
            if championship {
                let left = image(NFL.clubs[home]!.team.endZone)
                c.saveGState()
                c.translateBy(x:50+left.size.width,y:33+left.size.height)
                c.scaleBy(x:-1,y:-1)
                left.draw(at:.zero)
                c.restoreGState()
                image(NFL.clubs[away]!.team.endZone).draw(at:CGPoint(x:1151,y:33))
                image("Logos/Midfield/NFL.png").draw(at:CGPoint(x:602,y:69))
            }
            if weather == 1 || weather == 2 {
                image(weather == 1 ? "Fields/rain_overlay.png":"Fields/snow_overlay.png").draw(at:.zero)
            }
        }
    }

    static func plate(_ network: Broadcast, colors: [Int], side: Int, showDown: Bool) -> UIImage {
        let key = "nfl:\(network.rawValue):\(side):\(showDown):\(colors[0]):\(colors[1])"
        return ArtworkCache.plates.image(key) {
            let espn = network == .espn
            let directory = espn ? "ESPN/":"CBS/"
            func layer(_ name: String) -> UIImage { image(directory+name+".png") }
            let keys = espn ? [0xff00ee,0x32ff00,0x0004ff]:[0xea51d6,0x32c94e,0xff0800]
            let tint = [keys[0]:colors[0],keys[1]:colors[1],keys[2]:colors[side]]
            let backing = layer("backing")
            let format = UIGraphicsImageRendererFormat(); format.scale = 1
            return UIGraphicsImageRenderer(size:backing.size,format:format).image { output in
                output.cgContext.interpolationQuality = .none
                backing.draw(at:.zero)
                VenueArt.replace(layer("colors"),colors:tint).draw(at:.zero)
                let rect = CGRect(origin:.zero,size:backing.size)
                layer(espn ? "Overlay":"overlay").draw(in:rect,blendMode:.multiply,alpha:1)
                if espn { layer(side == 0 ? "awayarrow":"homearrow").draw(at:.zero) }
                else if !showDown { layer("cbs").draw(at:.zero) }
            }
        }
    }
}

extension Desk {
    func nflPicker(_ side: Int,_ choose: @escaping (Int)->Void) {
        let title = side == 0 ? "EXHIBITION - AWAY":"EXHIBITION - HOME"
        let c = menuPage(base:TeamCardArt.background,layout:.teamPicker)
        c.art { _ in TeamCardArt.heading(title) }
        c.label("SELECT CONFERENCE",240,59,9,0xafc5dd)
        for (i,conference) in ["AFC","NFC"].enumerated() {
            let button = c.key(conference,box(138,CGFloat(86+60*i),204,47),nil,14) {
                let ids = NFL.ids.filter { NFL.clubs[$0]?.team.conference == conference }
                self.teamGrid(ids.compactMap { NFL.teams[$0] },title:title,conference:nil,
                              current:self.teams[side],back:{ self.nflPicker(side,choose) },done:choose)
                self.key("RANDOM",box(367,232,98,28),sand) { choose(Int.random(in:NFL.ids)) }
            }
            button.accessibilityHint = side == 0 ? "Choose the away team":"Choose the home team"
        }
        c.tile("arrow.left",box(10,232,31,32),art:{ $0.back() }) { self.exhibition() }
    }

    // Live labels keep the ordinary scoring animation, running clock and
    // timeout callbacks. Never display the example scores from the gallery.
    func nflScore(commentary: Bool) {
        let network = match.broadcast ?? .cbs
        let fox = network == .fox, espn = network == .espn
        let w: CGFloat = fox ? 576:(espn ? 787:664)
        let h: CGFloat = fox ? 126:84
        let fit = min(1,view.bounds.width*0.38/w,view.bounds.height*0.13/h)
        let frame = box(((view.bounds.width-w*fit)/2).rounded(),(view.bounds.height-h*fit).rounded(),w*fit,h*fit)
        let r = board.convert(frame,from:view)
        let strip = panel(r,0,0)
        strip.tag = 820; strip.isUserInteractionEnabled = false
        let base = panel(box(0,0,w,h),0,0,strip)
        base.transform = CGAffineTransform(scaleX:r.width/w,y:r.height/h)
        base.center = CGPoint(x:r.width/2,y:r.height/2)
        let clubs = teams.map(Campus.team)
        let side = match.stage == .receive && !commentary ? 1-match.side:match.side
        let liveDown = !commentary && !scene.replaying && (match.stage == .scrimmage || match.tryPlay)
        if !fox {
            let plate = NFLArt.plate(network,colors:clubs.map { $0.color },side:side,showDown:liveDown)
            photo(plate,base.bounds,base)
        }
        @discardableResult func label(_ title: String,_ rect: CGRect,_ size: CGFloat,
                                      _ color: Int = white,_ align: NSTextAlignment = .center) -> UILabel {
            let label = text(title,rect,size,color,base,align)
            label.font = UIFont(name:size > 30 ? "ByteBounce":"PixelPurl",size:size) ?? pixel(size)
            if fox {
                label.shadowColor = UIColor.black.withAlphaComponent(0.75)
                label.shadowOffset = CGSize(width:2,height:2)
            }
            return label
        }
        for i in 0...1 {
            let away = i == 0
            let center: CGFloat, scoreY: CGFloat, scoreSize: CGFloat, ticks: CGRect
            if fox {
                photo(NFLArt.foxLogo(teams[i]),box(away ? 20:436,35,120,84),base)
                center = away ? 190:386; scoreY = 67; scoreSize = 91
                ticks = box(away ? 157:353,107,20,9)
            } else if espn {
                logo(teams[i],box(away ? 49:661,3,78,78),base)
                center = away ? 230:554; scoreY = 34; scoreSize = 63
                ticks = box(away ? 207:532,69,12,4)
            } else {
                label(clubs[i].name,box(away ? 10:452,0,202,26),22,white,away ? .left:.right)
                logo(teams[i],box(away ? 20:601,35,44,44),base)
                center = away ? 158:487; scoreY = 40; scoreSize = 50
                ticks = box(away ? 121:460,71,22,5)
            }
            let width: CGFloat = fox ? 106:96
            let rect = box(center-width/2,scoreY-scoreSize/2,width,scoreSize)
            label(String(match.score[i]),rect,scoreSize).tag = 830+i
            for j in 0..<3 {
                let gap: CGFloat = fox ? 3:(espn ? 7:6.5)
                let tick = ticks.offsetBy(dx:CGFloat(j)*(ticks.width+gap),dy:0)
                panel(tick,white,j < match.timeouts[i] ? 1:0.22,base).tag = 840+10*i+j
            }
        }
        if liveDown {
            let rect: CGRect
            if fox {
                rect = box(side == 0 ? 54:342,3,180,28)
                panel(rect,clubs[side].color,1,base)
            } else { rect = espn ? box(305,2,177,28):box(233,3,197,31) }
            label(match.down,rect,fox ? 25:(espn ? 20:22))
        }
        if fox {
            scoreLabel = label(match.time,box(233,40,108,34),29)
            label(match.period,box(238,72,98,28),22)
        } else if espn {
            scoreLabel = label(match.time,box(374,43,94,29),24,0x161616)
            label(match.period,box(312,47,56,22),16,0x161616)
        } else {
            panel(box(331,45,5,29),white,1,base)
            scoreLabel = label(match.time,box(340,44,88,29),21)
            label(match.period,box(235,44,88,29),21)
        }
    }
}

#if DEBUG && targetEnvironment(simulator)
import CryptoKit

extension Desk {
    func checkNFL(_ tap: @escaping (String)->Void, _ grab: @escaping (String)->Void,
                  then next: @escaping ()->Void) {
        // The concatenation is in UID order. Hash the copied app resources
        // before checking the decoder and the composed SpriteKit textures.
        var digest = SHA256()
        for id in NFL.ids {
            autoreleasepool {
                let t = NFL.clubs[id]!.team
                digest.update(data:try! Data(contentsOf:Bundle.main.resourceURL!.appendingPathComponent(t.field)))
                let field = NFLArt.field(id,home:id,away:900000,championship:false,weather:0)
                precondition(field.size == CGSize(width:1300,height:237) && field.scale == 1)
                precondition(NFLArt.logo(id).size == CGSize(width:96,height:96))
                precondition(NFLArt.image(t.endZone).size == CGSize(width:100,height:169))
                for kit in Campus.team(id).kits.indices {
                    precondition(NFLArt.preview(id,kit).size == CGSize(width:16,height:16))
                }
            }
        }
        let hash = digest.finalize().map { String(format:"%02x",$0) }.joined()
        precondition(NFLArt.foxLogo(900004).size == CGSize(width:96,height:57))
        precondition(NFLArt.foxLogo(900011).size == CGSize(width:96,height:96))
        precondition(hash == "df3e2a016e9659828051637985db4b957510ff51baa8bc315b9cdb1651451302","Changed NFL turf")
        let previousWeather = prefs.weather
        prefs.weather = 0
        exhibition(true)
        precondition(exhibitionLeague == .college)
        func changeTeam(_ side: Int) {
            let changes = board.subviews.compactMap { $0 as? UIButton }.filter { $0.accessibilityLabel == "CHANGE TEAM" }
            precondition(changes.count == 2)
            changes[side].sendActions(for:.touchUpInside)
        }
        func openSEC(_ side: Int) {
            changeTeam(side)
            let scroll = board.subviews.compactMap { $0 as? UIScrollView }.first!
            let group = scroll.subviews.compactMap { $0 as? UIButton }.first { $0.accessibilityLabel == "SEC" }
            group!.sendActions(for:.touchUpInside)
            let cards = board.subviews.compactMap { $0 as? UIButton }.filter { $0.tag > 0 }
            precondition(cards.map { $0.tag } == [61,64]+Array(138...151))
            precondition(cards.allSatisfy { $0.bounds.width > 100 && $0.bounds.height > 32 })
            precondition(!board.subviews.contains { $0.accessibilityLabel == "NEXT" })
        }
        openSEC(0)
        grab("100-sec-away")
        tap("Vanderbilt")
        precondition(teams == [151,35])
        openSEC(1)
        grab("101-sec-home")
        tap("Texas")
        precondition(teams == [151,64])
        exhibition(true)
        tap("SWITCH TO NFL")
        precondition(teams == [900004,900011] && kits == [1,0])
        grab("90-nfl-exhibition")
        func checkConferences() {
            let buttons = board.subviews.compactMap { $0 as? UIButton }
            precondition(buttons.compactMap { $0.accessibilityLabel } == ["AFC","NFC","arrow.left"])
            precondition(buttons[0].frame == box(138,86,204,47) && buttons[1].frame == box(138,146,204,47))
            precondition(buttons.allSatisfy { board.hitTest($0.center,with:nil) === $0 })
        }
        func checkGrid(_ ids: ClosedRange<Int>) {
            let buttons = board.subviews.compactMap { $0 as? UIButton }
            let cards = buttons.filter { NFL.ids.contains($0.tag) }
            precondition(cards.map { $0.tag } == Array(ids))
            precondition(buttons.filter { !NFL.ids.contains($0.tag) }.compactMap { $0.accessibilityLabel }
                         == ["arrow.left","RANDOM"])
            precondition(abs(cards[0].frame.minY-55.61) < 0.1)
            precondition(cards.allSatisfy { board.hitTest($0.center,with:nil) === $0 })
        }
        changeTeam(0)
        checkConferences()
        grab("144-nfl-away")
        tap("AFC")
        checkGrid(900000...900015)
        grab("91-nfl-picker")
        tap("arrow.left")
        checkConferences()
        tap("NFC")
        checkGrid(900016...900031)
        grab("102-nfc-picker")
        tap("Tampa Bay Buccaneers")
        precondition(teams == [900031,900011])
        changeTeam(1)
        checkConferences()
        grab("145-nfl-home")
        tap("NFC"); checkGrid(900016...900031)
        tap("arrow.left"); tap("arrow.left")
        precondition(teams == [900031,900011])
        changeTeam(1); tap("NFC"); tap("Dallas Cowboys")
        precondition(teams == [900031,900016])
        changeTeam(1); tap("AFC"); tap("Pittsburgh Steelers")
        precondition(teams == [900031,900011])
        changeTeam(0); tap("AFC"); tap("Buffalo Bills")
        precondition(teams == [900000,900011] && rosters[0][0].name == "Josh Allen")
        tap("AWAY"); precondition(kits == [0,0])
        tap("HOME"); precondition(kits == [2,0])
        tap("ROSTER"); grab("92-nfl-roster")
        tap("QB Josh Allen"); grab("93-nfl-player")
        tap("arrow.left"); tap("arrow.left")
        stadiumPicker(false)
        grab("94-nfl-stadiums")
        let list = board.subviews.compactMap { $0 as? UIScrollView }.first!
        let buttons = list.subviews.compactMap { $0 as? Tile }
        precondition(buttons.count == 32)
        buttons.first { $0.tag == 900004 }!.sendActions(for:.touchUpInside)
        tap("Done")
        precondition(venue == 900004)
        tap("SWITCH TO HIGH SCHOOL")
        precondition(teams == [10001,10002] && venue == nil && Campus.team(teams[0]).high)
        grab("95-high-school")
        tap("SWITCH TO COLLEGE")
        precondition(teams == [141,35] && venue != 900004)
        tap("SWITCH TO NFL")
        precondition(venue == 900004)
        stadiumPicker(false); tap("Home team")
        precondition(venue == nil)
        var game = Match(minutes:1,receive:0)
        game.broadcast = .cbs
        newGame(game)
        DispatchQueue.main.asyncAfter(deadline:.now()+1.2) {
            self.scene.checkKickoffField()
            grab("96-nfl-kickoff")
            self.match.series(50)
            self.match.side = 0; self.match.score = [17,14]
            self.match.broadcast = .espn
            self.stagePage(1300)
            precondition(self.board.viewWithTag(830) != nil && self.scoreLabel?.text == self.match.time)
            grab("97-nfl-espn")
            self.match.broadcast = .fox; self.match.side = 1
            self.scoreBug(); grab("98-nfl-fox")
            self.stadiumPicker(true)
            let neutral = self.board.subviews.compactMap { $0 as? UIScrollView }.first!
            neutral.subviews.compactMap { $0 as? Tile }.first!.sendActions(for:.touchUpInside)
            tap("Done")
            precondition(self.neutralName == "Super Bowl")
            self.newGame(game)
            precondition(self.match.pulse == nil)
            DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
                self.scene.checkKickoffField()
                grab("99-nfl-neutral")
                self.stadiumPicker(true); tap("Home team")
                self.prefs.weather = previousWeather
                self.exhibition(true)
                next()
            }
        }
    }
}
#endif
