import UIKit
import SpriteKit

// Native strip masks in 638 x 72 design coordinates. Marks are tightly cropped.
private enum ESPNArt {
    private static let layers = try! JSONDecoder().decode([String:Data].self,from:Pack.unpack(10747, """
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
L//X8=
"""))
    private static let images = layers.mapValues { UIImage(data:$0)! }
    static func layer(_ key: String) -> UIImage { images[key]! }
    static func frame(_ size: CGSize) -> CGRect {
        let fit = min(1,size.width*0.38/744,size.height*0.13/84)
        let w = 744*fit, h = 84*fit
        return box(((size.width-w)/2).rounded(),(size.height-h).rounded(),w,h)
    }
    static func plate(_ side: Int,_ colors: [Int]) -> UIImage {
        ArtworkCache.plates.image("espn:\(side):\(colors[0]):\(colors[1])") {
            let format = UIGraphicsImageRendererFormat(); format.scale = 1
            let rect = box(0,0,638,72)
            return UIGraphicsImageRenderer(size:rect.size,format:format).image { ctx in
                ctx.cgContext.interpolationQuality = .none
                let active = side == 0 ? "away":"home"
                layer("backing").draw(in:rect)
                layer(active+"color").withTintColor(rgba(colors[side]),renderingMode:.alwaysOriginal).draw(in:rect)
                layer(active+"overlay").draw(in:rect,blendMode:.multiply,alpha:1)
                for i in 0...1 {
                    layer(i == 0 ? "away":"home").withTintColor(rgba(colors[i]),renderingMode:.alwaysOriginal).draw(in:rect)
                }
                layer("overlay").draw(in:rect,blendMode:.multiply,alpha:1)
                layer(active+"arrow").draw(at:CGPoint(x:side == 0 ? 175:441,y:8))
            }
        }
    }
}

// UIControl normally extends its release slop. The field checks the actual
// floored GUI cell at release and includes the bottom row.
private final class KickPrompt: UIButton {
    func accepts(_ point: CGPoint) -> Bool {
        guard let board = superview, let screen = board.superview else { return false }
        let p = convert(point,to:screen)
        let w = ((540*screen.bounds.width/screen.bounds.height).rounded()/2).rounded()
        let x = floor(p.x*w/screen.bounds.width), y = floor(p.y*270/screen.bounds.height)
        return abs(x-w/2) <= 48 && y >= 180 && y <= 212
    }
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { accepts(point) }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = touches.first, accepts(t.location(in:self)) else {
            super.touchesCancelled(touches,with:event)
            return
        }
        super.touchesEnded(touches,with:event)
    }
}

// Supplied spr_clock2 and spr_clock frames, in remaining-timeout order.
private enum ClockArt {
    static let two = [
        "iVBORw0KGgoAAAANSUhEUgAAAGAAAAAgCAYAAADtwH1UAAABWUlEQVR4nO2a0Q3DIAxEz1GXyQbs/8UGHYd+tG4sQhPSJBwSfj9tMYrQHSbYqmAhwWmJAMD0+eHitycBbxes+E/OWoZj1i+TGXTx2/HVetqa5dyPG0DGDSDjBpBxA8i4AWTcADJuABk3gMyDvQAASCnN+ZiIXFaZhxBWz48xdlH5215Q8wWVhM85Y0RJ+ByiETNANMCKLyKlOEz88Nqs+DHGUhwmzjBhBkjvgD3x8/GaTLHsiZ+P12TKXTQ3YEt8u+tL8Rq2xLe7vhRnQLsF1Yqr845mQa24Oo+VBX4NJdOdASml1VF0JSGE1VHEpIs6QPnnzD9CD2d+TncZMBrNDdA7fe0xo/NqawG909ceMzqPVZBRM2DPhLPvgj0TengXUAywu/mXyGcqYbubf4ncQSUMwHtB4/aCLIN2Q/sxYFBWzThaQ2pAln7Y59P/nMtBNAPuLUGdEgIAL1MpkYHSVU8UAAAAAElFTkSuQmCC",
        "iVBORw0KGgoAAAANSUhEUgAAAGAAAAAgCAYAAADtwH1UAAABM0lEQVR4nO2ZfQ7CIAzFXxcvs/sfxuPUPxyK7MMttDyU/pJljpAG34Nm7QRvFEFLBACm5SHEb48CTxdy8e+ctQzHnH5M2WCI346X1tPRrMCfMIBMGEAmDCATBpAJA8iEAWTCADJhAJkbewEAoKpzOSYiZpW5d/wa8l5Q8wVtCVNSI5R3/EpmgJiCcnFEZHVtzespvhUUA0pxtqgRyTu+Jc0NOBJH9fOzxJ54zPjW0FLQ2T+f5l3dpd7xrYjXUDLdGaCqq1TxS/Gv0kUdkPDOyT3k/JLuTsBoNDcgFT5n00Cad7Zg8o5vDfUEfBOpNld7x7eAYkC+2/ZEyMev7k7v+JYw64APkcpra15P8a2gNuMSg3ZDZ6ATAwZl1Q2ldgUH492vWu7814ExkXQC+isR/x8BgAeMpqovjZrDXQAAAABJRU5ErkJggg=="
    ].map { UIImage(data:Data(base64Encoded:$0)!)! }
    static let three = [
        "iVBORw0KGgoAAAANSUhEUgAAAGAAAAAgCAYAAADtwH1UAAABe0lEQVR4nO2aUY7DIAxETbSXyQ24/xc32OOwH1tvLSDBSWysVef9tAU0qWbABdREbyqBlSQiou31AeavpxL9piDN/475Lh/Hzm820Qjz1/Hn9XY2CviDAIJBAMEggGAQQDAIIBgEEAwCCAYBBPPlJVxr3du2lJLZaTvn3OmXUkz0PbVb5F2QyQNGxncPfRDEyJyWu2Z5ag/YiYwDkOanlEb9JPovP08aVEoZ9ZPov6TvqX3ATmT4GzAzv23XrBTJzKC2XTObV2jPMAngzHw560f9Gs4MkjNz1B+prcF0F6Q1l8ddXQVaA3jclZnqqX0GtqHBLAmg1tqVIktyzl25+A/aRI7nAOZOzb+CR11eoc2gBAVjEgDv6bVlhsdpzwK879aWAh6n2a97amswXwGzEJ7+FsyMelKvPbWPMAtAzuYjk5+chOWMOzLi7mnVU3sG7oIWaQ+wvwuS4DZ0im8AYEp3GWd2wQSmvO/OXq/4c24MiVeA73EVjEhERD+0uM7R1YGyXQAAAABJRU5ErkJggg==",
        "iVBORw0KGgoAAAANSUhEUgAAAGAAAAAgCAYAAADtwH1UAAABcElEQVR4nO2aUXLDIAxEV55exjfg/l/coMehHw2NCsSQWrKS6b6fJMCIZBdk0ERwp4BciQDAdvtA8a+nAN8uaPE/Y77Lv2OvbzbVSPGv40fr7WgU8YcGBEMDgqEBwdCAYGhAMDQgGBoQDA0I5sMrcCllb9tExOy27Rk/pdTFzjm7VAp0LchkgpEw3aQnhPKMPxK+xdCIHTA2QIsjIqN+qP6n5/OMr8XPOY/6ofotTNgBw2fATJy2fWUlXxV/Jn7bvrJTVjEx4EgcvSpH/dHxj8TXq37Ub4HpKWj1x9dxz+4Cz/ir4tZxVruAx9BgLjGglNKlineJn1LqUpElbveAyl9y/qvE98j5LUxBwZgYUM/cq2mgjls9q3vGr2f61TRTx1ldyMx3wEyks7naM/7MBI9ngZkBerU9EuHMTdUzvl7Nj0R2uAkDYC3oF29fC9KwGjrF1wAypSvGmRWYyJR7bev2yj/nxiB1B/heV8kIAYAv63nTezWZQQUAAAAASUVORK5CYII=",
        "iVBORw0KGgoAAAANSUhEUgAAAGAAAAAgCAYAAADtwH1UAAABSUlEQVR4nO2aUY7DIBBDTbSXyf0P0+NMP7Y0hARIlTHT1fpJUVuEHA8OqNAmbBjETBIALK8PGvz5GPCbQjn4jxgv/441v1mKRg3+PN5jvfR6CT4KIBgFEIwCCEYBBKMAglEAwSiAYBRAMD8sYTNb67aUkttum6nP9r7TxXYWRDN/uOmNYpj6bO8VK+C8BJUFpJQO11m/b9Fne2/hFkBdwBl3CmHqs733cAmgV4DZ/qeGVoFR+mzvI1yXoKsGc79PnySmPtt7C30NDWZKAGZ2mM5/RZ/tnbYPyDDWzVn6bO+AlqBwXALIm5OrUzX3u7qpYeqzvY9wnwGjQu6up0x9tvcz3AIon4iW0bL90yeIqc/23sN7H7ArpL7O+n2LPtt7875wPozL6DR0yAoQAxBDDqehrqd8ost2/vR61Z9zY0h5BvC3fKImAcATeIv4KZmDwLkAAAAASUVORK5CYII="
    ].map { UIImage(data:Data(base64Encoded:$0)!)! }
}

// The field messages use fnt_tecmo, different from the menu typeface.
// Atlas entry 35 has a constant 15-unit advance. Preserve the supplied
// glyph offsets and the empty pixels around each 19-unit line.
private enum MessageArt {
    private static let atlas = UIImage(data:Data(base64Encoded:"iVBORw0KGgoAAAANSUhEUgAAA3UAAAATCAYAAAA3SyT6AAAFKklEQVR42u2dx5IjIQxAzdb8/y/3HrZc5eklKBHUfu840yIIiSTA5bqul5VSSvXvtTRb3/ZkRmlYyv5OI6Nsq94j3Up1Jk3HkoalfWfJRtTTYtcRPrDSrp7qR8jG9O0eP1rhg6tlsStk6Z+RxSbR1U5d/XkBAAAAAABAWljUAQAAAAAAJOZnUrq1mGHRyJRSyvV/7LHcvvknePuuJltusdDasZu3TBmcDbrn2/v+oxyllu9nOYv8HOWl1G213iP9SvIvmrOfIG6bYQMo7EraVj3baMm2fLDxbbHK3m2057+Cel+KNun2G72ye/Jt1VeZn7uNTvQJR79lHsMkeonwBYtdOX3/WF+IKHPFRtw+KKnvKN9a3QR2HdJPKvL1lPly9CtT823JOvtJtx+dmK+g3S6vD65q342yQ7uW5iuBSB0AAAAAAEBifr5dAbVdilGU4h6hq0XsRlE8i8ysemvz+4yEKsrc/O4edark99qho5Pt1WJXUt1pImeSiN4of8muV2SZa/bs7TcsaQh3+9R6bvVXnja6+3HPX1v+eyvHFp1r2+ZTLzP8RtNWozbqnVhRnEJR24anzB6ZCDvY5fvesu4qw478P+1A289r5guR/aRG9sR8PX67yyZ3zcM8cw9P/9TK97hFXa0SHPHrTzgAnm7rlg2HE8sHeXWu3VDSLNoBAAC8pI7USXe1pbsU2p3BiGjb6shT1G5KbSe7l15NZ98edYucUErOxWvaSjr5tOwkWXw6Mg+L7iLy0+hKGhX6Ft8x6l1z52nrJoFk19wiq/X96LHEE8GeUeYTxs4n+eFKHXj8UBJph++zbeucv2eTs3U3ejvgpEXdW2nNv0XqSjJYaye/nsEn4ujON03oFg0u7kkhxLSz5Ujh7onGKf7ZmiQziYxdZEQu2k9cPD+xzFH1VTzS9Mrmg/Cc8dQ6LrAgzrMA/1md4czBtrdga+0i1gxa0+H2onbsjrQXwuycPXMBn2mRI6nHbP0rXhkd7hSu0G+m/o3+BWBOX5XRt1hIP3t+5Dnloz2ZZHxdfLiIjri3/bXHL2tKbB3RjHz0RPOQRSffaRHMHU6ouQhvuNdSswmpwsopusq+kLd+p/XB1Xp0Pjqi7sx7x/IEP+PiPirrmdhZZC0PlmjqFPWAgjT/1Y9g7bLnLIv3qLpo77lnv2+50hZqcwWNnnfo1bu5aS2zZ7HRS+8U39e0/4yyRswzpEEna/2+/vVLANg7kURnAGsnJwAAjKXPq9+URd3qJ36txy9bytLKSqJ9PZ2svBju2fm26Kinq8ijqyf746eaNLrV6ENjQ5F61t4l8diQ9FvpT5JknzRHPOKSRRfGn1EJfQzE8hJrpP9qj+rOnvREljmDTZ76gMsqXdbmVat0EBGNzfQqsubnDqxtlHkc9ByDlOhMM8+Z6ROW+RU/Pg4AAAAAAJCYKZG6TBdqLfe1JFGQ0R0+zRP0syJ21h1HY/vWXjf99b9OfsN0WsXItBsV+dhO7TKu5xJu5I+Bv2V3vb7lyfeUMkv7NG2bSP3YOh549LIyUhJR5l2X6SPrLcl31gMAq+9Ozug/VrVNy16j+6vRg02e1z5XRftG0Y8TxyPPya9WG2Ucf3vzWM9JCs+d2B2R4F5eROoAAAAAAAASUzyLy050RPxtT2aUhqXsH68hppNt1VuzQdHLX5qOJQ1L+86Sjainxa4jfGClXT3Vj5CN6ds9frTCB1fLYlfI0j8ji02iq526IlIHAAAAAACQGBZ1AAAAAAAAifkLuc9j3ecNKJAAAAAASUVORK5CYII=")!)!.cgImage!
    static let stop = UIImage(data:Data(base64Encoded:"iVBORw0KGgoAAAANSUhEUgAAAEcAAAAICAYAAACrvuKmAAAArUlEQVR42r1VQQ7AIAgD4/+/3F2mIaaK4Bw3rULBmqqICACICVVVu2442RcW7dgKHzFzZ8rFYsN+mseqv2KBBmKW7XJ4XEbyt6OSaVLVsAm/ClipDl7+L8LjscGTPlKxL9RiUUSZzD3VZVU51ssqLvI77NnK/jUA/C1hj+jHStOdeoWp5UaTtxo95cOG1rnuuJXjFK67TPIduVUEi/Ls64wNnlrkbDhRLgEeKfwBfIruFx8ZI/YAAAAASUVORK5CYII=")!)!

    static func title(_ string: String, color: UIColor, maxWidth: CGFloat) -> UIImageView {
        let bytes = Array(string.uppercased().utf8)
        let size = CGSize(width:CGFloat(max(1,bytes.count)*15),height:19)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size:size,format:format).image { context in
            context.cgContext.interpolationQuality = .none
            for (index,code) in bytes.enumerated() where (33...90).contains(code) {
                let rect = box(CGFloat(Int(code)-32)*15,0,15,19)
                if let glyph = atlas.cropping(to:rect) {
                    UIImage(cgImage:glyph).draw(at:CGPoint(x:CGFloat(index)*15,y:0))
                }
            }
        }
        let view = UIImageView(image:image.withRenderingMode(.alwaysTemplate))
        view.tintColor = color
        view.layer.magnificationFilter = .nearest
        view.layer.minificationFilter = .nearest
        let scale = min(1.5,maxWidth/size.width)
        view.bounds = box(0,0,size.width*scale,size.height*scale)
        view.isAccessibilityElement = true; view.accessibilityLabel = string
        return view
    }
}

// spr_commentary_bg, entry 600. The trim is opaque and the central
// pixels have alpha 220/255. Tint with the selected end-zone palette.
private enum Commentary {
    static let backing = UIImage(data:Data(base64Encoded:"iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAASUlEQVR42u2TsREAIAgDE1Zh/5GcBRvxkEqxJVWKfLonVszM8BCSBACpwJFhgsclr16kAB9bwWf6oA/ygT5we8uqTG6kRDUrOk/bqBcao6QpkQAAAABJRU5ErkJggg==")!)!
    // The 16×16 sprite has 3 px caps on every side. Keep these in sprite
    // units before the board transform, including the translucent inner step.
    static func plate(_ tint: UIColor) -> UIImage {
        backing.withTintColor(tint,renderingMode:.alwaysOriginal)
            .resizableImage(withCapInsets:UIEdgeInsets(top:3,left:3,bottom:3,right:3),resizingMode:.stretch)
    }
    private static let endZones: [Int:Int] = [
        32:0xbc9b6a, 33:0xf56600, 34:0x003087, 35:0xceb888,
        36:0xb3a369, 37:0xad0000, 38:0x005030, 39:0xcc0000,
        40:0x7bafd4, 41:0x003594, 42:0xf76900, 43:0x232d48,
        44:0x630031, 45:0x9e7e38, 46:0xe00122, 47:0x592a8a,
        48:0xc8102e, 49:0x003087, 50:0x00225b, 51:0x0033a0,
        52:0x006747, 53:0x9d2235, 54:0x418fde, 55:0x002d72,
        56:0xba9b37, 57:0x154734, 58:0xc8102e, 59:0x0051ba,
        60:0x512888, 61:0x841617, 62:0xff7300, 63:0x4d1979,
        64:0xbd4000, 65:0xc00000, 66:0x002855, 67:0x13294b,
        68:0x990000, 69:0xffcd00, 70:0xe03a3e, 71:0x00274c,
        72:0x18453b, 73:0x7a0019, 74:0xe41c38, 75:0x4e2a84,
        76:0xfa0000, 77:0x410e45, 78:0xceb888, 79:0xcc0033,
        80:0xc5050c, 81:0x046a38, 82:0x081e3f, 83:0x003366,
        84:0x002f8b, 85:0x00b140, 86:0x0066cc, 87:0x00853e,
        88:0x003057, 89:0x00205b, 90:0x000000, 91:0x006341,
        92:0xff8200, 93:0xf15a22, 94:0xc60c30, 95:0x002d62,
        96:0xd4bf91, 97:0x002e5d, 98:0x861f41, 99:0x0c2340,
        100:0x000e2f, 101:0x572932, 102:0x410e45, 103:0xba0c2f,
        104:0xfe5000, 105:0x005bbb, 106:0x6a0032, 107:0x006633,
        108:0x002664, 109:0xb61e2e, 110:0xba0c2f, 111:0x00694e,
        112:0x15397f, 113:0x6c4023, 114:0x003087, 115:0xd64309,
        116:0x1e4d2b, 117:0xdb0032, 118:0x024731, 119:0x003366,
        120:0xba0c2f, 121:0xa6192e, 122:0x0055a2, 123:0xcf0a2c,
        124:0x00263a, 125:0xffc425, 126:0xcc0033, 127:0x8c1d40,
        128:0x003262, 129:0xcfb87c, 130:0x154733, 131:0xdc4405,
        132:0x8c1515, 133:0x2d68c4, 134:0x990000, 135:0xcc0000,
        136:0x4b2e83, 137:0x981e36, 138:0x9e1b32, 139:0x9d2235,
        140:0x0b2341, 141:0x0021a5, 142:0xba0c2f, 143:0x0033a0,
        144:0x461d7c, 145:0x660000, 146:0xf1b82d, 147:0x006ba6,
        148:0x73000a, 149:0xff8200, 150:0x780000, 151:0x1f1f1f,
        152:0x010101, 153:0xcc092f, 154:0x006f71, 155:0x110e44,
        156:0x0039a6, 157:0xce181e, 158:0x840029, 159:0x00205b,
        160:0x7c183e, 161:0x8a2432, 162:0x450084, 163:0xc41e3a,
        164:0x4f2d7f, 165:0x8a0039, 166:0xcc0000, 167:0xfdbb30,
        168:0x46166b, 169:0x003831, 170:0xa10022, 171:0xb3a369,
        172:0xff671f, 173:0x660033, 174:0x00205b, 175:0x003466,
        176:0x031c65, 177:0x154734, 178:0x043927, 179:0x002855,
        180:0x4b2682, 181:0xb4975b, 182:0xf58025, 183:0xa8996e,
        184:0xbf2f37, 185:0xf3b237, 186:0x14234b, 187:0x461660,
        188:0x00539f, 189:0x73000a, 190:0x0060a9, 191:0x003263,
        192:0x410e45, 193:0x68abe8, 194:0x000066, 195:0x990000,
        196:0xffbb00, 197:0x00205b, 198:0x115740, 199:0x4e3629,
        200:0x003865, 201:0xb31b1b, 202:0x046a38, 203:0xa41034,
        204:0x990000, 205:0xff671f, 206:0x00356b, 207:0xee3124,
        208:0x003a63, 209:0x1b4383, 210:0x007a53, 211:0x880023,
        212:0x862633, 213:0xce1126, 214:0x0142bc, 215:0xc00000,
        216:0x009a44, 217:0x0a5640, 218:0x4b116f, 219:0xad0000,
        220:0x0033a0, 221:0x720000, 222:0x663399, 223:0xc8102e,
        224:0x00539b, 225:0x410e45, 226:0x69b3e7, 227:0x003768,
        228:0xce1141, 229:0x790000, 230:0x2f2975, 231:0x00483a,
        232:0x919295, 233:0x666666, 234:0xecac00, 235:0x666666,
        236:0x00539f, 237:0x4f2984, 238:0xf79728, 239:0x003865,
        240:0x821019, 241:0x860038, 242:0x410e45, 243:0x602d89,
        244:0xa8996e, 245:0x653600, 246:0x13294b, 247:0xac1a2f,
        248:0xce1141, 249:0x004477, 250:0xc8102e, 251:0xffcf00,
        252:0x0060a9, 253:0x74253d, 254:0x002868, 255:0x3b8729,
        256:0x381e0e, 257:0x00386b, 258:0x3975b7, 259:0x410e45,
        260:0x0021a5, 261:0xf76800, 262:0x002649, 263:0x592c88,
        264:0x886e4c, 265:0xa71f23, 266:0x273a80, 267:0xcb333b,
        268:0xdc0032, 269:0x00529b, 270:0xae132a, 271:0x663399,
        272:0x006341, 273:0x00386c, 274:0x660000, 275:0xc99700,
        276:0xf2a900, 277:0xee7624, 278:0x002147, 279:0x00703c,
        280:0xce8e00, 281:0xeeb310, 282:0xeaa921, 283:0x330066,
        284:0x58b6e7, 285:0x7c183e, 286:0x4f2170, 287:0xfe5100,
        288:0xc41425, 289:0x613393, 290:0x5a2b81, 291:0xba1c21,
        292:0x410e45, 293:0x00594e, 294:0x0065a6, 295:0x002d72,
        296:0xff5e17, 297:0x800000, 298:0x00205b, 299:0x003da5,
        300:0x000000, 301:0x003da5, 302:0x003087, 303:0x003da5,
        304:0x003da5, 305:0x003da5, 306:0x003da5, 307:0xff6600,
        308:0x800000, 309:0xc8102e, 310:0x800000, 311:0x800000,
        312:0x800000, 313:0x800000, 314:0x800000, 315:0x800000,
        316:0x800000, 317:0x800000, 318:0x800000, 319:0x00387d,
        320:0x00387d, 321:0x00387d, 322:0x00387d, 323:0x00387d,
        324:0x00387d, 325:0x00387d, 326:0x00387d, 327:0x9e1b32,
        328:0xc41230, 329:0x9e1b32, 330:0x9e1b32, 331:0x9e1b32,
        332:0x9e1b32, 333:0x9e1b32, 334:0x9d2235, 335:0x9e1b32,
        336:0x9e1b32, 337:0x9e1b32, 338:0x9e1b32, 339:0x9e1b32,
        340:0x007a43, 341:0x4b2683, 342:0x003da5, 343:0x005bac,
        344:0x003da5, 345:0x003da5, 346:0xc8102e, 347:0x003da5,
        348:0x000000, 349:0x000000, 350:0x9e1b32, 351:0x9e1b32,
        352:0x9e1b32, 353:0x9e1b32, 354:0x9e1b32, 355:0xbe1e2d,
        356:0x9e1b32, 357:0x9e1b32, 358:0x003087, 359:0x0033a0,
        360:0x681c32, 361:0x663399, 362:0x800000, 363:0xcc0000,
        364:0x681c32, 365:0x0033a0, 366:0x681c32, 367:0x681c32,
        368:0x6b2880, 369:0x800000, 370:0xf58220, 371:0xbda55d,
        372:0xc8102e, 373:0xc8102e, 374:0xc8102e, 375:0x002d62,
        376:0xce1126, 377:0x003366, 378:0x002d62, 379:0x002d62,
        380:0x008a39, 381:0xc8102e, 382:0x006747, 383:0x003da5,
        384:0x003da5, 385:0x003da5, 386:0x003da5, 387:0x003da5,
        388:0x003da5, 389:0x003da5, 390:0x003da5, 391:0x003da5,
        392:0x522398, 393:0x0033a0, 394:0x0033a0, 395:0x0033a0,
        396:0x0033a0, 397:0x0033a0, 398:0x0033a0, 399:0x0033a0,
        400:0x1455a2, 401:0x0033a0, 402:0x612d87, 403:0x612d87,
        404:0x612d87, 405:0x612d87, 406:0x612d87, 407:0x612d87,
        408:0x512888, 409:0x612d87, 410:0x612d87, 411:0x612d87,
        412:0x612d87, 413:0x612d87, 414:0x612d87, 415:0x612d87,
        416:0x9e1b32, 417:0x9e1b32, 418:0x9e1b32, 419:0xe6b325,
        420:0xd02030, 421:0x9e1b32, 422:0x0066a1, 423:0x522d80,
        424:0x9e1b32, 425:0x9e1b32, 426:0x9e1b32, 427:0x9e1b32,
        428:0x003366, 429:0xc8102e, 430:0x003087, 431:0x003087,
        432:0x003087, 433:0x003366, 434:0x003087, 435:0x003087,
        436:0x003087, 437:0x003087, 438:0xc8102e, 439:0x003da5,
        440:0x00563f, 441:0x00563f, 442:0x006747, 443:0x000000,
        444:0x002a5c, 445:0x006747, 446:0xc41230, 447:0x00563f,
        448:0x003da5, 449:0x003da5, 450:0x003da5, 451:0x800000,
        452:0x003c71, 453:0xce1126, 454:0x003da5, 455:0x003da5,
        456:0x003e7e, 457:0x003da5, 458:0x006747,
    ]
    static func color(_ school: School, home: Bool) -> Int {
        let base = endZones[school.id] ?? school.trim
        var h: CGFloat = 0, s: CGFloat = 0, v: CGFloat = 0
        rgba(base).getHue(&h,saturation:&s,brightness:&v,alpha:nil)
        if home {
            s = max(0,s-25.0/255)
            v = min(225.0/255,max(50.0/255,v+20.0/255))
        } else if base == white { return 0xafafaf }
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        UIColor(hue:h,saturation:s,brightness:v,alpha:1).getRed(&r,green:&g,blue:&b,alpha:nil)
        func component(_ c: CGFloat) -> Int {
            let n = v > 200.0/255 ? c*0.8:(v < 50.0/255 ? c*0.8+0.2:c)
            return Int((255*n).rounded())
        }
        return (component(r)<<16) | (component(g)<<8) | component(b)
    }
}

// Use separate alpha values for the three overlapping rectangles. Fading
// a composited image would hide the backing under a half-transparent fill.
final class PulseMeter: UIView {
    private let back = UIView(frame:box(0,12,56,6))
    private let cap = UIView(frame:box(1,13,54,4))
    private let bar = UIView(frame:box(1,13,54,4))
    private let loud = FieldType.label("LOUD")
    private let crowd = FieldType.label("CROWD")
    init() {
        super.init(frame:box(212,0,56,18))
        isUserInteractionEnabled = false
        back.backgroundColor = .black; cap.backgroundColor = rgba(0x606060)
        for label in [loud,crowd] { label.center = CGPoint(x:28,y:7) }
        for layer in [back,cap,bar,loud,crowd] { addSubview(layer) }
    }
    required init?(coder: NSCoder) { fatalError() }
    private var last: (Double,Int,Int,Int,String)?
    func display(_ p: StadiumPulse) {
        let state = (p.alpha,Int(p.track),Int(p.fill),p.color,p.caption)
        if let last, last == state { return }
        last = state
        isHidden = p.alpha <= 0
        guard !isHidden else { return }
        let a = CGFloat(p.alpha)
        back.alpha = 0.55*a; cap.alpha = 0.35*a; bar.alpha = a
        cap.frame.size.width = CGFloat(p.track)
        bar.frame.size.width = CGFloat(p.fill)
        bar.backgroundColor = rgba(p.color)
        loud.alpha = p.caption == "LOUD" ? a:0
        crowd.alpha = p.caption == "CROWD" ? a:0
    }
}

enum FieldTest: String, CaseIterable {
    case wheel = "RB WHEEL", short = "4TH & 2", pass = "PROTECTION"
    case blitz = "RUSH THE QB", pick = "PICK RETURN", bounce = "INCOMPLETE"
    case pat = "EXTRA POINT", fieldGoal = "FIELD GOAL", punt = "PUNT"
    case returnPunt = "PUNT RETURN", qb = "QB KNEEL", receive = "KICK KNEEL"
    case quarter = "QUARTER CARD"

    var hint: String {
        switch self {
        case .wheel: return "HOLD A PASS TO WATCH THE TURN"
        case .short: return "TEST THE OUTSIDE RECEIVER"
        case .pass: return "HOLD A PASS AGAINST THE BLITZ"
        case .blitz: return "PICK A DEFENDER AND RUSH"
        case .pick: return "STEER THE RED RETURNER"
        case .bounce: return "WATCH THE BOUNCE AFTER THE WHISTLE"
        case .pat, .fieldGoal, .punt: return "TAP POWER THEN AIM  ·  WAIT TO TEST A BLOCK"
        case .returnPunt: return "TAP TO START  ·  STEER AFTER THE CATCH"
        case .qb: return "DIVE BEFORE REACHING THE LINE"
        case .receive: return "DIVE BEFORE LEAVING THE END ZONE"
        case .quarter: return "TAP ANYWHERE"
        }
    }
}

struct PracticeBuild {
    let number: String
    let version: String
    let drills: [FieldTest]

    // Group drills by the release that introduced them.
    static let releases = [
        PracticeBuild(number:"78.1",version:"0.19.0",drills:[]),
        PracticeBuild(number:"75.1",version:"0.18.0",drills:[
            .wheel,.short,.pass,.blitz,.pick,.bounce,.pat,.fieldGoal,.punt,.returnPunt,.qb,.receive,.quarter
        ]),
        PracticeBuild(number:"67.1",version:"0.17.0",drills:[]),
        PracticeBuild(number:"62.1",version:"0.16.0",drills:[]),
        PracticeBuild(number:"59.1",version:"0.15.0",drills:[])
    ]
}

extension Desk {
    @objc func holdForPractice(_ press: UILongPressGestureRecognizer) {
        guard press.state == .began, press.view?.superview === board else { return }
        openFieldTests()
    }

    func openFieldTests() {
        guard practiceSession == nil else { return }
        let c = menuPage("PRACTICE FIELD",topBack:true) { self.home(3) }
        c.label("SELECT BUILD",240,47,8,0xafc5dd)
        let releases = PracticeBuild.releases
        for (i,build) in releases.enumerated() {
            let x = i == releases.count-1 && i%2 == 0 ? 138:29+(i%2)*218
            let rect = box(CGFloat(x),CGFloat(68+(i/2)*62),204,51)
            let enabled = !build.drills.isEmpty
            let title = "BUILD " + build.number
            let count = enabled ? "\(build.drills.count) DRILLS":"NO NEW DRILLS"
            let subtitle = "V\(build.version) · \(count)"
            let open: (() -> Void)? = enabled ? { self.startPractice(build) }:nil
            let button = c.tile(title,rect,art:{ p in
                p.label(title,102,10.5,10,enabled ? white:0x979797)
                p.label(subtitle,102,31.5,8,enabled ? MenuCanvas.yellow:0x979797)
            },action:open)
            button.accessibilityValue = subtitle
        }
    }

    // Enter practice only after a playable build is chosen. Keep the
    // unsaved exhibition setup intact while browsing the build list.
    private func startPractice(_ build: PracticeBuild) {
        guard practiceSession == nil, !build.drills.isEmpty else { return }
        Audio.shared.college.enter(.other)
        let setup = (match,teams,kits,humans,rosters,stadiumID,ballKind)
        let play = (concept,calls,coverage,disguise,defensive,passed,stopAtWhistle)
        practiceSession = (build,{ [weak self] in
            guard let self else { return }
            (self.match,self.teams,self.kits,self.humans,self.rosters,self.stadiumID,self.ballKind) = setup
            (self.concept,self.calls,self.coverage,self.disguise,self.defensive,self.passed,self.stopAtWhistle) = play
        })
        teams = [141,35]; kits = [1,0]; stadiumID = 1; ballKind = 0
        rosters = teams.map { Campus.roster($0) }
        linked = false; drill = false
        scene.art = uniforms()
        scene.stadium(Campus.team(teams[1]),weather:0,visitors:Campus.team(teams[0]))
        fieldTests()
    }
    func fieldTests() {
        guard let build = practiceSession?.build else { return }
        fieldTest = nil; kickState = nil; resumeMessage = nil
        scene.home()
        let c = menuPage("PRACTICE FIELD",topBack:true) {
            self.practiceSession?.restore()
            self.practiceSession = nil
            self.openFieldTests()
        }
        c.label("BUILD \(build.number) · \(build.drills.count) DRILLS",240,31,8,0xafc5dd)
        for (index,test) in build.drills.enumerated() {
            let col = CGFloat(index%3), row = CGFloat(index/3)
            let x = 15+col*152, y = 52+row*41
            let button = c.key(test.rawValue,box(x,y,146,34),test == .quarter ? sand:nil,9) {
                self.runFieldTest(test)
            }
            button.accessibilityHint = test.hint
        }
        c.label("ONE PLAY · RETRY ANYTIME · NO SAVE",316,229,8,MenuCanvas.secondary)
    }
    private func fieldControls() {
        guard let test = fieldTest else { return }
        key("DRILLS",box(8,3,70,24),0x101e32,8) { self.fieldTests() }
        key("RETRY",box(402,3,70,24),0x101e32,8) { self.runFieldTest(test) }
        // Reserve the top for the meter on kicks. On scrimmage plays the
        // bottom edge can contain the near receiver and the route arrow.
        let meter = test == .fieldGoal || test == .pat || test == .punt
        let hint = panel(box(86,meter ? 222:34,308,18),0,0.76)
        hint.isUserInteractionEnabled = false
        text(test.hint,box(4,1,300,16),8,white,hint)
    }
    func runFieldTest(_ test: FieldTest) {
        guard practiceSession?.build.drills.contains(test) == true else { return }
        fieldTest = test; kickState = nil; resumeMessage = nil
        timer?.invalidate(); timer = nil
        match = Match(minutes:2,receive:0)
        match.series(test == .short ? 78:32)
        defensive = test == .blitz || test == .pick
        if defensive || test == .returnPunt { match.side = 1 }
        humans = [true,false]
        calls = 0; coverage = 0; disguise = -1; passed = false; stopAtWhistle = false
        GameDiagnostics.shared.event("PRACTICE",test.rawValue)
        switch test {
        case .quarter:
            match.quarter = 2
            possession(0,1)
        case .pat, .fieldGoal:
            match.series(test == .pat ? 97:74)
            if test == .pat { match.stage = .conversion }
            kick(false)
        case .punt, .returnPunt:
            match.downs = 4
            kick(true,cpu:test == .returnPunt)
        default:
            if test == .short { match.downs = 4; match.line = match.ball+2; match.quarter = 2; match.clock = 40 }
            let name = test == .wheel ? "Post wheel":"Slant wheel"
            concept = PassingDrill.playNames.firstIndex(of:name) ?? 0
            snap(returning:test == .receive,change:false)
        }
        if test == .quarter || kickState != nil { fieldControls() }
    }
}

extension Desk {
    func clearPulse() {
        pulseTraceKey = -1
        scene.pulseFrame = nil
        scene.crowdOffset = .zero
        board.layer.sublayerTransform = CATransform3DIdentity
        pulseMeter.removeFromSuperview()
    }

    private func reactToPlay(_ before: Match, goal: Bool = false) {
        guard var p = match.pulse else { return }
        p.change(from:before,to:match,kick:goal,homeSide:stadiumID)
        match.pulse = p
    }

    private func presentPulse(_ p: StadiumPulse) {
        if p.alpha > 0 && pulseMeter.superview == nil { board.addSubview(pulseMeter) }
        pulseMeter.display(p)
        Audio.shared.crowd(p)
        let reduce = UIAccessibility.isReduceMotionEnabled
        let power = ProcessInfo.processInfo.isLowPowerModeEnabled
        let amount = CGFloat(reduce ? 0:(p.shake > 0 ? p.shake*(power ? 0.5:1):p.rumble))
        // Report changes at visible thresholds, not every animation frame.
        let key = (p.alpha > 0 ? 1:0) + (p.caption == "LOUD" ? 2:0) + (amount > 0.05 ? 4:0)
            + (p.pressure ? 8:0) + 16*(p.fill/5) + (p.setup ? 256:0)
        if key != pulseTraceKey || p.buzz {
            pulseTraceKey = key
            let f = GameDiagnostics.number
            GameDiagnostics.shared.event("PULSE","label=\(p.caption) shown=\(f(p.shown)) cap=\(f(p.capacity)) " +
                "fill=\(p.fill) rgb=\(String(p.color,radix:16)) alpha=\(f(p.alpha)) strength=\(f(p.strength)) " +
                "pressure=\(p.pressure) noise=\(f(p.noise)) wobble=\(f(p.wobble)) shake=\(f(Double(amount))) " +
                "buzz=\(p.buzz && prefs.vibration && Audio.shared.enabled) bed=\(f(p.bed)) audio=\(Audio.shared.enabled)")
        }
        if amount > 0.05 {
            let x = CGFloat.random(in:-amount...amount), y = CGFloat.random(in:-amount...amount)
            let scale = max(1,board.transform.a)
            scene.crowdOffset = CGPoint(x:x/scale,y:y/scale)
            board.layer.sublayerTransform = CATransform3DMakeTranslation(x/scale,y/scale,0)
        } else if scene.crowdOffset != .zero {
            scene.crowdOffset = .zero
            board.layer.sublayerTransform = CATransform3DIdentity
        }
        if p.buzz && prefs.vibration && Audio.shared.enabled {
            UIImpactFeedbackGenerator(style:.light).impactOccurred()
            DispatchQueue.main.asyncAfter(deadline:.now()+0.12) { [weak self] in
                if let self, self.playing && self.scene.preSnap && self.prefs.vibration {
                    UIImpactFeedbackGenerator(style:.light).impactOccurred()
                }
            }
        }
    }

    private func followCrowd() {
        guard match.pulse != nil, !drill else { return }
        let passer = rosters[1-stadiumID].first { $0.position == "QB" && $0.eligible }
        let calm = passer.map {
            StadiumPulse.calm(skill:Double($0.traits[0]),age:Double(17+$0.year),attitude:Double($0.morale)/5)
        } ?? 0
        scene.pulseFrame = { [weak self] seconds, play in
            guard let self, var p = self.match.pulse, !self.scene.replaying else { return (0,0) }
            let away = self.match.side != self.stadiumID
            let ready = play.phase == .ready
            p.tick(seconds,away:away,down:self.match.downs,ready:ready,calm:calm,
                   quarter:self.match.quarter,margin:self.match.score[1]-self.match.score[0],kicking:play.returning)
            if play.phase == .running && play.interceptor == nil && !play.returning {
                p.gain((play.ballSpot.x-play.scrimmage)/20,away:away)
            }
            self.match.pulse = p
            self.presentPulse(p)
            let k = ready && away ? p.noise*(1-calm):p.strength
            return (play.returning ? 0:k,UIAccessibility.isReduceMotionEnabled ? 0:p.wobble)
        }
    }

    private func conversionAnnouncement(_ team: Int, made: Bool) {
        GameDiagnostics.shared.event("CONVERSION","team=\(team) made=\(made) \(match.diagnosticState)")
        stagePage(1300)
        banner(made ? "Scored!":"Missed!",Commentary.color(Campus.team(teams[team]),home:team == stadiumID))
        let proceed = { [weak self] in
            guard let self, self.match.stage == .receive else { return }
            self.startKickoff(afterTry:true)
        }
        continueArea(proceed)
        pauseControl {
            self.resumeMessage = proceed
            self.pausePage()
        }
        timer = Timer.scheduledTimer(withTimeInterval:1.4,repeats:false) { _ in proceed() }
    }
}

private final class ReplayLines: UIView {
    override func draw(_ rect: CGRect) {
        guard let ctx = UIGraphicsGetCurrentContext() else { return }
        ctx.setFillColor(UIColor.black.withAlphaComponent(0.085).cgColor)
        for y in stride(from:CGFloat(0),to:bounds.height,by:2) {
            ctx.fill(CGRect(x:0,y:y,width:bounds.width,height:0.65))
        }
    }
}

extension Desk {
    func eligible(_ roster: [Athlete]) -> [Athlete] {
        DepthChart(roster).receivers
    }
    func pickRoute() {
        screen(); header("PASSING CONCEPTS") { self.practice() }
        let list = scroll(box(9,33,462,189),(Playbook.templates.count+2)/3,30)
        for (i,play) in Playbook.templates.enumerated() {
            let color = [0x1f6953,0x245b9b,0x813951][play.group]
            key(play.name.uppercased(),box(4+CGFloat(i%3)*153,CGFloat(i/3)*30,146,25),i==concept ? gold:color,8,list) {
                self.concept = i; self.practice()
            }
        }
        for (i,name) in ["QUICK","INTERMEDIATE","DEEP"].enumerated() {
            text(name,box(63+CGFloat(i)*132,236,126,21),8).backgroundColor = rgba([0x1f6953,0x245b9b,0x813951][i])
        }
    }
    func practice() {
        Audio.shared.college.enter(.other)
        drill = true; linked = false
        let c = menuPage("PASSING PRACTICE") { self.home(1) }
        c.outline("SETUP",box(53,58,374,108))
        func choice(_ name: String,_ value: String,_ x: CGFloat,_ width: CGFloat,_ action: @escaping () -> Void) {
            c.tile(name+" "+value,box(x,80,width,52),art:{ pen in
                pen.label(name,width/2,13,8,MenuCanvas.secondary)
                pen.label(value,width/2,31,8,white,limit:width-10)
            },action:action)
        }
        choice("ROUTE",PassingDrill.playNames[concept].uppercased(),65,118) { self.pickRoute() }
        choice("ARM","\(arm) / 10",193,87) { self.arm = self.arm%10+1; self.practice() }
        choice("STYLE",prefs.extended ? "EXTENDED":"ORIGINAL",290,118) {
            self.prefs.extended.toggle(); self.savePrefs(); self.practice()
        }
        c.label("PULL LEFT TO SNAP · RELEASE TO THROW",240,142,8,MenuCanvas.secondary)
        for (i,title) in ["DRILLS","LIVE"].enumerated() {
            c.key(title,box(100+CGFloat(i)*150,190,130,38),sand,11) {
                self.scene.art = FieldArt(); self.scene.concept = self.concept
                self.scene.strength = self.arm; self.scene.extended = self.prefs.extended
                self.scene.start(live:i==1); self.liveHUD()
            }
        }
    }
    private func matchAudio(sim: Bool) -> CollegeAudio.Scene {
        guard !linked, practiceSession == nil, fieldTest == nil,
              !sim, humans.contains(true) else { return .other }
        switch exhibitionLeague {
        case .college: return .exhibition
        case .nfl: return .nfl
        case .highSchool: return .other
        }
    }
    func newGame(_ resume: Match? = nil,sim: Bool = false) {
        Audio.shared.college.enter(matchAudio(sim:sim))
        drill = false; resumeMessage = nil
        match = resume ?? Match(minutes:prefs.minutes,receive:Int.random(in:0...1))
        let home = teams[stadiumID]
        let highMode = !linked && exhibitionLeague == .highSchool
        let neutral = linked || highMode ? nil:neutralName
        let id = linked || highMode || neutral != nil ? home:(venue ?? home)
        let nflNeutral = NFL.ids.contains(home) && neutral != nil
        let neutralEvent = nflNeutral || linked && ["NATIONAL TITLE","SEMIFINAL","BOWL GAME"].contains(program.next?.title ?? "")
        if prefs.stadiumPulse == false || neutralEvent {
            match.pulse = nil
        } else if match.pulse == nil {
            match.pulse = StadiumPulse.stadium(home:Campus.team(teams[stadiumID]),away:Campus.team(teams[1-stadiumID]),
                                               season:linked ? program:nil)
        }
        if resume == nil { match.firstLeft = Bool.random() }
        if match.broadcast == nil {
            match.broadcast = Broadcast.choose(Campus.team(teams[0]),Campus.team(teams[1]))
        }
        // Resolve random choices once per exhibition. Keep old preferences
        // and games resumed from a save on their existing weather path.
        var weather = prefs.weather
        var light = 1
        if !linked && resume == nil {
            let choice = prefs.exhibitionWeather ?? 0
            weather = choice == 0 ? Int.random(in:0...2):bound(choice-1,0,2)
            light = prefs.exhibitionLight ?? 0
            if light == 0 {
                let names = Set(teams.map { Campus.team($0).name.lowercased() })
                let roll = Int.random(in:0..<100)
                if names == Set(["michigan","ohio state"]) { light = 1 }
                else if roll < 30 { light = 4 }
                else if roll < 51 { light = 2 }
                else { light = roll < 65 ? 3:1 }
            }
        }
        if !linked && !nflNeutral && NFL.ids.contains(id) && NFL.clubs[id]?.team.covered == true {
            weather = 0
        }
        if match.wind == nil { match.wind = .weather(weather) }
        Audio.shared.college.configure(teams,home:stadiumID,venue:neutral == nil ? id:nil,
                                       weather:weather,light:light,wind:match.wind?.speed ?? 0)
        calls = 3; coverage = 2; disguise = -1
        scene.art = uniforms()
        scene.stadium(Campus.team(id),weather:weather,neutral:neutral,visitors:Campus.team(teams[0]),
                      lighting:light,homeTeam:Campus.team(home),kit:kits[stadiumID],
                      rivalry:!highMode && (linked || venue == nil),week:linked ? program.week:1)
        recordEnvironment()
        GameDiagnostics.shared.event("MATCH","teams=\(teams[0]),\(teams[1]) kits=\(kits[0]),\(kits[1]) home=\(stadiumID) venue=\(id) " +
            "humans=\(humans[0]),\(humans[1]) linked=\(linked) resume=\(resume != nil) sim=\(sim) " +
            "weather=\(weather) light=\(light) wind=\(match.wind?.speed ?? 0),\(match.wind?.direction ?? 0) " +
            "pulseCap=\(match.pulse?.capacity ?? 0) \(match.diagnosticState)")
        if sim || !humans.contains(true) { simulateAll() }
        else { advance() }
    }
    func simulateOne() {
        let side = match.side
        let a = Campus.team(teams[side])
        let d = Campus.team(teams[1-side])
        let line = DepthChart(rosters[side]).rating(offense:true)
        let shell = DepthChart(rosters[1-side]).rating(offense:false)
        let bonus = linked ? (side==0 ? program.staff[0]/4 : -program.staff[1]/4) : 0
        let previous = match
        match.simulateSnap(attack:bound((a.offense+line)/2+bonus,1,10),defense:(d.defense+shell)/2)
        Audio.shared.college.skippedSnap(previous,match)
        reactToPlay(previous)
        GameDiagnostics.shared.event("RESOLVE","sim=true from=\(previous.stage.rawValue) sideBefore=\(side) \(match.diagnosticState)")
    }
    func simulateAll() {
        Audio.shared.college.enter(.other)
        for _ in 0..<500 {
            if match.stage == .final { break }
            simulateOne()
        }
        if match.stage == .final { finalScore() }
        else { advance() }
    }
    func kickoffPage(halftime: Bool = false) {
        stagePage(1300)
        if halftime || (match.quarter == 1 && match.clock == match.duration && match.score == [0,0]) {
            Audio.shared.college.kickoff(kicking:teams[1-match.side],half:halftime,match:match,
                                         kicker:exhibitionLeague == .nfl ? DepthChart(rosters[1-match.side]).starters[22]:nil)
        }
        let receiving = humans[match.side]
        banner(halftime ? "End of 1st half":"GET READY!")
        let label = receiving ? "Receive":"Kick Off"
        let start = KickPrompt(frame:box(192,180,96,32))
        start.accessibilityLabel = label
        start.addAction(UIAction { [weak self,weak start] _ in
            guard let self, let start, start.superview === self.board, start.isEnabled else { return }
            start.isEnabled = false
            Audio.shared.cue("click",0.18)
            self.startKickoff()
        },for:.touchUpInside)
        board.addSubview(start)
        kickArt(start,label)
        continueArea { [weak start] in start?.sendActions(for:.touchUpInside) }
    }
    private func kickArt(_ button: UIButton,_ caption: String,_ sprite: String = "fieldgoalbtn",_ frame: Int = 0) {
        button.layer.borderWidth = 0; button.backgroundColor = .clear
        photo(FieldArt.graphic(sprite,frame),button.bounds,button)
        let title = FieldType.label(caption)
        title.center = CGPoint(x:48,y:6); button.addSubview(title)
    }

    // Both release and the alarm can fire on one run-loop turn. A pause
    // cancels the alarm and hands the continuation to Resume exactly once.
    private func announceKick(_ caption: String,_ x: Double,_ color: Int,next action: @escaping ()->Void) {
        stagePage(x,commentary:true)
        banner(caption,color)
        var finished = false
        let proceed = { [weak self] in
            guard let self, !finished else { return }
            finished = true
            self.timer?.invalidate(); self.timer = nil
            action()
        }
        continueArea(proceed)
        pauseControl { [weak self] in
            guard let self, !finished else { return }
            finished = true
            self.resumeMessage = action
            self.pausePage()
        }
        timer = Timer.scheduledTimer(withTimeInterval:100.0/60,repeats:false) { _ in proceed() }
    }
    private func fieldPosition(_ cards: ArraySlice<String>) {
        guard let caption = cards.first else {
            advance()
            if defensive && playing { scene.revealPossession() }
            return
        }
        let school = Campus.team(teams[match.side])
        let tint = Commentary.color(school,home:match.side == stadiumID)
        announceKick(caption,300,tint) { [weak self] in
            self?.fieldPosition(cards.dropFirst())
        }
    }
    func startKickoff(afterTry: Bool = false) {
        guard match.stage == .receive else { return }
        let team = 1-match.side
        let kicker = rosters[team].first { $0.position == "K" && $0.eligible }
        if humans[match.side] && prefs.returns && !(linked && program.career) {
            defensive = false
            snap(returning:true)
            return
        }
        let previous = match.quarter
        let last = kicker?.name.split(separator:" ").last.map(String.init)
        let school = Campus.team(teams[team])
        let message = (last.map { $0+" kicks off for " } ?? "Kickoff by ")+school.name
        match.simulateKickoff(kicker:humans[team] ? kicker?.traits:nil)
        let liveSeries = humans[match.side] || (prefs.defense && !(linked && program.career))
        let gain = liveSeries ? Int.random(in:7...15)+Int.random(in:0...max(0,prefs.difficulty)):nil
        let receiver = Campus.team(teams[match.side]).name
        let cards = match.quarter == previous ? match.kickoffCards(receiver,returnGain:gain):[]
        GameDiagnostics.shared.event("RESOLVE","kickoff=true afterTry=\(afterTry) \(match.diagnosticState)")
        if linked { save(match) }
        let next = match.side
        Audio.shared.cue("kick",0.75)
        let position = { [weak self] in
            guard let self else { return }
            guard self.match.quarter == previous, self.match.stage == .scrimmage else {
                self.possession(next,previous); return
            }
            self.fieldPosition(cards[...])
        }
        if afterTry { position() }
        else { announceKick(message,850,Commentary.color(school,home:team == stadiumID),next:position) }
    }
    func advance() {
        if linked { save(match) }
        if match.stage == .final { finalScore(); return }
        if match.stage == .receive { kickoffPage(); return }
        let cpu = !humans[match.side]
        defensive = cpu && prefs.defense && !(linked && program.career)
        if defensive && match.stage == .conversion {
            let quarter = match.quarter
            let team = match.side, score = match.score[match.side]
            simulateOne()
            if match.stage == .receive && match.quarter == quarter {
                conversionAnnouncement(team,made:match.score[team] > score)
            }
            else { possession(1-match.side,quarter) }
            return
        }
        if defensive, let call = match.cpuKick {
            kick(call == .punt,cpu:true); return
        }
        if cpu && (!defensive || match.stage != .scrimmage && match.stage != .two) {
            let old = match.side
            let prev = match.score
            for _ in 0..<120 {
                simulateOne()
                if match.stage == .final || match.side != old || defensive { break }
            }
            if match.stage == .final { finalScore(); return }
            if linked { save(match) }
            screen()
            text(Campus.team(teams[old]).name.uppercased(),box(16,33,448,30),16,gold)
            text(match.score[old] > prev[old] ? "SCORE  +\(match.score[old]-prev[old])":"GAME UPDATE",box(20,73,440,23),12)
            for (i,line) in match.log.prefix(4).enumerated() { text(line,box(20,104+CGFloat(i)*19,440,18),8,dim) }
            continueArea { self.advance() }
            scoreBug(); return
        }
        if !cpu, let decision = match.kickChoice {
            let pat = decision == .extraPoint
            // Leave the actual next formation behind the fourth-down question.
            snap(decision:true)
            timer?.invalidate(); timer = nil; playing = false
            pitch.isUserInteractionEnabled = false
            let punt = decision == .punt
            let down = match.downName+" down"
            if !pat && !punt { windPanel(kicking:false) }
            let w = max(480,scene.size.width)
            let veil = panel(box(240-w/2,0,w,270),white,0.69)
            veil.isUserInteractionEnabled = true
            let question = pat ? "1 or 2 point conversion?" : (punt ? "Play 4th down or punt?":"Play "+down+" or go for field goal?")
            let card = key(question,pat ? box(149,112,182,30):box(111,112,258,30)) {}
            card.layer.shadowOpacity = 0; card.isEnabled = false
            key(pat ? "1 PT":down.uppercased(),box(pat ? 98:108,178,88,32)) {
                if pat { self.kick(false) }
                else { self.confirmPlay() }
            }
            key(pat ? "2 PT":(punt ? "PUNT":"FIELD GOAL"),box(pat ? 290:280,178,88,32)) {
                if pat { self.match.stage = .two; self.confirmPlay() }
                else { self.kick(punt) }
            }
            scoreBug()
            return
        }
        snap()
    }
    func stagePage(_ x: Double,commentary: Bool = false) {
        screen(navy,field:true); pitch.isUserInteractionEnabled = false
        scene.leftward = leftward; scene.stage(x,side:match.side)
        scoreBug(commentary:commentary)
    }
    func possession(_ side: Int,_ quarter: Int) {
        if linked { save(match) }
        if match.stage == .final { finalScore(); return }
        if quarter == 2 && match.quarter == 3 && match.stage == .receive {
            calls = 3; kickoffPage(halftime:true)
        } else if quarter != match.quarter {
            calls = 3; stagePage(1300)
            Audio.shared.college.period(match)
            let title = quarter > 4 ? "Overtime" : "End of "+["1st","2nd","3rd","4th"][quarter-1]+" quarter"
            banner(title)
            continueArea {
                if self.fieldTest == .quarter { self.fieldTests() }
                else { self.possession(side,self.match.quarter) }
            }
        } else if side != match.side && match.stage == .scrimmage {
            calls = 3; stagePage(300+match.exactBall*20)
            let school = Campus.team(teams[match.side])
            let turnover = match.log.first?.contains("INTERCEPTION") == true
            if turnover { banner(Campus.team(teams[side]).name+" turn it over") }
            else { banner(school.name+" on the "+String(min(match.ball,100-match.ball)),school.color) }
            continueArea { self.advance() }
            if turnover {
                timer = Timer.scheduledTimer(withTimeInterval:1.4,repeats:false) { [weak self] _ in self?.advance() }
            }
        } else { advance() }
    }
    func continueArea(_ action: @escaping ()->Void) {
        let area = UIButton(frame:board.convert(view.bounds,from:view))
        area.accessibilityLabel = "Continue"
        area.addAction(UIAction { [weak self,weak area] _ in
            guard let self, let area, area.superview === self.board, area.isEnabled else { return }
            area.isEnabled = false
            action()
        },for:.touchUpInside)
        board.insertSubview(area,at:0)
    }
    private func confirmPlay() {
        liveHUD()
        Audio.shared.college.lineup(match,players:DepthChart(rosters[match.side]),returning:false,
                                    formation:scene.result.formation,defense:DepthChart(rosters[1-match.side]))
    }
    func snap(returning: Bool = false,change: Bool = true,decision: Bool = false) {
        let context = match.playContext
        if change {
            concept = Playbook.choose(down:match.downs,need:match.distance,yard:match.ball,avoiding:concept,
                                      calls:defensive ? context.calls:CoverageHistory(),level:prefs.difficulty)
        }
        let formation = fieldTest != nil ? 0:(change ? Int.random(in:0..<10):scene.result.formation)
        let side = match.side
        let offense = DepthChart(rosters[side]), defense = DepthChart(rosters[1-side])
        let ratings = offense.starters[0].traits
        let receivers = offense.receivers
        let shortNames = receivers.map { p in p.name.split(separator:" ").prefix(2).map { String($0.prefix(1)) }.joined(separator:".") }
        let pace = receivers.map { $0.traits[2] }.reduce(0,+)/receivers.count
        let staff = linked ? (side==0 ? program.staff[0]/2 : -program.staff[1]/2):0
        let edge = offense.rating(offense:true)-defense.rating(offense:false)+staff
        let difficulty = defensive ? 3-prefs.difficulty:prefs.difficulty
        if defensive && change {
            coverage = context.coverage()
        }
        let pattern: Int
        if defensive { pattern = coverage }
        else if fieldTest == .pass { pattern = 0 }
        else if fieldTest == .short { pattern = 4 }
        else if fieldTest != nil { pattern = 2 }
        else { pattern = context.coverage() }
        var model = PassingDrill(concept:concept,strength:ratings[1],live:true,extended:prefs.extended,
                                 yard:match.ball,contest:true,difficulty:difficulty,scheme:pattern,showing:defensive ? disguise:-1,
                                 accuracy:ratings[0],speed:pace,edge:edge,formation:formation,flipped:match.downs%2==0,hash:match.hashOffset ?? 0,
                                 fraction:match.spotFraction ?? 0,shortYardage:match.downs >= 3 && match.distance <= 3)
        model.dress(offense:offense,defense:defense,cpuOffense:!humans[side],
                    cpuDefense:!humans[1-side],difficulty:prefs.difficulty)
        if returning {
            model.dressKickoff(offense,defense)
            let leg = defense.starters[22].traits
            if fieldTest == .receive {
                model.receiveKick(strength:7,skill:7,power:39,aim:0,reversed:leftward)
                for _ in 0..<500 where model.phase == .inFlight { model.advance(1.0/60) }
            } else {
                model.receiveKick(strength:leg[1],skill:leg[0],power:Int.random(in:39...55),
                                  aim:Int.random(in:-100...100)-9,edge:edge,reversed:leftward)
            }
        }
        switch fieldTest {
        case .pick: model.practiceInterception()
        case .bounce: model.practiceMiss()
        case .qb:
            model.touchDown(.zero); model.drag(Point(-55,0)); model.drag(.zero); model.lift(.zero)
        default: break
        }
        passed = false; stopAtWhistle = false
        scene.leftward = leftward
        scene.play(model,side:side,defense:defensive,line:match.exactLine,labels:prefs.labels ? shortNames:[],steer:prefs.steer,context:context,forcePass:fieldTest == .blitz)
        if fieldTest != nil { scene.waitForRunner() }
        GameDiagnostics.shared.event("LINEUP","side=\(side) edge=\(edge) coverage=\(pattern) disguise=\(disguise) " +
            "arm=\(ratings[1]) accuracy=\(ratings[0]) speed=\(pace) \(match.diagnosticState)")
        liveHUD()
        if change && !decision {
            Audio.shared.college.lineup(match,players:offense,returning:returning,formation:model.formation,defense:defense)
        }
    }
    // Compact 640 x 56 layout seen in the phone recording. Keep the
    // previous wide graphics package available for the other venues.
    private func compactScore() {
        let strip = panel(box(129,250.575,222,19.425),0,0)
        strip.tag = 820; strip.isUserInteractionEnabled = false
        let base = panel(box(0,0,640,56),white,1,strip)
        base.transform = CGAffineTransform(scaleX:222.0/640,y:222.0/640)
        base.center = CGPoint(x:111,y:9.7125)
        base.clipsToBounds = true; base.layer.cornerRadius = 5
        func title(_ value: String,_ rect: CGRect,_ size: CGFloat,_ color: Int) -> UILabel {
            let label = text(value,rect,size,color,base)
            label.font = UIFont(name:size > 36 ? "ByteBounce":"PixelPurl",size:size) ?? pixel(size)
            return label
        }
        for i in 0...1 {
            let team = Campus.team(teams[i])
            let x: CGFloat = i == 0 ? 0:563
            let labelX: CGFloat = i == 0 ? 81:437
            panel(box(x,0,77,56),team.color,1,base)
            logo(team.id,box(x+7,2,63,52),base)
            _ = title(team.name,box(labelX,0,122,24),24,0x090815)
            title(String(match.score[i]),box(i == 0 ? 199:380,-3,62,55),62,0x090815).tag = 830+i
            for j in 0..<3 {
                panel(box(labelX+13+CGFloat(33*j),25,30,5),team.color,j < match.timeouts[i] ? 1:0.25,base).tag = 840+10*i+j
            }
            let band = box(labelX+5,33,112,17)
            panel(band,team.color,1,base)
            if match.side == i && !scene.replaying {
                _ = title(match.down,band,18,team.color == white ? ink:white)
            }
        }
        panel(box(264,0,112,56),0x0c0912,1,base)
        _ = title("CW",box(274,0,92,29),29,0xf15c19)
        _ = title(match.period,box(267,30,46,23),18,white)
        scoreLabel = title(match.time,box(315,30,58,23),19,white)
    }

    // The handoff includes the ESPN layout but omits its layer images.
    // Build its 638 x 72 gradients, possession arrow and timeout ticks locally.
    private func espnScore(commentary: Bool) {
        let rect = board.convert(ESPNArt.frame(view.bounds.size),from:view)
        let strip = panel(rect,0,0)
        strip.tag = 820; strip.isUserInteractionEnabled = false
        let base = panel(box(0,0,638,72),0,0,strip)
        base.transform = CGAffineTransform(scaleX:rect.width/638,y:rect.height/72)
        base.center = CGPoint(x:rect.width/2,y:rect.height/2)
        let side = match.stage == .receive && !commentary ? 1-match.side:match.side
        photo(ESPNArt.plate(side,teams.map { Campus.team($0).color }),base.bounds,base)
        @discardableResult func label(_ value: String,_ rect: CGRect,_ size: CGFloat,
                                      _ align: NSTextAlignment = .center,_ color: Int = 0xffffff) -> UILabel {
            let l = text(value,rect,size,color,base,align)
            l.font = UIFont(name:size > 30 ? "ByteBounce":"PixelPurl",size:size) ?? pixel(size)
            return l
        }
        for i in 0...1 {
            let team = Campus.team(teams[i]), away = i == 0
            label(team.name,box(away ? 14:473,4,152,24),19,away ? .left:.right)
            logo(team.id,box(away ? 8:562,29,68,39),base)
            let x: CGFloat = away ? 152:422
            let clip = panel(box(x,21,64,43),0,0,base)
            clip.clipsToBounds = true
            // ByteBounce ink sits six design units below the UILabel center.
            let score = label(String(match.score[i]),box(1,-25,62,80),74)
            clip.addSubview(score); score.tag = 830+i
            for j in 0..<3 {
                panel(box(x+10+CGFloat(j)*16,59,12,4),white,j < match.timeouts[i] ? 1:0.22,base).tag = 840+10*i+j
            }
        }
        if !commentary && !scene.replaying && (match.stage == .scrimmage || match.tryPlay) {
            label(match.down,box(252,4,134,24),18)
        } else { photo(ESPNArt.layer("espn"),box(292,8,53,13),base) }
        scoreLabel = label(match.time,box(262,29,116,24),21)
        label(match.period,box(266,47,110,24),20,.center,0xf4d91b)
    }

    private func playerRibbon() {
        let side = match.side, play = scene.result
        let stats = match.stats[side]
        let who = defensive ? 1-side:side
        let name: String, detail: String
        let mood: Int
        if defensive {
            guard let selected = play.defender else { playerLabel?.text = nil; return }
            let lineup = DepthChart(rosters[who]).coverage
            guard lineup.indices.contains(selected) else { return }
            name = lineup[selected].name
            let line = match.defenderStats(selected,team:who)
            let pressure = (selected == 2 || selected == 4 || selected == 5 || line.sacks > 0)
            let picks = line.picks+(play.interceptor == selected && !match.tryPlay ? 1:0)
            let sacks = pressure ? " \(line.sacks) SACKS":""
            detail = "\(line.tackles) TOT\(sacks) \(picks) INT"
            mood = lineup[selected].mood
        } else if play.returning {
            let unit = DepthChart(rosters[side])
            guard let carrier = unit.returnUnit.first else { return }
            name = carrier.name; mood = carrier.mood
            if let i = unit.receivers.firstIndex(where:{ $0.id == carrier.id }) {
                detail = "\(stats.catches[i]) REC \(stats.receiving[i]) YDS \(stats.scores[i]) TD"
            } else { detail = carrier.position }
        } else if let i = play.carrier, i >= 0 {
            let targets = eligible(rosters[side])
            guard targets.indices.contains(i) else { return }
            name = targets[i].name
            let catches = "\(stats.catches[i]) REC \(stats.receiving[i]) \(i == 4 ? "REC YDS":"YDS") \(stats.scores[i]) TD"
            if i == 4 {
                let yards = stats.rush-stats.qbRush-(stats.sackYards ?? 0)
                detail = "\(stats.carries-(stats.qbCarries ?? 0)) CAR \(yards) RUSH YDS "+catches
            } else { detail = catches }
            mood = targets[i].mood
        } else {
            let qb = DepthChart(rosters[side]).starters[0]
            name = qb.name; mood = qb.mood
            let pick = play.interceptor != nil && !match.tryPlay ? 1:0
            detail = "\(stats.completions)/\(stats.attempts+pick) \(stats.yards) YDS \(stats.touchdowns) TD \(stats.picks+pick) INT"
        }
        let words = name.split(separator:" ")
        let short = String(words.first?.prefix(1) ?? "")+"."+String(words.last ?? "")
        let value = short+" "+detail
        if playerLabel == nil {
            let row = panel(box(fieldTest == nil ? 274-scene.size.width/2:96,15,270,18),0,0)
            row.isUserInteractionEnabled = false
            let stat = text(value,box(1,1,253,17),8,white,row,.left)
            stat.layer.shadowOpacity = 1; stat.layer.shadowColor = rgba(Campus.team(teams[who]).color).cgColor
            stat.layer.shadowOffset = CGSize(width:1,height:1); stat.layer.shadowRadius = 0
            playerLabel = stat
            let badge = UIImageView(frame:box(-16,4,11,11))
            badge.layer.magnificationFilter = .nearest
            badge.layer.minificationFilter = .nearest
            badge.tag = 201; row.addSubview(badge)
        }
        let badge = playerLabel?.superview?.viewWithTag(201) as? UIImageView
        badge?.image = RosterArt.mood(mood)
        playerLabel?.text = value
    }

    private func takeTimeout(_ team: Int) {
        guard !stopAtWhistle, !scene.replaying, match.callTimeout(team) else { return }
        GameDiagnostics.shared.event("TIMEOUT","team=\(team) tick=\(scene.result.ticks) elapsed=\(scene.elapsed) \(match.diagnosticState)")
        stopAtWhistle = true
        clockButton?.removeFromSuperview(); clockButton = nil
        board.viewWithTag(840+10*team+match.timeouts[team])?.alpha = 0.24
        Audio.shared.cue("timeout",0.65)
        Audio.shared.college.timeout(team,match:match)
        scene.timeoutCallout()
    }

    private func clockControl() {
        let side = defensive ? 1-match.side:match.side
        guard fieldTest == nil, !drill, !stopAtWhistle, clockButton == nil, humans[side], !match.ot,
              match.stage == .scrimmage, !scene.result.returning, scene.result.interceptor == nil,
              match.timeouts[side] > 0, match.clock > scene.elapsed else { return }
        let b = UIButton(frame:box(leftward ? 384-clockInset:clockInset,48,96,32))
        // Touch down matches the reference and wins the race with the whistle.
        b.addAction(UIAction { [weak self,weak b] _ in
            guard let self, let b, self.clockButton === b, b.superview != nil else { return }
            self.takeTimeout(side)
        },for:[.touchDown,.touchUpInside])
        board.addSubview(b)
        let clocks = match.duration <= 120 ? ClockArt.two:ClockArt.three
        photo(clocks[min(match.timeouts[side],clocks.count)-1],b.bounds,b)
        photo(MessageArt.stop,box(12.5,2,71,8),b)
        b.accessibilityLabel = "Stop Clock"
        b.accessibilityValue = String(match.timeouts[side])
        clockButton = b
        GameDiagnostics.shared.event("CLOCK","showStop team=\(side) tick=\(scene.result.ticks) left=\(match.clock-scene.elapsed)")
    }
    private var clockInset: CGFloat {
        let inset = max(view.safeAreaInsets.left,view.safeAreaInsets.right)/max(0.01,board.transform.a)
        return 240-scene.size.width/2+max(32,inset)
    }

    private func countScore(from old: [Int]) {
        for i in 0...1 where match.score[i] > old[i] {
            guard let label = board.viewWithTag(830+i) as? UILabel else { continue }
            let points = match.score[i]-old[i]
            label.text = String(old[i])
            for n in 1...points {
                DispatchQueue.main.asyncAfter(deadline:.now()+Double(n)*0.11) { [weak label] in
                    label?.text = String(old[i]+n)
                }
            }
        }
    }

    func scoreBug(commentary: Bool = false) {
        if !drill { scene.illuminate(quarter:match.quarter,seconds:match.clock,duration:match.duration) }
        board.viewWithTag(820)?.removeFromSuperview()
        if !drill && NFL.ids.contains(teams[0]) { nflScore(commentary:commentary); return }
        if match.broadcast == .cw { compactScore(); return }
        if match.broadcast == .espn { espnScore(commentary:commentary); return }
        // FOX, NBC and CBS use ABC until their artwork is available.
        let strip = panel(box(129,243.29,222,26.71),0,0)
        strip.tag = 820; strip.isUserInteractionEnabled = false
        let base = panel(box(0,0,640,77),0,0,strip)
        base.transform = CGAffineTransform(scaleX:222.0/640,y:222.0/640)
        base.center = CGPoint(x:111,y:13.355)
        let colors = teams.map { Campus.team($0).color }
        let art = ArtworkCache.plates.image("abc:\(match.side):\(colors[0]):\(colors[1])") {
            let format = UIGraphicsImageRendererFormat(); format.scale = 1
            return UIGraphicsImageRenderer(size:base.bounds.size,format:format).image { ctx in
                ctx.cgContext.interpolationQuality = .none
                let rect = base.bounds
                FieldArt.graphic("abcbacking").draw(in:rect)
                for i in 0...1 {
                    let shade = rgba(colors[i])
                    FieldArt.graphic(i == 0 ? "abcaway":"abchome").withTintColor(shade,renderingMode:.alwaysOriginal).draw(in:rect)
                }
                FieldArt.graphic("abcoverlay").draw(in:rect,blendMode:.multiply,alpha:1)
                FieldArt.graphic(match.side == 0 ? "abcawayarrow":"abchomearrow").draw(in:rect)
            }
        }
        photo(art,base.bounds,base)
        @discardableResult func label(_ title: String,_ r: CGRect,_ size: CGFloat,_ align: NSTextAlignment = .center) -> UILabel {
            let l = text(title,r,size,white,base,align)
            l.font = UIFont(name:size > 30 ? "ByteBounce":"PixelPurl",size:size) ?? pixel(size)
            return l
        }
        for i in 0...1 {
            let team = Campus.team(teams[i])
            label(team.name,box(i==0 ? 13:450,3,178,24),21,i==0 ? .left:.right)
            logo(team.id,box(i==0 ? 7:573,29,62,43),base)
            label(String(match.score[i]),box(i==0 ? 178:384,8,78,61),70).tag = 830+i
            for j in 0..<3 {
                panel(box(i==0 ? 154:466,CGFloat(39+9*j),19,4),white,j < match.timeouts[i] ? 1:0.22,base).tag = 840+10*i+j
            }
        }
        if match.stage == .scrimmage || match.stage == .final {
            if !scene.replaying { label(match.down,box(269,2,105,24),19) }
        }
        scoreLabel = label(match.time,box(269,25,105,24),21)
        label(match.period,box(269,44,105,24),20)
    }
    @discardableResult func pitchButton(_ caption: String,_ r: CGRect,_ action: @escaping ()->Void) -> UIButton {
        let b = UIButton(frame:r)
        b.backgroundColor = UIColor.black.withAlphaComponent(0.84)
        b.layer.borderColor = UIColor.black.cgColor; b.layer.borderWidth = 1.8; b.layer.cornerRadius = 3
        b.accessibilityLabel = caption
        b.addAction(UIAction { _ in Audio.shared.cue("click",0.18); action() },for:.touchUpInside)
        board.addSubview(b)
        text(caption,b.bounds.insetBy(dx:3,dy:1),8,white,b)
        return b
    }
    func banner(_ caption: String,_ color: Int = 0) {
        let label = FieldType.label(caption,shadow:true)
        let w = min(CGFloat(440),label.bounds.width+16)
        let banner = UIImageView(image:Commentary.plate(rgba(color)))
        banner.frame = box(240-w/2,127,w,17.6)
        banner.layer.magnificationFilter = .nearest; banner.layer.minificationFilter = .nearest
        board.addSubview(banner)
        if label.bounds.width > w-16 { label.frame.size.width = w-16 }
        label.center = CGPoint(x:w/2,y:8)
        banner.addSubview(label)
    }
    @discardableResult
    func pauseControl(resume: Bool = false, action: (() -> Void)? = nil) -> UIButton {
        // 12 px art, 22 px radius around the center at GUI x = mid + 50.
        let b = UIButton(frame:box(268,0,44,31))
        b.accessibilityLabel = resume ? "Resume":"Pause"
        b.addAction(UIAction { [weak self,weak b] _ in
            guard let self, let b, b.superview === self.board else { return }
            if let action { action() }
            else { self.pausePage() }
        },for:resume ? .touchUpInside:[.touchDown,.touchUpInside])
        photo(FieldArt.graphic("pause",resume ? 1:0),box(16,2,12,12),b)
        board.addSubview(b)
        return b
    }
    func liveHUD() {
        screen(navy,field:true); playing = true
        pitch.isUserInteractionEnabled = true
        pitch.preferredFramesPerSecond = 60
        scene.cameraZoom = prefs.cameraZoom == true
        scene.timeScale = prefs.slow ? 0.73:1
        if fieldTest == nil { pauseControl() }
        if drill { return }
        followCrowd()
        scoreBug()
        if !scene.result.returning { playerRibbon() }
        if scene.preSnap {
            if defensive {
                coverageBar(false)
            } else {
                if calls>0 {
                    let b = pitchButton("",box(leftward ? 384-clockInset:clockInset,48,96,32)) {
                        guard self.scene.preSnap && self.calls>0 else { return }
                        self.calls -= 1
                        self.concept = Playbook.choose(down:self.match.downs,need:self.match.distance,yard:self.match.ball,avoiding:self.concept)
                        Audio.shared.cue("audible")
                        Audio.shared.college.offensiveChange()
                        self.snap(change:false)
                    }
                    b.accessibilityLabel = "Change Play"
                    kickArt(b,"Change Play","audible",calls-1)
                    phaseButton = b
                }
            }
        } else if scene.result.interceptor != nil { turnoverControls(scene.result) }
        else if defensive { switchControl() }
        fieldControls()
        timer = Timer.scheduledTimer(withTimeInterval:0.045,repeats:true) { [weak self] _ in self?.watchPlay() }
    }
    private var defensiveInset: CGFloat {
        let edge = max(view.safeAreaInsets.left,view.safeAreaInsets.right)
        let w = scene.size.width
        let inset = edge*w/max(1,view.bounds.width)
        return 240-w/2+max(24,8+inset).rounded()
    }
    func coverageBar(_ open: Bool) {
        phaseButton?.removeFromSuperview()
        let labels = ["COVER 0","COVER 1","COVER 2","COVER 3","PREVENT"]
        let looks = [-1,0,2,3]
        let shown = disguise == 0 ? "BLITZ":"COVER "+String(disguise)
        if !open {
            let look = disguise == 0 ? "BLITZ":"C"+String(disguise)
            let title = disguise < 0 ? "CALL\n"+labels[coverage]:labels[coverage]+"\nSHOW "+look
            phaseButton = key(title,box(defensiveInset,186,100,30)) { self.coverageBar(true) }
            return
        }
        // Reserve 120 GUI units at right for Skip Time. Center the seven
        // whole-width cells in the remaining space (defense-coverage.js).
        let gap: CGFloat = 4
        let left = defensiveInset-240+scene.size.width/2
        let available = scene.size.width-120-left
        let width = min(74,floor((available-6*gap)/7))
        let total = 7*width+6*gap
        let x = defensiveInset+((available-total)/2).rounded()
        let bar = panel(box(x,186,total,30),0,0)
        phaseButton = bar
        let choices = labels + [disguise < 0 ? "NO\nDISGUISE":"SHOW\n"+shown,"CLOSE"]
        for i in choices.indices {
            let active = i == coverage || (i == 5 && disguise >= 0)
            let button = key("",box(CGFloat(i)*(width+gap),0,width,30),active ? 0xffd700:navy,8,bar) {
                guard self.scene.preSnap else { return }
                if i == 6 { self.coverageBar(false); return }
                if i == 5 {
                    let selected = looks.firstIndex(of:self.disguise) ?? 0
                    self.disguise = looks[(selected+1)%looks.count]
                } else { self.coverage = i }
                Audio.shared.cue("audible")
                self.snap(change:false)
                if i == 5 { self.coverageBar(true) }
            }
            let lines = choices[i].components(separatedBy:"\n")
            button.accessibilityLabel = lines.joined(separator:" ")
            for (line,title) in lines.enumerated() {
                let y: CGFloat = lines.count == 1 ? 8:CGFloat(2+line*12)
                text(title,box(3,y,width-6,14),8,active ? ink:white,button)
            }
        }
    }
    func switchControl() {
        let button = key("SWITCH",box(defensiveInset,186,84,30)) {}
        // A second finger can switch while the first is still steering.
        button.addAction(UIAction { [weak self] _ in
            self?.scene.switchPlayer(); self?.playerRibbon()
        },for:.touchDown)
        snapBar = button
    }
    private func showInterception(_ p: PassingDrill) {
        let banner = board.viewWithTag(803)
        if p.ticks-p.caughtAt < 36 {
            if banner == nil { resultStrip("INTERCEPTION!",color:0xff0000,flash:true).tag = 803 }
        } else { banner?.removeFromSuperview() }
    }
    private func turnoverControls(_ p: PassingDrill) {
        showInterception(p)
        clockButton?.removeFromSuperview()
        stopAtWhistle = false
        phaseButton?.removeFromSuperview(); phaseButton = nil
        if defensive {
            snapBar?.removeFromSuperview(); snapBar = nil
        } else if snapBar == nil {
            switchControl()
        }
        if lastCarrier != -2 { playerRibbon(); lastCarrier = -2 }
    }
    func watchPlay() {
        if scene.replaying { return }
        let play = scene.result
        // The end-zone gesture is available until the runner crosses the
        // goal line. Only the whistle displays a touchback result.
        if play.interceptor == nil && (!play.returning || play.carrier != nil)
            && !scene.preSnap && (playerLabel == nil || play.carrier != lastCarrier) {
            playerRibbon(); lastCarrier = play.carrier
        }
        // Also restore the live control after resuming from pause. A
        // handoff or completion has a holder, an airborne pass does not.
        if play.phase == .running && play.carrier != nil && !scene.endPlay {
            clockControl()
        }
        if !passed && play.flight != nil {
            passed = true
            Audio.shared.cue("throw")
            Audio.shared.college.pass(play)
        }
        if !scene.preSnap && !play.returning && phaseButton != nil {
            snapBar?.removeFromSuperview(); phaseButton?.removeFromSuperview()
            phaseButton = nil; snapBar = nil
            if defensive { switchControl() }
        }
        if play.interceptor != nil { turnoverControls(play) }
        if !match.ot && !match.tryPlay {
            let t = max(0,match.clock-scene.elapsed)
            if t == 0 { clockButton?.removeFromSuperview() }
            showClock(t)
        }
        if scene.endPlay {
            timer?.invalidate(); timer = nil
            if prefs.vibration { UIImpactFeedbackGenerator(style:.light).impactOccurred() }
            if play.result == .sack {
                // A mutating optional chain on match.pulse holds write access
                // to the whole match. Reading match.side inside it traps.
                let away = match.side != stadiumID
                GameDiagnostics.shared.event("SACK","away=\(away) \(play.diagnosticState)")
                GameDiagnostics.shared.flush()
                if var pulse = match.pulse {
                    pulse.sack(away:away)
                    match.pulse = pulse
                    presentPulse(pulse)
                }
            }
            Audio.shared.college.finish(play,match:match,teams:teams)
            if play.result == .touchdown || play.pickSix { Audio.shared.cue("audience_fg",0.62) }
            else if play.result == .breakup || play.result == .miss { Audio.shared.cue("audience_dis",0.32) }
            else if play.tackler != nil || play.result == .sack || play.returnTackler != nil { Audio.shared.impact(big:play.result == .sack) }
            postPlay()
        }
    }
    func postPlay(held: Double = 0) {
        screen(navy,field:true); pitch.isUserInteractionEnabled = false
        followCrowd()
        let p = scene.result, side = match.side
        if let test = fieldTest {
            whistleMessage(p)
            if !p.tookKnee && (p.result == .keeper || p.result == .complete) { resultStrip(String(p.gained)+" YD") }
            scoreBug()
            continueArea { self.runFieldTest(test) }
            fieldControls()
            return
        }
        let running = match.canStopClock(after:p)
        if !humans[side] && match.wantsTimeout(after:p) { takeTimeout(side) }
        let whistle = max(0,match.clock-p.clockSeconds)
        let start = CACurrentMediaTime()-held
        let duration = p.whistleDuration
        GameDiagnostics.shared.event("WHISTLE","clock=\(whistle) running=\(running) duration=\(duration) held=\(held) \(p.diagnosticState)")
        var taken = 0
        var resolved = false
        let updateClock: () -> Void = { [weak self] in
            guard let self, !self.match.ot && !self.match.tryPlay else { return }
            let elapsed = CACurrentMediaTime()-start
            if running && !self.scene.replaying {
                taken = self.stopAtWhistle ? 0:Match.runoff(at:elapsed)
            }
            let seconds = max(0,whistle-taken)
            self.showClock(seconds)
            if seconds == 0 { self.clockButton?.removeFromSuperview() }
        }
        let finish: () -> Void = { [weak self] in
            guard let self, !resolved else { return }
            resolved = true
            updateClock()
            self.timer?.invalidate(); self.timer = nil
            if self.scene.replaying { self.scene.stopReplay() }
            let quarter = self.match.quarter
            let before = self.match.score, wasTry = self.match.tryPlay
            let previous = self.match
            self.match.resolve(p,cpuOffense:!self.humans[side],runoffSeconds:taken,timeoutCalled:self.stopAtWhistle)
            Audio.shared.college.resolved(previous,self.match,play:p)
            self.reactToPlay(previous)
            GameDiagnostics.shared.event("RESOLVE","from=\(previous.stage.rawValue) sideBefore=\(side) runoff=\(taken) " +
                "timeout=\(self.stopAtWhistle) heldMs=\(Int((CACurrentMediaTime()-start)*1000)) \(self.match.diagnosticState)")
            if wasTry && self.match.stage == .receive && self.match.quarter == quarter {
                self.calls = 3
                if self.linked { self.save(self.match) }
                self.startKickoff(afterTry:true)
            } else {
                self.possession(side,quarter)
            }
            self.countScore(from:before)
        }
        whistleMessage(p)
        if !p.returning { playerRibbon() }
        if defensive && p.interceptor == nil {
            let b = key("SWITCH",box(defensiveInset,186,84,30)) {}
            b.isUserInteractionEnabled = false
        }
        if running && p.carrier != nil { clockControl() }
        pauseControl { [weak self] in
            guard let self, !resolved else { return }
            let seconds = CACurrentMediaTime()-start
            self.resumeMessage = { [weak self] in
                self?.scene.resumeGame()
                self?.postPlay(held:seconds)
            }
            self.pausePage()
        }
        continueArea(finish); scoreBug(); updateClock()
        timer = Timer.scheduledTimer(withTimeInterval:1.0/30,repeats:true) { [weak self] timer in
            guard let self, !resolved else { timer.invalidate(); return }
            updateClock()
            if CACurrentMediaTime()-start >= 100.0/60 { self.board.viewWithTag(804)?.removeFromSuperview() }
            if p.result == .pick && !p.pickTouchback && !p.pickSix {
                let age = Double(p.ticks-p.caughtAt)/60+CACurrentMediaTime()-start
                if age >= 0.6 { self.board.viewWithTag(803)?.removeFromSuperview() }
            }
            guard CACurrentMediaTime()-start >= duration else { return }
            timer.invalidate()
            guard self.prefs.shouldReplay(p) else { finish(); return }
            Audio.shared.silencePulse()
            self.scene.replay()
            guard self.scene.replaying else { finish(); return }
            self.screen(navy,field:true)
            let width = max(480,self.scene.size.width)
            let lines = ReplayLines(frame:box(240-width/2,0,width,270))
            lines.isOpaque = false; lines.backgroundColor = .clear; lines.isUserInteractionEnabled = false
            self.board.addSubview(lines)
            let badge = self.text("R",box(433,6,39,32),28)
            badge.layer.shadowOpacity = 1; badge.layer.shadowRadius = 0
            badge.layer.shadowOffset = CGSize(width:2,height:2); badge.layer.shadowColor = UIColor.black.cgColor
            self.continueArea(finish); self.scoreBug(); updateClock()
            self.timer = Timer.scheduledTimer(withTimeInterval:0.04,repeats:true) { [weak self] _ in
                if self?.scene.replaying == false { finish() }
            }
        }
    }
    private func resumePausedGame() {
        GameDiagnostics.shared.event("RESUME","message=\(resumeMessage != nil) tick=\(scene.result.ticks)")
        if let next = resumeMessage {
            resumeMessage = nil
            next()
        } else {
            scene.resumeGame()
            liveHUD()
        }
    }

    func pausePage() {
        if fieldTest != nil { fieldTests(); return }
        GameDiagnostics.shared.event("PAUSE","playing=\(playing) replay=\(scene.replaying) tick=\(scene.result.ticks) \(match.diagnosticState)")
        scene.pauseGame()
        screen(navy,field:true)
        pitch.isPaused = true
        pitch.isUserInteractionEnabled = false
        Audio.shared.stadium(false)
        board.passThrough = false

        // pause.js lays out the five rows relative to y=30, compressing
        // only the part below the heading to clear the home indicator.
        let scale = max(0.01,board.transform.a)
        let bottom = max(0,view.safeAreaInsets.bottom/scale-(scene.size.height-270)/2)
        let fit = min(1,(270-8-bottom-30)/236)
        let frame = Tile(frame:box(150,30,180,236*fit))
        frame.fill = navy; frame.isOpaque = false
        frame.isUserInteractionEnabled = false
        board.addSubview(frame)
        let heading = UIButton(frame:box(152,32,176,25))
        heading.accessibilityLabel = "Game paused. Match options"
        heading.addAction(UIAction { [weak self] _ in self?.matchOptions() },for:.touchUpInside)
        board.addSubview(heading)
        text("GAME PAUSED",box(0,5,176,16),8,white,heading)
        let x = max(240-scene.size.width/2+12,240-scene.size.width/2+view.safeAreaInsets.left/scale+2)
        key(drill ? "PRACTICE":(linked ? "SAVE AND EXIT":"QUIT GAME"),box(x,30,88,32),navy) {
            if self.drill { self.practice(); return }
            self.matchOptions()
        }
        let labels = [["CAM ZOOM"],["REPLAYS"],["CONTROLLER","THROWING"],
                      ["CONTROLLER","AUTO RUN"],["CONTROLLER","GUIDES"]]
        let values = [prefs.cameraZoom == true ? "ON":"OFF",prefs.replayTitle,"NORMAL","ON","ON"]
        for row in labels.indices {
            let y = 30+CGFloat(30+40*row)*fit
            for (line,label) in labels[row].enumerated() {
                let dy: CGFloat = labels[row].count == 1 ? -1:(line == 0 ? -8:6)
                text(label,box(153,y+8+dy,84,16),8,white,nil,.right)
            }
            let b = key(values[row],box(246,y,72,32),row < 2 ? navy:0x221f23) {
                if row == 0 { self.prefs.cameraZoom = !(self.prefs.cameraZoom ?? false) }
                else if row == 1 { self.prefs.cycleReplay() }
                else { return }
                self.savePrefs()
                self.pausePage()
            }
            b.accessibilityLabel = labels[row].joined(separator:" ")
            b.accessibilityValue = values[row].replacingOccurrences(of:"\n",with:" ")
            if row >= 2 {
                b.isEnabled = false; b.rim = 0x3b393e; b.layer.shadowOpacity = 0
            }
        }
        pauseControl(resume:true) { [weak self] in self?.resumePausedGame() }
    }

    private func matchOptions() {
        screen()
        header("GAME PAUSED") { self.pausePage() }
        key("RESUME",box(146,61,188,30),sand) { self.resumePausedGame() }
        if drill { key("PRACTICE",box(146,115,188,30)) { self.practice() }; return }
        key("BOX SCORE",box(35,111,194,29)) { self.boxScore(false) }
        key("SIM TO END",box(251,111,194,29)) {
            self.resumeMessage = nil; self.simulateAll()
        }
        key("CONTROLS",box(35,155,194,29)) { self.guide(0) { self.pausePage() } }
        key(linked ? "SAVE AND EXIT":"EXIT GAME",box(251,155,194,29)) {
            self.resumeMessage = nil
            if self.linked { self.save(self.match); self.home() } else { self.exhibition() }
        }
        let i = defensive ? 1-match.side:match.side
        if resumeMessage == nil && scene.preSnap && match.timeouts[i]>0 {
            key("CALL TIMEOUT   \(match.timeouts[i])",box(115,205,250,29),blue) {
                self.match.timeouts[i] -= 1; self.calls = 3; self.snap()
            }
        }
    }
    private func windPanel(kicking: Bool) {
        guard let breeze = match.wind, breeze.speed > 0 else { return }
        let w = max(scene.size.width,480)
        let x = (kicking == leftward) ? 240+w/2-72:240-w/2+24
        let card = panel(box(x,16,48,64),0)
        card.isUserInteractionEnabled = false
        let arrow = UIImageView(image:FieldArt.graphic("wind"))
        arrow.frame = box(7.5,8,33,31.5)
        arrow.layer.magnificationFilter = .nearest
        arrow.transform = CGAffineTransform(rotationAngle:-CGFloat(breeze.direction)*CGFloat.pi/4)
        card.addSubview(arrow)
        text("Wind "+String(breeze.speed),box(1,47,46,14),8,white,card)
        snapBar = card
    }
    func kick(_ punt: Bool,cpu: Bool = false) {
        let team = DepthChart(rosters[match.side])
        let punter = punt && team.starterIndices[23] != nil
        let skills = team.starters[punter ? 23:22].traits
        var state = SpecialTeams(punt:punt,yard:match.ball,skill:skills[0],strength:skills[1],
                                 difficulty:prefs.difficulty,cpu:cpu,hash:match.hashOffset ?? 0,
                                 fraction:match.spotFraction ?? 0,pat:!punt && match.stage == .conversion)
        state.assignKickers(team,DepthChart(rosters[1-match.side]))
        if punt {
            if cpu { state.awaitPunt(Campus.team(teams[match.side]).name) }
        }
        if !punt, let wind = match.wind { state.wind = wind; state.leftward = leftward }
        stagePage(state.line)
        Audio.shared.college.setKick(state,match:match,kicker:team.starters[punter ? 23:22])
        kickState = state
        GameDiagnostics.shared.event("KICK","start punt=\(punt) cpu=\(cpu) left=\(leftward) wind=\(state.wind.speed),\(state.wind.direction) \(match.diagnosticState)")
        if !cpu && !punt { windPanel(kicking:true) }
        if !cpu && !punt && fieldTest == nil {
            let pat = match.stage == .conversion
            let back = pitchButton("",box(leftward ? 8:376,68,96,32)) {
                guard self.kickState?.phase == .power else { return }
                self.kickState = nil
                if pat { self.match.stage = .two }
                self.snap()
            }
            kickArt(back,pat ? "2 Points":"Go For It")
            phaseButton = back
        }
        let layer = KickLayer(frame:view.bounds)
        layer.autoresizingMask = [.flexibleWidth,.flexibleHeight]
        layer.contentMode = .redraw
        layer.isOpaque = false; layer.backgroundColor = .clear
        layer.host = self; kickView = layer
        view.insertSubview(layer,belowSubview:board)
        scene.specialFrame(state)
        layer.setNeedsDisplay()
        meterStart = CACurrentMediaTime()
        timer = Timer.scheduledTimer(withTimeInterval:1/60.0,repeats:true) { [weak self] _ in self?.stepKick() }
    }
    private func stepKick() {
        guard var k = kickState, let layer = kickView else { return }
        if k.puntNotice != nil { meterStart = CACurrentMediaTime(); return }
        let now = CACurrentMediaTime()
        if now-meterStart > 0.2 {
            GameDiagnostics.shared.event("KICK","meterReset gapMs=\(GameDiagnostics.number((now-meterStart)*1000))")
            meterStart = now-1/60
        }
        let frames = Int((now-meterStart)*60)
        guard frames > 0 else { return }
        meterStart += Double(frames)/60
        if var p = match.pulse {
            let setup = k.phase == .power || k.phase == .direction || k.phase == .snap
            let goal = !k.punt && !match.tryPlay && setup
            p.tick(Double(frames)/60,away:match.side != stadiumID,down:match.downs,ready:k.phase == .power,
                   quarter:match.quarter,margin:match.score[1]-match.score[0],kicking:true,goal:goal)
            k.crowdStrength = goal ? p.strength:0
            match.pulse = p; presentPulse(p)
        }
        for _ in 0..<frames {
            let old = k.phase
            k.tick(scatter:Double.random(in:-1...1))
            if old != k.phase {
                GameDiagnostics.shared.event("KICK","tick=\(k.ticks) phase=\(k.phase) power=\(k.power) aim=\(k.aim) " +
                    "ball=\(k.ball.debugPair) pressure=\(k.crowdStrength) result=\(k.outcome.map { String(describing:$0) } ?? "-")")
            }
            if old == .snap && k.phase == .flight {
                Audio.shared.college.kickContact(k.punt,down:match.downs)
            }
            if old == .flight && k.phase == .returning {
                Audio.shared.college.puntReturn(spot:Int(((2300-k.landing.x)/20).rounded()))
            }
        }
        kickState = k; scene.specialFrame(k,updatingPower:true)
        layer.refresh(k)
        if !match.tryPlay && !match.ot && k.liveTicks > 0 {
            let seconds = max(0,match.clock-(k.punt ? k.liveTicks/60:min(4,k.liveTicks/60)))
            showClock(seconds)
        }
        if k.phase == .flight { snapBar?.removeFromSuperview(); snapBar = nil }
        if k.phase != .power { phaseButton?.removeFromSuperview(); phaseButton = nil }
        guard k.phase == .done else { return }
        timer?.invalidate(); timer = nil; layer.isUserInteractionEnabled = false
        Audio.shared.college.finishKick(k,match:match,teams:teams)
        if !k.punt { Audio.shared.cue(k.outcome == .good ? "audience_fg":"audience_dis",0.55) }
        let side = match.side, quarter = match.quarter
        if k.outcome != .tackled || fieldTest != nil { resultStrip(k.resultText) }
        if let test = fieldTest {
            continueArea { self.runFieldTest(test) }
            return
        }
        let finish: () -> Void = { [weak self] in
            guard let self, self.kickState != nil else { return }
            let previous = self.match
            self.match.resolveKick(k); self.kickState = nil
            Audio.shared.college.resolved(previous,self.match,kick:k)
            self.reactToPlay(previous,goal:!k.punt)
            GameDiagnostics.shared.event("RESOLVE","kick=true sideBefore=\(side) \(self.match.diagnosticState)")
            self.possession(side,quarter)
        }
        continueArea(finish)
        timer = Timer.scheduledTimer(withTimeInterval:100.0/60,repeats:false) { _ in finish() }
    }
    // obj_match_msg uses a full-width, 80% opaque strip at 3/4 height.
    // Its optional scorer line extends the bottom by another 15 points.
    @discardableResult
    func resultStrip(_ message: String, color: Int = white, detail: String = "", flash: Bool = false) -> UIView {
        let width = max(480,scene.size.width)
        let band = panel(box(240-width/2,182.5,width,detail.isEmpty ? 40:55),0,0.8)
        band.isUserInteractionEnabled = false
        band.tag = 804
        let switching = (defensive && scene.result.interceptor == nil) || scene.result.chaser != nil
        let limit = switching ? 2*(240-defensiveInset-88):width-24
        let title = MessageArt.title(message,color:rgba(color),maxWidth:max(200,limit))
        title.center = CGPoint(x:width/2,y:20)
        band.addSubview(title)
        title.layer.shadowColor = UIColor.black.cgColor
        title.layer.shadowOpacity = 0.6; title.layer.shadowRadius = 0
        title.layer.shadowOffset = CGSize(width:-1,height:1)
        if flash && !UIAccessibility.isReduceMotionEnabled {
            // Reference opacity follows (sin(milliseconds / 80) + 1) / 2.
            let wave = CAKeyframeAnimation(keyPath:"opacity")
            let pulse: [Double] = (0...30).map { index in
                let angle = Double(index)*Double.pi/15
                return (1+cos(angle))/2
            }
            wave.values = pulse
            wave.duration = 2*Double.pi*0.08
            wave.repeatCount = .infinity
            title.layer.add(wave,forKey:"pulse")
        }
        if !detail.isEmpty {
            let subtitle = text(detail,box(width/2-170,38,340,14),8,white,band)
            subtitle.shadowColor = .black; subtitle.shadowOffset = CGSize(width:-1,height:1)
        }
        return band
    }
    private func whistleMessage(_ play: PassingDrill) {
        if play.pickSix || play.result == .touchdown {
            let name: String
            if let k = play.interceptor {
                name = DepthChart(rosters[1-match.side]).coverage[k].name
            } else if let k = play.carrier, k >= 0 {
                name = eligible(rosters[match.side])[k].name
            } else { name = DepthChart(rosters[match.side]).starters[0].name }
            let yards = play.pickSix ? play.pickYards:(play.returning ? play.returnYards:play.gained)
            let parts = name.uppercased().split(separator:" ")
            let scorer = parts.count > 1 ? String(parts[0].prefix(1))+"."+parts.dropFirst().joined(separator:" "):name.uppercased()
            let detail = match.tryPlay ? scorer:scorer+" "+String(yards)+" YDS"
            resultStrip(match.tryPlay ? "SCORED!!!":"TOUCHDOWN!!!",color:0xffff00,detail:detail,flash:true)
            return
        }
        if play.returnSafety || ((play.carrier != nil || play.result == .sack) && play.result != .touchback && play.ballSpot.x <= 300) {
            resultStrip("SAFETY!",color:0xff0000,flash:true)
            return
        }
        if play.outOfBounds { resultStrip("OUT OF BOUNDS"); return }
        switch play.result {
        case .keeper where play.tookKnee: resultStrip("QB KNEEL")
        case .miss, .breakup:
            let message = resultStrip("INCOMPLETE")
            // Keep the rebound visible near the bottom sideline, including
            // normal games with the camera at its widest setting.
            if play.ballSpot.y < 205 { message.frame.origin.y = 58 }
        case .out, .kickOut: resultStrip("OUT OF BOUNDS")
        case .sack: resultStrip("SACKED!",color:0xff0000,flash:true)
        case .pick:
            if play.pickTouchback { resultStrip("INTERCEPTION!",color:0xff0000,detail:"TOUCHBACK",flash:true) }
            else if play.ticks-play.caughtAt < 36 { showInterception(play) }
        case .touchback: resultStrip("TOUCHBACK")
        case .fumble: resultStrip("FUMBLE!",color:0xff0000,flash:true)
        case .recovered: resultStrip("RECOVERED")
        default: break // A tackle leaves the field and the get-up animation unobscured.
        }
    }
    func finalScore() {
        GameDiagnostics.shared.event("FINAL",match.diagnosticState)
        if linked { save(match) }
        boxScore(true)
        Audio.shared.college.final(match)
    }
    func boxScore(_ final: Bool) {
        screen()
        text(final ? "FINAL":"BOX SCORE",box(10,6,460,25),15,gold)
        let categories = ["PASS YDS","COMP / ATT","RUSH YDS","FIRST DOWNS","INT","SACKS"]
        for i in 0...1 {
            let x: CGFloat = i==0 ? 17:293
            let s = match.stats[i]
            logo(teams[i],box(x+5,35,39,38))
            text(Campus.team(teams[i]).name.uppercased(),box(x+48,33,124,18),9)
            text(String(match.score[i]),box(x+49,53,120,22),15,gold)
            let values = [String(s.yards),"\(s.completions) / \(s.attempts)",String(s.rush),String(s.firstDowns),String(s.picks),String(s.sacks)]
            for j in values.indices {
                let y = 84+CGFloat(j)*22
                if i==0 { text(categories[j],box(165,y,150,18),8,dim) }
                text(values[j],box(x,y,166,18),9)
            }
        }
        key("PLAY LOG",box(60,230,153,30)) { self.playLog(final) }
        key(final ? "CONTINUE":"BACK",box(254,230,161,30),sand) {
            if !final { self.pausePage(); return }
            if self.linked {
                self.program.finish(self.match)
                self.save(); self.hub()
            } else { self.exhibition() }
        }
    }
    func playLog(_ final: Bool) {
        screen(); header("PLAY LOG") { self.boxScore(final) }
        let list = scroll(box(17,37,446,184),match.log.count)
        for (i,l) in match.log.enumerated() { text(l,box(0,CGFloat(i)*26,440,24),9,i%2==0 ? white:dim,list) }
    }
}

#if DEBUG
extension Desk {
    // Runs on a fresh simulator only. It never touches user slots.
    func smoke() {
        #if targetEnvironment(simulator)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.8) {
            guard UIFont(name:"PixelOperator8-Bold",size:8) != nil else { fatalError("Pixel font missing") }
            let root = FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0]
            func grab(_ name: String) {
                if self.inGame && !self.pitch.isPaused {
                    precondition(self.scoreLabel?.window != nil, "Missing score strip on "+name)
                    precondition(self.pitch.bounds.size == self.view.bounds.size, "Clipped pitch")
                } else {
                    precondition(self.board.subviews.count > 3 || (self.menuCanvas != nil && !self.board.subviews.isEmpty), "Missing menu elements on "+name)
                }
                self.view.layoutIfNeeded()
                let size = self.view.bounds.size
                let format = UIGraphicsImageRendererFormat()
                format.scale = 1
                let img = UIGraphicsImageRenderer(size:size,format:format).image { _ in
                    self.view.drawHierarchy(in:self.view.bounds,afterScreenUpdates:true)
                }
                // A PNG of a black pitch can still be large enough because the
                // score strip and seats draw separately. Sample the actual view.
                if name == "53-tallahassee" || name == "54-gainesville" {
                    let flags = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
                    let sample = CGContext(data:nil,width:128,height:64,bitsPerComponent:8,bytesPerRow:512,
                                           space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:flags)!
                    sample.interpolationQuality = .none
                    sample.draw(img.cgImage!,in:box(0,0,128,64))
                    let p = sample.data!.assumingMemoryBound(to:UInt8.self)
                    var grass = 0, paint = 0
                    for y in 18..<53 {
                        for x in 0..<128 {
                            let i = 512*y + 4*x
                            let r = Int(p[i]), g = Int(p[i+1]), b = Int(p[i+2])
                            if g > 65 && g > r+10 && g > b+10 { grass += 1 }
                            if min(r,g,b) > 140 { paint += 1 }
                        }
                    }
                    precondition(grass > 1280 && paint > 50,"Missing turf or field markings on "+name)
                }
                let bytes = img.pngData()!
                precondition(bytes.count > 2400)
                try! bytes.write(to:root.appendingPathComponent(name+".png"))
            }
            func tap(_ label: String) {
                let b = self.board.subviews.compactMap { $0 as? UIButton }.first { $0.accessibilityLabel == label }
                precondition(b?.isEnabled == true,"Missing "+label)
                b?.sendActions(for:.touchUpInside)
            }
            precondition(Bundle.main.object(forInfoDictionaryKey:"CFBundleDisplayName") as? String == "Heisman 27")
            precondition(Bundle.main.object(forInfoDictionaryKey:"CFBundleIcons") != nil)
            for width in [68,156,213] {
                let f = UIGraphicsImageRendererFormat()
                f.scale = 1
                let image = UIGraphicsImageRenderer(size:CGSize(width:CGFloat(width),height:18),format:f).image { c in
                    c.cgContext.interpolationQuality = .none
                    Commentary.plate(.black).draw(in:box(0,0,CGFloat(width),18))
                }
                let flags = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
                var pixels = [UInt8](repeating:0,count:width*18*4)
                pixels.withUnsafeMutableBytes { bytes in
                    let ctx = CGContext(data:bytes.baseAddress,width:width,height:18,bitsPerComponent:8,bytesPerRow:4*width,
                                        space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:flags)!
                    ctx.draw(image.cgImage!,in:box(0,0,CGFloat(width),18))
                }
                for y in 0..<18 {
                    for x in 0..<width {
                        let u = min(x,width-1-x), v = min(y,17-y)
                        let expected = u+v < 2 ? 0 : (min(u,v) < 2 || u+v == 4 ? 255:220)
                        precondition(abs(Int(pixels[(y*width+x)*4+3])-expected) <= 1, "Commentary cap or tint mismatch")
                    }
                }
            }
            func captureMenu(_ name: String) {
                guard let canvas = self.menuCanvas else { fatalError("Expected a menu") }
                self.view.layoutIfNeeded()
                let scale = canvas.layout.scale(self.view.bounds.size)
                precondition(abs(self.board.transform.a-scale) < 0.001)
                let size = CGSize(width:2048,height:946)
                let f = UIGraphicsImageRendererFormat()
                f.scale = 1
                f.opaque = true
                let png = UIGraphicsImageRenderer(size:size,format:f).pngData { context in
                    canvas.render(in:context.cgContext,size:size)
                }
                try! png.write(to:root.appendingPathComponent(name+".png"))
            }
            func checkMenuButton(_ name: String,_ expected: CGRect,_ enabled: Bool) {
                let controls = self.board.subviews.compactMap { $0 as? MenuButton }
                guard let b = controls.first(where: { $0.accessibilityLabel == name }) else { fatalError(name) }
                precondition(b.frame == expected && b.isEnabled == enabled,name)
                if enabled {
                    precondition(self.board.hitTest(CGPoint(x:expected.midX,y:expected.midY),with:nil) === b,name)
                    self.menuCanvas?.checkPress(b)
                } else {
                    precondition(b.allControlEvents.isEmpty,name)
                }
            }
            precondition(MenuInk.pair?.cgImage?.width == 177)
            let sound = Audio.shared.college
            precondition(sound.scene == .title)
            sound.checkBundle()
            precondition(self.matchAudio(sim:false) == .exhibition && self.matchAudio(sim:true) == .other)
            self.linked = true
            precondition(self.matchAudio(sim:false) == .other)
            self.linked = false
            self.exhibitionLeague = .nfl
            precondition(self.matchAudio(sim:false) == .nfl && self.matchAudio(sim:true) == .other)
            self.linked = true
            precondition(self.matchAudio(sim:false) == .other)
            self.linked = false
            self.exhibitionLeague = .highSchool
            precondition(self.matchAudio(sim:false) == .other)
            self.exhibitionLeague = .college
            grab("01-title"); tap("Tap to start"); grab("02-home")
            precondition(sound.scene == .menu && !sound.live)
            captureMenu("130-home")
            checkMenuButton("ONLINE",box(328,9,70,22),false)
            checkMenuButton("Online head to head unavailable",box(250,140,104,84),false)
            checkMenuButton("Mascot Mashup unavailable",box(362,140,104,84),false)
            checkMenuButton("Play Exhibition",box(362,48,104,84),true)
            checkMenuButton("SLOT 1 ▸ SWITCH",box(44,190,166,26),true)
            tap("CREDITS")
            precondition(self.menuCanvas?.accessibilityLabel == "Credits, John Jailbreak")
            captureMenu("140-credits-frame")
            tap("arrow.left")
            precondition(self.activeTab == 0)
            tap("SLOT 1 ▸ SWITCH"); grab("131-slots"); tap("arrow.left")
            tap("PLAY"); grab("132-play-phone"); captureMenu("133-play")
            checkMenuButton("Mascot Mashup unavailable",box(244,162,222,62),false)
            checkMenuButton("PRACTICE",box(58,232,100,30),true)
            tap("PRACTICE"); grab("134-passing"); tap("arrow.left")
            tap("CREDITS"); grab("135-credits"); tap("arrow.left")
            precondition(self.activeTab == 1)
            tap("EXTRAS"); grab("69-extras"); captureMenu("136-extras")
            tap("HOW TO PLAY"); tap("NEXT"); tap("PREV"); tap("arrow.left")
            tap("SAVES & BACKUPS"); tap("CAREER"); grab("137-backups"); tap("arrow.left")
            checkMenuButton("Export Debug Log",box(14,140,222,84),true)
            let debug = self.board.subviews.first { $0.accessibilityLabel == "Export Debug Log" }!
            let press = debug.gestureRecognizers?.compactMap { $0 as? UILongPressGestureRecognizer }.first
            precondition(press?.minimumPressDuration == 0.55 && press?.cancelsTouchesInView == true)
            let slot = self.slots[0]
            self.slots[0] = Slot(program:Program(school:64,name:"Test"),match:nil)
            self.home(); grab("138-saved")
            tap("PLAY"); grab("139-saved-play")
            self.slots[0] = slot
            self.home(3)
            let savedTeams = self.teams, savedBall = self.match.ball
            self.openFieldTests()
            grab("141-builds-phone")
            captureMenu("142-builds")
            precondition(self.practiceSession == nil && self.teams == savedTeams)
            precondition(PracticeBuild.releases.flatMap { $0.drills } == FieldTest.allCases)
            checkMenuButton("BUILD 78.1",box(29,68,204,51),false)
            checkMenuButton("BUILD 75.1",box(247,68,204,51),true)
            checkMenuButton("BUILD 67.1",box(29,130,204,51),false)
            checkMenuButton("BUILD 62.1",box(247,130,204,51),false)
            checkMenuButton("BUILD 59.1",box(138,192,204,51),false)
            tap("arrow.left")
            checkMenuButton("Export Debug Log",box(14,140,222,84),true)
            self.openFieldTests()
            tap("BUILD 75.1")
            precondition(sound.scene == .other && self.matchAudio(sim:false) == .other)
            grab("110-practice")
            captureMenu("143-drills")
            let choices = self.board.subviews.compactMap { $0 as? UIButton }
            for (i,b) in choices.enumerated() {
                precondition(choices.prefix(i).allSatisfy { !$0.frame.intersects(b.frame) })
            }
            for test in FieldTest.allCases {
                tap(test.rawValue)
                precondition(self.fieldTest == test && self.inGame)
                if test == .quarter {
                    let edge = self.board.convert(CGPoint(x:3,y:100),from:self.view)
                    precondition(self.board.hitTest(edge,with:nil)?.accessibilityLabel == "Continue")
                    tap("Continue")
                } else {
                    tap("RETRY")
                    if test == .qb || test == .receive { precondition(self.scene.result.canKneel) }
                    if test == .pick { precondition(self.scene.result.interceptor != nil) }
                    tap("DRILLS")
                }
                precondition(self.fieldTest == nil && self.kickState == nil)
            }
            tap("arrow.left")
            precondition(self.practiceSession == nil && self.teams == savedTeams && self.match.ball == savedBall)
            checkMenuButton("BUILD 75.1",box(247,68,204,51),true)
            tap("arrow.left")
            tap("Export Debug Log"); grab("70-debug-log")
            let cancelled = try! self.prepareDebugLog(), cancelledFile = self.logFile!
            precondition(FileManager.default.fileExists(atPath:cancelledFile.path))
            self.documentPickerWasCancelled(cancelled)
            precondition(self.logPicker == nil && !FileManager.default.fileExists(atPath:cancelledFile.path))
            tap("arrow.left"); tap("HOME")
            tap("Play Exhibition")
            precondition(self.menuCanvas == nil && self.backdrop == 0x0b3069)
            let fit = min(self.view.bounds.width/480,self.view.bounds.height/270)
            precondition(abs(self.board.transform.a-fit) < 0.001)
            self.ballKind = 2; self.exhibition(); grab("03-matchup")
            tap("wrench.fill"); grab("47-exhibition-options")
            tap("WEATHER"); tap("TIME OF DAY")
            precondition(self.prefs.exhibitionWeather == 1 && self.prefs.exhibitionLight == 1)
            tap("DRIVE DIRECTION"); grab("62-options-day")
            tap("DRIVE DIRECTION"); tap("DRIVE DIRECTION")
            tap("arrow.left")
            self.stadiumPicker(false); grab("17-stadium")
            self.stadiumPicker(true)
            let venues = self.board.subviews.compactMap { $0 as? UIScrollView }.first!
            let grid = venues.subviews.compactMap { $0 as? Tile }
            precondition(grid.first?.accessibilityLabel == "Neutral Site")
            grid[1].sendActions(for:.touchUpInside)
            precondition(self.neutralName == "68 Ventures Bowl" && grid[1].fill == white)
            grab("18-neutral"); tap("Home team")
            precondition(self.venue == nil)
            self.options({}); grab("04-options")
            self.pick(false,"SCHOOLS",back:{},done:{ _ in }); grab("05-picker")
            self.program = Program(school:141,name:"Test")
            self.hub(); grab("06-dynasty")
            RosterArt.validateRatings()
            self.rosterPage(0,true); grab("07-roster")
            tap("Next page"); grab("34-defense-roster")
            tap("Next page"); grab("35-specialists")
            tap("Next page")
            let qbName = self.program.roster[0].name
            tap("QB "+qbName); grab("36-player")
            tap("MORE"); grab("37-more"); tap("BACK")
            tap("Next player"); tap("Previous player")
            // Only mutate the throwaway exhibition. No write to save slot 1.
            self.rosterPage(0,false)
            tap("QB "+self.rosters[0][0].name); tap("BENCH")
            precondition(DepthChart(self.rosters[0]).starterIndices[0] == nil)
            grab("38-bench"); tap("BENCHED")
            precondition(DepthChart(self.rosters[0]).starterIndices[0] == 0)
            tap("arrow.left"); tap("Previous page"); tap("Next page")
            let oldReturns = self.prefs.returns
            self.prefs.returns = true
            let back = self.rosters[0].first { $0.position == "RB" && $0.eligible }!
            tap("RB "+back.name); grab("77-kr-off")
            tap("Kick returner"); grab("78-kr-on")
            precondition(DepthChart(self.rosters[0]).puntReturner?.id == back.id)
            tap("arrow.left"); grab("79-kr-roster")
            tap("RB "+back.name); tap("BENCH")
            precondition(DepthChart(self.rosters[0]).chosenReturner == nil)
            tap("BENCHED")
            precondition(DepthChart(self.rosters[0]).returnUnit.first?.id == back.id)
            tap("Kick returner")
            precondition(!self.rosters[0].contains { $0.kickReturner == true })
            self.prefs.returns = oldReturns
            self.recruits(); grab("08-recruiting")
            self.office(); self.statsPage(); self.league(); self.schedulePage()
            self.program = Program(school:10001,name:"Test")
            self.hub(); self.offers(); grab("09-career")
            func movementScreens() {
                self.teams = [64,35]; self.rosters = self.teams.map(Campus.roster)
                self.kits = [1,0]; self.prefs.weather = 1
                var rain = Match(receive:0)
                rain.broadcast = .espn
                self.newGame(rain)
                self.match.series(32)
                self.scene.play(.trailingHit(),side:0,defense:false,line:42,labels:[],steer:false)
                self.screen(navy,field:true); self.scoreBug()
                self.scene.timeScale = 0
                func capture(_ i: Int) {
                    let shots = ["63-dive-impact","64-dive-slide","65-dive-down"]
                    self.scene.inspectRecovery(ticks:[0,12,23][i])
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.33) {
                        self.scene.validateSprites()
                        grab(shots[i])
                        if i < 2 { capture(i+1); return }
                        self.stagePage(1300)
                        self.banner("Scored!",Commentary.color(Campus.team(35),home:true))
                        DispatchQueue.main.asyncAfter(deadline:.now()+0.35) {
                            grab("66-scored")
                            self.stagePage(1300)
                            self.banner("Florida turn it over")
                            grab("80-turnover")
                            self.stagePage(1300)
                            self.banner("Durkin kicks off for Florida",0x0021a5)
                            grab("81-long-kickoff")
                            self.scene.play(PassingDrill(live:true,yard:32,contest:true),side:0,defense:false,line:42,labels:[],steer:false)
                            self.screen(navy,field:true); self.scoreBug()
                            self.board.addSubview(self.pulseMeter)
                            DispatchQueue.main.asyncAfter(deadline:.now()+0.35) {
                                var trace = StadiumPulse(level:8)
                                for i in 0...180 {
                                    trace.tick(i == 0 ? 0:1.0/60,away:true,down:3,ready:i <= 120)
                                    if i == 120 || i == 180 {
                                        self.pulseMeter.display(trace)
                                        grab(i == 120 ? "67-loud":"68-crowd")
                                    }
                                }
                                // Reproduce a prolonged noisy third down, then a burst
                                // of callbacks. Keep actual scene, HUD and route rendering.
                                self.scene.timeScale = 1
                                let saved = self.match
                                self.match.side = 0; self.match.downs = 3
                                self.match.pulse = StadiumPulse(level:8)
                                self.match.pulse?.add(25)
                                self.match.clock = 40
                                self.defensive = false
                                self.liveHUD()
                                self.scene.exerciseCrowd()
                                precondition(self.pitch.transform.isIdentity && self.match.pulse?.caption == "LOUD")
                                grab("74-loud-hold")
                                self.resign()
                                precondition(self.pitch.isPaused && self.timer == nil && !self.playing)
                                precondition(self.scene.crowdOffset == .zero && self.pulseMeter.superview == nil)
                                tap("Resume")
                                precondition(self.playing && self.scene.preSnap && self.match.clock == 40)
                                precondition(self.scene.result.ticks == 0 && self.scene.pulseFrame != nil)
                                self.match = saved
                                self.clearPulse()
                                remainingScreens()
                            }
                        }
                    }
                }
                capture(0)
            }
            func remainingScreens() {
                func frame(_ test: PassingDrill,_ name: String,_ defend: Bool,_ next: @escaping ()->Void) {
                    self.defensive = defend
                    self.scene.play(test,side:0,defense:defend,line:42,labels:[],steer:false)
                    self.liveHUD()
                    self.scene.timeScale = 0
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.36) {
                        self.scene.validateSprites()
                        grab(name)
                        next()
                    }
                }
                var run = PassingDrill(live:true,yard:32,contest:true,formation:2)
                run.giveBall(); run.advance(0.35)
                precondition(run.phase == .exchange)
                let exchange = run
                run.advance(0.29)
                precondition(run.phase == .running && run.carrier == 4)
                let carry = run
                run.spillBall(sign:1); run.advance(0.2)
                precondition(run.phase == .loose)
                let loose = run
                var d = PassingDrill(live:true,yard:32,contest:true,scheme:4)
                d.select(3); d.snapCPU(run:false); d.control(Point(-50,0)); d.advance(0.32); d.tackle()
                d.advance(0.2); precondition(d.tackling)
                let lunge = d
                d.switchPlayer(); d.advance(0.24)
                precondition(d.motion[3].down > 0 && !d.tackling)
                let prone = d
                d.throwCPU(); d.tackle(); d.advance(0.15)
                precondition(d.jumping)
                let jump = d
                func venueScreens(_ i: Int = 0) {
                    let views: [(Int,Int,String?,String)] = [
                        (35,0,nil,"53-tallahassee"),(141,0,nil,"54-gainesville"),
                        (35,0,"68 Ventures Bowl","55-neutral-field"),(35,2,nil,"56-snow"),
                        (35,1,nil,"57-rain"),(35,0,"Florida vs Georgia (neutral-site rivalry)","58-rivalry")
                    ]
                    if i == views.count {
                        func lightScreens(_ slot: Int) {
                            if slot == 5 { scrimmageScreens(); return }
                            self.scene.stadium(Campus.team(35),weather:0,lighting:slot)
                            self.stagePage(1300)
                            let q = slot == 2 ? 3:1
                            self.scene.illuminate(quarter:q,seconds:60,duration:60)
                            DispatchQueue.main.asyncAfter(deadline:.now()+0.32) {
                                grab(["59-golden","60-dusk","61-night"][slot-2])
                                lightScreens(slot+1)
                            }
                        }
                        lightScreens(2)
                        return
                    }
                    let (id,weather,venue,filename) = views[i]
                    self.scene.stadium(Campus.team(id),weather:weather,neutral:venue,visitors:Campus.team(141))
                    self.stagePage(1300)
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.32) {
                        grab(filename)
                        venueScreens(i+1)
                    }
                }
                func conversionScreens() {
                    self.defensive = false
                    self.prefs.replay = false
                    self.prefs.defense = true
                    self.match = Match(receive:0)
                    self.match.series(97)
                    self.match.broadcast = .abc
                    var score = PassingDrill(live:true,yard:97,contest:true,formation:2)
                    score.giveBall(); score.advance(5)
                    precondition(score.result == .touchdown)
                    func showScore(_ title: String, _ file: String, _ next: @escaping () -> Void) {
                        self.scene.play(score,side:0,defense:false,line:100,labels:[],steer:false)
                        self.postPlay()
                        DispatchQueue.main.asyncAfter(deadline:.now()+0.5) {
                            let band = self.board.viewWithTag(804)
                            precondition(band?.subviews.first?.accessibilityLabel == title)
                            let detail = (band?.subviews.last as? UILabel)?.text ?? ""
                            precondition(detail.contains(".") && detail.hasSuffix("3 YDS") == !self.match.tryPlay)
                            precondition(self.clockButton == nil)
                            grab(file); tap("Continue"); next()
                        }
                    }
                    showScore("TOUCHDOWN!!!","49-touchdown") {
                        precondition(self.match.stage == .conversion && self.match.score == [6,0])
                        DispatchQueue.main.asyncAfter(deadline:.now()+0.8) {
                            grab("50-conversion-choice")
                            tap("2 PT")
                            precondition(self.match.stage == .two && self.playing)
                            showScore("SCORED!!!","51-two-points") {
                                precondition(self.match.score == [8,0] && self.match.side == 1 && self.match.stage == .scrimmage)
                                DispatchQueue.main.asyncAfter(deadline:.now()+0.55) {
                                    grab("52-field-position")
                                    for _ in 0..<3 { tap("Continue") }
                                    precondition(self.defensive && self.scene.preSnap)
                                    self.prefs.replay = true
                                    venueScreens()
                                }
                            }
                        }
                    }
                }
                func passingScreens() {
                    var held = PassingDrill(concept:5,live:true,yard:32,contest:true,scheme:4,formation:2)
                    held.dress(offense:DepthChart(Campus.roster(141)),defense:DepthChart(Campus.roster(35)),
                               cpuOffense:false,cpuDefense:true,difficulty:1)
                    held.touchDown(.zero); held.drag(Point(-50,0)); held.advance(2.7)
                    precondition(held.phase == .aiming && held.extensions[0].target != nil)
                    func reception(_ lob: Bool) -> PassingDrill {
                        var p = PassingDrill(live:true,extended:true,yard:32,contest:true,scheme:4,formation:2)
                        p.touchDown(.zero); p.drag(Point(-50,0))
                        if lob { p.secondFinger(); p.secondFinger() }
                        p.advance(0.4)
                        let point = Point(lob ? -36:-24,-28)
                        p.drag(point); p.lift(point,errorOverride:0)
                        for _ in 0..<120 where p.phase == .inFlight { p.advance(1.0/60) }
                        precondition(p.carrier == 1 && p.catchHigh == lob)
                        return p
                    }
                    frame(held,"85-second-break",false) {
                        frame(reception(false),"86-in-stride",false) {
                            frame(reception(true),"87-high-catch",false) { turnoverScreens() }
                        }
                    }
                }
                func scoringScreens() {
                    func showResult(_ p: PassingDrill,_ expected: String,_ file: String,_ next: @escaping () -> Void) {
                        self.defensive = true
                        self.scene.play(p,side:0,defense:true,line:42,labels:[],steer:false)
                        self.liveHUD()
                        // Let SpriteKit finish the pocket sack on the field.
                        // The other fixtures enter at the whistle itself.
                        if p.phase == .dead { self.scene.endPlay = true }
                        afterRender({ self.scene.endPlay && !self.playing }) {
                            precondition(self.match.pulse != nil)
                            let band = self.board.viewWithTag(804)
                            precondition(band?.subviews.first?.accessibilityLabel == expected)
                            precondition(band?.bounds.height == (p.pickSix ? 55:40))
                            self.scene.validateSprites()
                            guard self.scene.result.result == .sack, let title = band?.subviews.first else {
                                grab(file); next(); return
                            }
                            // Smoke captures must show the bright phase. Validate the live
                            // flash first, then let the simulator paint its resting opacity.
                            if !UIAccessibility.isReduceMotionEnabled {
                                let wave = title.layer.animation(forKey:"pulse") as? CAKeyframeAnimation
                                precondition(wave?.values?.count == 31)
                                title.layer.removeAnimation(forKey:"pulse")
                            }
                            DispatchQueue.main.asyncAfter(deadline:.now()+0.12) {
                                precondition(title.window != nil && title.layer.opacity == 1)
                                grab(file); next()
                            }
                        }
                    }
                    self.match = Match(receive:0)
                    self.match.series(32)
                    self.match.pulse = StadiumPulse(level:8)
                    self.match.pulse?.add(80)
                    var sack = PassingDrill(live:true,yard:32,contest:true,formation:2)
                    sack.select(2); sack.snapCPU(run:false)
                    var finish = sack
                    finish.advance(12)
                    precondition(finish.result == .sack)
                    sack.advance(Double(finish.ticks-8)/60)
                    precondition(sack.phase == .aiming)
                    showResult(sack,"SACKED!","45-sack") {
                        tap("Continue")
                        precondition(self.match.downs == 2 && self.match.stats[0].sacks == 1)
                        showResult(.scrambleSack(),"SACKED!","82-scramble-sack",pickSixScreen)
                    }
                    func pickSixScreen() {
                        self.match.series(5)
                        var td = PassingDrill(live:true,yard:5,contest:true,formation:2)
                        td.select(2); td.snapCPU(run:false)
                        td.lift(Point(245,140),errorOverride:0)
                        td.beginInterception(by:3,at:Point(358,314)); td.advance(2)
                        precondition(td.pickSix)
                        showResult(td,"TOUCHDOWN!!!","46-pick-six") { conversionScreens() }
                    }
                }
                func turnoverScreens() {
                    // Match the clear Florida State reference for these shots.
                    self.scene.stadium(Campus.team(35),weather:0)
                    self.match.broadcast = .abc
                    func interception(_ controlled: Bool) -> PassingDrill {
                        var p = PassingDrill(live:true,yard:32,contest:true,formation:2)
                        if controlled { p.select(2) }
                        p.snapCPU(run:false); p.lift(Point(245,140),errorOverride:0)
                        p.beginInterception(by:3,at:Point(1190,334))
                        p.advance(0.25)
                        precondition(p.phase == .running && p.result == nil)
                        return p
                    }
                    self.scene.leftward = false
                    frame(interception(false),"41-interception",false) {
                        let band = self.board.viewWithTag(803)
                        precondition(band != nil && self.clockButton == nil)
                        precondition(band?.subviews.first?.accessibilityLabel == "INTERCEPTION!")
                        precondition(band!.bounds.height == 40)
                        let before = self.scene.result.chaser
                        let button = self.snapBar as! UIButton
                        button.sendActions(for:.touchDown)
                        let switched = self.scene.result.chaser
                        button.sendActions(for:.touchUpInside)
                        precondition(before != nil && switched != before && self.scene.result.chaser == switched)
                        var p = interception(true)
                        p.moveRunner(Point(0,-40)); p.advance(0.43)
                        self.scene.leftward = true
                        frame(p,"42-return-left-drive",true) {
                            precondition(self.scene.result.defender == 3 && self.snapBar == nil)
                            precondition(self.board.viewWithTag(803) == nil && self.clockButton == nil)
                            let spot = self.scene.result.ballSpot
                            tap("Pause"); tap("Resume")
                            precondition(self.scene.result.ballSpot == spot)
                            self.scene.leftward = false
                            var miss = PassingDrill(live:true,yard:32,contest:true,formation:2)
                            miss.select(3); miss.touchDown(.zero); miss.drag(Point(-22,0))
                            miss.lift(Point(-22,0),errorOverride:0); miss.advance(1)
                            precondition(miss.result == .miss)
                            self.scene.play(miss,side:0,defense:true,line:42,labels:[],steer:false)
                            self.postPlay()
                            DispatchQueue.main.asyncAfter(deadline:.now()+0.3) {
                                grab("43-incomplete")
                                precondition(self.clockButton == nil && self.playerLabel != nil)
                                let title = self.board.viewWithTag(804)?.subviews.first
                                precondition(title?.accessibilityLabel == "INCOMPLETE")
                                precondition(title?.bounds.width == 225)
                                tap("Pause"); tap("Resume")
                                precondition(self.scoreLabel != nil && self.resumeMessage == nil)
                                var run = PassingDrill(live:true,yard:32,contest:true,formation:2)
                                run.giveBall(); run.advance(0.7); run.moveRunner(Point(50,0))
                                run.advance(1)
                                precondition(self.match.canStopClock(after:run))
                                self.defensive = false
                                self.scene.play(run,side:0,defense:false,line:42,labels:[],steer:false)
                                self.postPlay()
                                let original = self.match.clock
                                DispatchQueue.main.asyncAfter(deadline:.now()+0.65) {
                                    grab("44-stop-clock")
                                    let running = self.scoreLabel?.text
                                    let remaining = self.match.timeouts[0]
                                    tap("Stop Clock")
                                    precondition(self.clockButton == nil && self.match.timeouts[0] == remaining-1)
                                    DispatchQueue.main.asyncAfter(deadline:.now()+0.13) {
                                        precondition(self.stopAtWhistle && self.match.clock == original)
                                        precondition(self.scoreLabel?.text != running)
                                        self.stopAtWhistle = false
                                        scoringScreens()
                                    }
                                }
                            }
                        }
                    }
                }
                func carryScreens() {
                    frame(carry,"30-carry",false) {
                        guard let clock = self.clockButton else { preconditionFailure("Missing offensive timeout") }
                        let remaining = self.match.timeouts[0]
                        clock.sendActions(for:.touchDown)
                        precondition(self.stopAtWhistle && self.clockButton == nil)
                        clock.sendActions(for:.touchUpInside)
                        precondition(self.match.timeouts[0] == remaining-1)
                        // Allow SpriteKit to present the floating callout before capture.
                        DispatchQueue.main.asyncAfter(deadline:.now()+0.16) {
                            grab("48-timeout")
                            let stamp = self.scene.result.ticks
                            tap("Pause")
                            precondition(self.pitch.isPaused && self.scoreLabel == nil)
                            tap("REPLAYS")
                            precondition(!self.prefs.replay)
                            grab("31-pause")
                            tap("CAM ZOOM"); precondition(self.prefs.cameraZoom == true)
                            tap("CAM ZOOM"); tap("REPLAYS")
                            precondition(self.prefs.dynamicReplay == true)
                            tap("REPLAYS"); tap("Resume")
                            precondition(self.playing && !self.pitch.isPaused && self.scene.result.ticks == stamp)
                            precondition(self.prefs.replay && self.prefs.dynamicReplay == false && self.prefs.cameraZoom == false)
                            precondition(self.stopAtWhistle && self.clockButton == nil)
                            self.stopAtWhistle = false
                            frame(exchange,"24-handoff",false) {
                                precondition(self.clockButton == nil)
                                frame(loose,"25-fumble",false) {
                                    frame(lunge,"26-dive",true) {
                                        frame(prone,"27-miss",true) {
                                            frame(jump,"28-jump",true) { passingScreens() }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                // The phone shows pause over a rainy kickoff announcement,
                // before the formation appears. Check that resuming the
                // announcement runs the continuation exactly once.
                self.prefs.replay = false
                self.stagePage(2500)
                self.scene.leftward = false
                self.scene.stage(2500,side:0)
                self.banner("That's a good return")
                var resumes = 0
                self.pauseControl {
                    self.resumeMessage = { resumes += 1 }
                    self.pausePage()
                }
                DispatchQueue.main.asyncAfter(deadline:.now()+0.5) {
                    tap("Pause"); grab("32-announcement"); tap("Resume")
                    precondition(resumes == 1 && self.resumeMessage == nil)
                    self.prefs.replay = true
                    var stop = carry
                    stop.moveRunner(Point(-60,0)); stop.advance(0.15)
                    precondition(stop.stutter > 0)
                    frame(stop,"33-stutter",false) { carryScreens() }
                }
            }
            func scrimmageScreens() {
                self.prefs.weather = 0
                // A direct snap here inherits the last jump drill's defensive HUD.
                // Enter each possession through the same dispatch as a live game.
                var start = Match(receive:0)
                start.series(45); start.broadcast = .cw
                self.prefs.scheme = 1
                self.prefs.defense = true
                self.newGame(start)
                DispatchQueue.main.asyncAfter(deadline:.now()+0.7) {
                    precondition(self.scene.preSnap && self.playing)
                    self.scene.validateSprites()
                    precondition(self.pitch.frame.size == self.view.bounds.size)
                    precondition(!self.defensive && self.phaseButton?.accessibilityLabel == "Change Play")
                    precondition(self.scene.leftward)
                    grab("10-field")
                    self.scene.checkReadyLineup()
                    self.prefs.scheme = 0
                    self.match.side = 1; self.advance()
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.45) {
                        precondition(self.defensive && self.scene.preSnap && self.phaseButton?.window != nil)
                        self.scene.validateSprites(); grab("11-defense")
                        self.scene.checkReadyLineup()
                        precondition(self.phaseButton?.bounds.width == 100)
                        self.coverageBar(true); grab("15-coverage")
                        let bar = self.phaseButton!
                        precondition(bar.subviews.count == 7 && bar.frame.maxX <= 240+self.scene.size.width/2-119)
                        self.scene.switchPlayer()
                        self.pausePage(); self.boxScore(false)
                        self.match.side = 0; self.defensive = false
                        self.match.series(28); self.match.broadcast = .espn; self.kick(true)
                        DispatchQueue.main.asyncAfter(deadline:.now()+0.5) {
                            grab("12-punt")
                            self.kickView!.checkRedraws()
                            self.kickState?.power = 41; self.kickState?.tap()
                            precondition(self.kickState?.phase == .direction)
                            self.timer?.invalidate()
                            self.kickState?.aim = 56
                            self.scene.specialFrame(self.kickState!)
                            self.kickView?.setNeedsDisplay()
                            // UIKit can paint the guide before SpriteKit presents the
                            // corresponding players. Give both layers a render pass.
                            DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
                                grab("39-punt-aim")
                                self.kickState?.tap()
                                for _ in 0..<109 { self.kickState!.tick() }
                                self.scene.specialFrame(self.kickState!)
                                self.kickView?.setNeedsDisplay()
                                self.scene.validateSprites()
                                precondition(self.kickState?.phase == .flight)
                                DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
                                    grab("40-punt-flight")
                                    self.match.series(87); self.match.wind = Wind(speed:1,direction:2); self.kick(false)
                                    DispatchQueue.main.asyncAfter(deadline:.now()+0.6) {
                                        grab("13-fg")
                                        self.kickView!.checkRedraws()
                                        self.kickState?.power = 51; self.kickState?.tap()
                                        precondition(self.kickState?.phase == .direction)
                                        DispatchQueue.main.asyncAfter(deadline:.now()+0.22) {
                                            grab("14-aim")
                                            self.match.downs = 4; self.advance(); grab("16-decision")
                                            self.match.quarter = 2; self.match.clock = 1; self.match.downs = 1
                                            self.advance(); grab("19-half")
                                            precondition(self.match.kickChoice == .goal && !self.playing)
                                            self.practice(); self.home()
                                            let picker = try! self.prepareDebugLog(), file = self.logFile!
                                            let report = try! String(contentsOf:file,encoding:.utf8)
                                            for marker in [" DEVICE "," OPTIONS "," MATCH "," PLAY "," STATE "," WHISTLE "," RESOLVE "," CONTACT "," REPLAY "," KICK "] {
                                                precondition(report.contains(marker),"Missing diagnostic event "+marker)
                                            }
                                            self.documentPicker(picker,didPickDocumentsAt:[file])
                                            precondition(self.logFile == nil && !FileManager.default.fileExists(atPath:file.path))
                                            self.home(3); tap("Export Debug Log"); grab("71-after-game")
                                            FieldArt.checkSprites()
                                            try! Storage.checkSnapshots()
                                            try! Data("screens passed".utf8).write(to:root.appendingPathComponent("smoke-ok.txt"))
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
            // Wait for actual game ticks, so a slow simulator cannot capture
            // an unpainted SKView or silently skip the return sequence.
            func afterRender(_ ready: @escaping ()->Bool, then action: @escaping ()->Void) {
                let deadline = CACurrentMediaTime()+32
                func poll() {
                    if ready() { action(); return }
                    precondition(CACurrentMediaTime()<deadline, "No kickoff progress")
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.08) { poll() }
                }
                DispatchQueue.main.asyncAfter(deadline:.now()+0.25) { poll() }
            }
            func referenceScreens(_ next: @escaping ()->Void) {
                self.exhibition(true); self.prefs.weather = 0
                self.teams = [141,35]; self.rosters = self.teams.map(Campus.roster)
                self.venue = nil; self.stadiumID = 1
                self.humans = [true,false]
                let scheme = self.prefs.scheme
                self.prefs.scheme = 1
                var game = Match(minutes:1,receive:0); game.broadcast = .espn
                self.newGame(game)
                let small = ESPNArt.frame(CGSize(width:844,height:390))
                precondition(small.origin == CGPoint(x:262,y:354) && abs(small.width-320.72) < 0.001)
                for size in [CGSize(width:874,height:402),CGSize(width:667,height:375),CGSize(width:980,height:300)] {
                    let rect = ESPNArt.frame(size)
                    precondition(rect.width <= size.width*0.38+0.001 && rect.height <= size.height*0.13+0.001)
                }
                DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
                    let button = self.board.subviews.compactMap { $0 as? KickPrompt }.first!
                    precondition(button.bounds.size == CGSize(width:96,height:32))
                    precondition(button.accepts(CGPoint(x:48,y:6)) && !button.accepts(CGPoint(x:48,y:34)))
                    precondition(FieldType.label("GET READY!").bounds.width == 72 && FieldType.label("Receive").bounds.width == 54)
                    grab("72-receive")
                    self.match = Match(minutes:1,receive:1); self.match.broadcast = .espn
                    self.match.simulateKickoff(kicker:[9,9],seconds:3)
                    let cards = self.match.kickoffCards("Florida State",returnGain:14)
                    self.fieldPosition(cards[...])
                    let strip = self.board.subviews.compactMap { $0 as? UIImageView }.first { $0.bounds.height > 17 }
                    precondition(abs((strip?.bounds.width ?? 0)-267) < 0.01)
                    let area = self.board.subviews.compactMap { $0 as? UIButton }.first { $0.accessibilityLabel == "Continue" }!
                    let edge = self.board.convert(CGPoint(x:2,y:100),from:self.view)
                    precondition(self.board.hitTest(edge,with:nil) === area)
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
                        grab("73-own-seven")
                        let alarm = self.timer!
                        alarm.fire()
                        area.sendActions(for:.touchUpInside)
                        // The expired alarm and the old touch must advance only one card.
                        precondition(!self.playing && self.match.ball == 21 && self.match.line == 31)
                        grab("83-good-return")
                        tap("Continue")
                        grab("84-after-return")
                        tap("Continue")
                        precondition(self.match.clock == 57 && self.match.side == 1 && self.scene.preSnap)
                        precondition(self.match.timeouts == game.timeouts && self.match.score == game.score)
                        self.prefs.scheme = scheme
                        next()
                    }
                }
            }
            func returnScreens() {
                let receiving = DepthChart(self.rosters[0]), kicking = DepthChart(self.rosters[1])
                var catchPlay = PassingDrill(live:true,yard:25,contest:true)
                catchPlay.dressKickoff(receiving,kicking)
                catchPlay.receiveKick(strength:7,skill:7,power:39,aim:0)
                for _ in 0..<500 where catchPlay.phase == .inFlight { catchPlay.advance(1.0/60) }
                precondition(catchPlay.canKneel)
                self.match = Match(minutes:1,receive:0); self.match.broadcast = .espn
                self.defensive = false; self.scene.leftward = true
                self.scene.play(catchPlay,side:0,defense:false,line:35,labels:[],steer:false)
                self.liveHUD(); self.scene.timeScale = 0
                DispatchQueue.main.asyncAfter(deadline:.now()+0.35) {
                    precondition(self.scene.result.canKneel && self.playerLabel != nil && self.phaseButton == nil)
                    grab("75-live-endzone")
                    var punt = SpecialTeams(punt:true,yard:20,skill:10,strength:10,difficulty:1,cpu:true)
                    punt.assignKickers(kicking,receiving)
                    for _ in 0..<300 where punt.phase != .returning { punt.tick() }
                    for _ in 0..<14 { punt.tick() }
                    punt.flickReturn(Point(0,38),restore:punt.heading)
                    for _ in 0..<6 { punt.tick() }
                    precondition(punt.phase == .returning && punt.carrier.velocity.y > 0)
                    self.match.side = 1; self.match.series(20); self.match.downs = 4
                    self.stagePage(punt.line)
                    self.scene.specialFrame(punt)
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.35) {
                        grab("76-punt-cut")
                        self.kick(true,cpu:true)
                        self.timer?.invalidate()
                        DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
                            guard var hold = self.kickState else { fatalError("Missing punt") }
                            hold.tick()
                            precondition(hold.puntNotice != nil && hold.liveTicks == 0)
                            grab("88-punt-notice")
                            hold.tap()
                            for _ in 0..<21 { hold.tick() }
                            precondition(hold.reaching && hold.ball.x == hold.kicker.x)
                            self.kickState = hold
                            self.scene.specialFrame(hold)
                            self.kickView?.setNeedsDisplay()
                            DispatchQueue.main.asyncAfter(deadline:.now()+0.4) {
                                grab("89-punter-reach")
                                self.kickState = nil
                                self.scene.timeScale = 1
                                kickoffChecks()
                            }
                        }
                    }
                }
            }
            func practiceScreens(_ n: Int = 0) {
                let tests: [FieldTest] = [.wheel,.short,.pick,.pat,.punt,.quarter,.bounce,.receive]
                guard n < tests.count else {
                    self.fieldTests(); tap("arrow.left"); tap("arrow.left")
                    self.checkNFL(tap,grab) { referenceScreens { returnScreens() } }
                    return
                }
                let test = tests[n]
                self.runFieldTest(test)
                if var kick = self.kickState {
                    self.timer?.invalidate()
                    kick.power = 53; kick.tap()
                    for _ in 0..<32 { kick.tick() }
                    precondition(kick.phase == .direction && kick.unit[11].x < kick.line+20)
                    self.kickState = kick; self.scene.specialFrame(kick)
                    self.kickView?.setNeedsDisplay()
                }
                DispatchQueue.main.asyncAfter(deadline:.now()+(test == .bounce ? 0.55:0.28)) {
                    grab(String(111+n)+"-"+test.rawValue.lowercased().replacingOccurrences(of:" ",with:"-"))
                    practiceScreens(n+1)
                }
            }
            self.openFieldTests()
            tap("BUILD 75.1")
            practiceScreens()
            func kickoffChecks() {
                self.exhibition(true); self.prefs.weather = 2; self.prefs.replay = true
                self.prefs.dynamicReplay = false; self.prefs.cameraZoom = false
                self.newGame(Match(receive:1))
                precondition(sound.scene == .exhibition && sound.hasBed)
                DispatchQueue.main.asyncAfter(deadline:.now()+0.75) {
                    grab("20-kickoff")
                    tap("Kick Off")
                    precondition(self.match.stage == .scrimmage && self.match.side == 1 && self.match.clock < 120)
                    let afterKick = self.match.clock
                    tap("Pause")
                    precondition(!sound.live && !sound.hasBed)
                    precondition(self.timer == nil && self.resumeMessage != nil)
                    tap("Resume")
                    precondition(self.match.clock == afterKick && self.resumeMessage == nil)
                    self.match = Match(receive:0); self.advance()
                    let receive = self.board.subviews.compactMap { $0 as? KickPrompt }.first!
                    tap("Receive")
                    receive.sendActions(for:.touchUpInside)
                    precondition(self.scene.result.returning && self.scene.result.coverage.count == 11)
                    // Use a returnable kick so this run always covers a catch and a tackle.
                    self.defensive = false
                    var play = PassingDrill(live:true,yard:25,contest:true)
                    play.dressKickoff(DepthChart(self.rosters[0]),DepthChart(self.rosters[1]))
                    play.receiveKick(strength:3,skill:4,power:42,aim:15)
                    self.scene.play(play,side:0,defense:false,line:35,labels:[],steer:true)
                    self.liveHUD()
                    afterRender({ self.scene.result.liveTicks >= 34 }) {
                        precondition(self.playing && self.scene.result.coverage.count == 11)
                        self.scene.validateSprites(); grab("21-flight")
                        afterRender({ self.scene.result.carrier == 4 }) {
                            precondition(self.scene.result.returning)
                            precondition(!self.board.subviews.contains { $0.accessibilityLabel == "Touchback" })
                            self.scene.validateSprites(); grab("22-return")
                            var captured = false
                            afterRender({
                                if !captured && self.scene.result.returnYards >= 8 {
                                    captured = true
                                    grab("103-escort")
                                }
                                return self.scene.endPlay && !self.playing
                            }) {
                                precondition(self.scene.result.returnYards > 0)
                                grab("23-result")
                                let received = self.scene.result
                                let originalClock = self.match.clock
                                afterRender({ self.scene.replaying }) {
                                    grab("29-replay")
                                    precondition(self.match.clock == originalClock)
                                    self.scene.stopReplay()
                                    afterRender({ self.scene.preSnap && self.playing }) {
                                        precondition(self.match.side == 0 && self.match.stage == .scrimmage)
                                        precondition(self.match.clock == originalClock-max(1,(received.liveTicks+30)/60))
                                        precondition(self.match.ball > 1)
                                        movementScreens()
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        #endif
    }
}
#endif

final class KickLayer: UIView {
    weak var host: Desk?
    private var origin: CGPoint?
    private var anchor = Point.zero, previous = Point.zero
    private var began = 0.0, travel = 0.0
    private var taps = TouchSequence()
    private weak var finger: UITouch?
    private var lastGuide = CGRect.null
    private var drawnPhase: SpecialTeams.Phase?
    private var scale: CGFloat { min(bounds.width/480,bounds.height/270) }

    // Only the overlay is invalidated. The 60 Hz clock, live rush and
    // SpriteKit scene keep updating through the kick, flight and return.
    func refresh(_ k: SpecialTeams) {
        if let area = changedArea(k) { setNeedsDisplay(area) }
    }
    private func changedArea(_ k: SpecialTeams) -> CGRect? {
        // A tap may change phase between timer callbacks. Compare with the
        // last actual drawing so a coalesced frame also clears old artwork.
        if k.phase != drawnPhase { return bounds }
        if k.phase == .power && !k.cpu {
            let s = scale
            return box(bounds.midX-128*s,bounds.midY-103*s,256*s,32*s).insetBy(dx:-2,dy:-2).integral
        } else if k.phase == .direction, let desk = host {
            let guide = Guide(k,desk)
            return lastGuide.union(guide.area(scale)).integral
        }
        return nil
    }
    private struct Guide {
        let origin, left, right, end: CGPoint
        @MainActor init(_ k: SpecialTeams,_ desk: Desk) {
            func edge(_ offset: Double) -> CGPoint {
                desk.scene.kickPixel(k.kicker+Point(k.axis,-offset).unit*k.guideLength)
            }
            origin = desk.scene.kickPixel(k.kicker)
            left = k.punt ? edge(-k.limit):desk.scene.kickPixel(Point(2500,270))
            right = k.punt ? edge(k.limit):desk.scene.kickPixel(Point(2500,208))
            end = edge(k.targetOffset)
        }
        func area(_ scale: CGFloat) -> CGRect {
            let x = min(origin.x,left.x,right.x,end.x), y = min(origin.y,left.y,right.y,end.y)
            let farX = max(origin.x,left.x,right.x,end.x), farY = max(origin.y,left.y,right.y,end.y)
            let pad = 6*scale+2 // rotated arrowhead, stroke and antialiasing
            return box(x,y,farX-x,farY-y).insetBy(dx:-pad,dy:-pad)
        }
    }
    #if DEBUG && targetEnvironment(simulator)
    // Composite a dirty redraw over the last frame and compare it to a
    // fresh full drawing, including the old arrow at both ends of the sweep.
    func checkRedraws() {
        let desk = host!, original = desk.kickState!
        desk.scene.checkPowerFrames(original)
        let phase = drawnPhase, guide = lastGuide
        defer { desk.kickState = original; drawnPhase = phase; lastGuide = guide }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let painter = UIGraphicsImageRenderer(size:bounds.size,format:format)
        var state = original
        var frame = painter.image { _ in draw(bounds) }
        func compare() {
            desk.kickState = state
            let area = changedArea(state)!
            let partial = painter.image { renderer in
                frame.draw(at:.zero,blendMode:.copy,alpha:1)
                let context = renderer.cgContext
                context.clip(to:area)
                context.clear(area)
                draw(area)
            }
            frame = painter.image { _ in draw(bounds) }
            precondition(FieldArt.rgba(partial) == FieldArt.rgba(frame),"Kick overlay changed in \(state.phase)")
        }
        for p in [0.0,12.5,41,55] { state.power = p; compare() }
        state.tap()
        compare()
        for a in [-state.limit,state.limit,0.0] { state.aim = a; compare() }
        state.tap()
        compare()
        precondition(changedArea(state) == nil)
    }
    #endif
    // View-space deltas exclude the camera pan. Convert once to the
    // kicker's room coordinates, just as for a standard runner.
    private func delta(_ touch: UITouch,_ desk: Desk) -> Point {
        guard let origin else { return .zero }
        let p = touch.location(in:self)
        let v = Point(Double(p.x-origin.x),Double(origin.y-p.y))*(540/Double(max(1,bounds.height)))
        return SkillMove.fieldInput(v,leftward:desk.scene.leftward)
    }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let desk = host, let touch = touches.first, finger == nil else { return }
        let p = desk.scene.kickPoint(touch.location(in:self))
        // This touch only releases the pre-snap hold. Its end cannot
        // accidentally order a cut or dive if held through the punt.
        if desk.kickState?.puntNotice != nil {
            desk.kickState?.tap()
            setNeedsDisplay()
            return
        }
        guard let k = desk.kickState, !k.cpu || k.phase == .returning else { return }
        finger = touch; origin = touch.location(in:self)
        anchor = .zero; previous = k.heading; began = touch.timestamp; travel = 0
        if k.phase == .power { desk.kickState?.holdingPower = true }
        Audio.shared.college.meterTap(k)
        desk.kickState?.tap(p)
        if let k = desk.kickState {
            GameDiagnostics.shared.event("INPUT","kick tick=\(k.ticks) phase=\(k.phase) power=\(k.power) aim=\(k.aim) selected=\(k.selected)")
        }
        setNeedsDisplay()
    }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let desk = host, let t = finger, touches.contains(t) else { return }
        let v = delta(t,desk)
        if desk.kickState?.cpu == true {
            travel = max(travel,v.length)
            guard desk.prefs.steer else { return }
            let offset = v-anchor
            if offset.length > SkillMove.stickRadius { anchor = v-offset.unit*SkillMove.stickRadius }
            desk.kickState?.steerReturn(offset)
        } else { desk.kickState?.manual = v }
    }
    private func clear() {
        host?.kickState?.holdingPower = false
        host?.kickState?.manual = .zero; origin = nil; finger = nil
    }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let desk = host, let t = finger, touches.contains(t) else { return }
        defer { clear() }
        guard desk.kickState?.cpu == true else { return }
        let flick = delta(t,desk), seconds = t.timestamp-began
        let cut = SkillMove.flick(flick.length,seconds,steering:desk.prefs.steer)
        if cut { desk.kickState?.flickReturn(flick,restore:previous) }
        else if desk.prefs.steer && seconds < 0.16 {
            if max(travel,flick.length) >= 12 { desk.kickState?.flickReturn(.zero,restore:previous) }
            else if taps.paired(t.timestamp) { desk.kickState?.flickReturn(Point(-1,0),restore:previous) }
        }
        GameDiagnostics.shared.event("STICK","punt=\(flick.debugPair) qualifies=\(cut) steer=\(desk.prefs.steer)")
    }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let t = finger, touches.contains(t) else { return }
        if host?.kickState?.cpu == true { host?.kickState?.flickReturn(.zero,restore:previous) }
        taps = TouchSequence(); clear()
    }
    override func draw(_ rect: CGRect) {
        guard let desk = host, let k = desk.kickState, let c = UIGraphicsGetCurrentContext() else { return }
        let scale = self.scale
        drawnPhase = k.phase
        lastGuide = .null
        if k.phase == .direction {
            let guide = Guide(k,desk)
            lastGuide = guide.area(scale)
            let origin = guide.origin
            c.beginPath(); c.move(to:origin)
            c.addLine(to:guide.left); c.addLine(to:guide.right)
            c.closePath()
            c.setFillColor(rgba(0xdaebff).withAlphaComponent(k.punt ? 0.21:0.075).cgColor)
            c.setStrokeColor(UIColor.white.withAlphaComponent(k.punt ? 0.45:0).cgColor)
            c.fillPath()
            if k.punt {
                c.setLineWidth(scale)
                for edge in [guide.left,guide.right] {
                    c.move(to:origin); c.addLine(to:edge); c.strokePath()
                }
            }
            let end = guide.end, theta = atan2(end.y-origin.y,end.x-origin.x)
            c.setStrokeColor(UIColor.white.withAlphaComponent(0.88).cgColor)
            c.setLineWidth(scale*1.4); c.move(to:origin); c.addLine(to:end); c.strokePath()
            c.saveGState()
            c.translateBy(x:end.x,y:end.y); c.rotate(by:theta)
            c.setFillColor(UIColor.white.cgColor); c.move(to:.zero)
            c.addLine(to:CGPoint(x:-4*scale,y:-2.5*scale))
            c.addLine(to:CGPoint(x:-4*scale,y:2.5*scale)); c.closePath(); c.fillPath()
            c.restoreGState()
        }
        c.translateBy(x:bounds.midX-240*scale,y:bounds.midY-135*scale)
        c.scaleBy(x:scale,y:scale)
        if !k.cpu && (k.phase == .power || k.phase == .direction) {
            c.setFillColor(UIColor.black.cgColor)
            c.fill(box(112,32,256,32))
            let filled = CGFloat(min(100,k.power*2))*2.52
            c.setFillColor(rgba(0x00ff00).cgColor); c.fill(box(114,34,filled,28))
            c.setFillColor(rgba(0xff0000).cgColor); c.fill(box(114,34,min(75.6,filled),28))
        }
        if k.punt && !k.prompt.isEmpty {
            let str = k.prompt as NSString
            let attrs: [NSAttributedString.Key:Any] = [.font:pixel(8),.foregroundColor:UIColor.white]
            let sz = str.size(withAttributes:attrs)
            c.setFillColor(UIColor.black.withAlphaComponent(0.86).cgColor)
            let y: CGFloat = k.puntNotice == nil ? 16:203
            c.fill(box(232-sz.width/2,y-9,sz.width+16,18))
            str.draw(at:CGPoint(x:240-sz.width/2,y:y-sz.height/2),withAttributes:attrs)
        }
    }
}
