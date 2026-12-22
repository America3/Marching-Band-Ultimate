import UIKit
import SpriteKit
import UniformTypeIdentifiers

// Original small English bitmap font. Store a single line of glyph cells
// including bearings and baseline so I, W, punctuation and spaces keep their advances.
enum FieldType {
    private static let atlas = UIImage(data:Data(base64Encoded:"iVBORw0KGgoAAAANSUhEUgAAAskAAAAOCAYAAADdR4HIAAAFYklEQVR42u1d627rIAyGqe//yuxPM1Hiy4dtSLL6k460NkCM7zacrbbWSo9aazm+q7WWUkoZx4zjtTHIuBXPuTmz3++kRVrbyqMreH/n5zPy8b7fS3vK8N66nbJ5Ng8ttou8S4qrT5fZ02w5fex3+sGoPf2URCKRSCQSiUQi8YFMkhOJRCKRSCQSiUySE4lEIpFIJBIJGS/m++OSRi3l7z5Ve/9cSyl/n48xKLp7IB/rje/uv3+PPdHSrVn79Ufaxnd2NHM0XI6eJGo/KA8E3hTLc4KmEz+p7SDre+cD67v4DoDVJwvtxj22lfM1GUXpgOBnGrcuopvauoK+NOpZ75u0d1wtO6/9zfIQ4bF3DUA/CqI/ivxFnRNiGewfgueQ/szi04jYGeIPtTil0KzaqtX//wdwfP1P+wPzkBqhDz/BhLd3MDl9ZpS+tDdYKxue9cInHGXR1hmMkZyP7oV6tkMnNR5w/EDnabzV+F0HoOtz8wLpb4PBnL6T9AWwAZVnKO1eGa2aj8rKqgMoj5XgW1faHWoHszqwWnao/XGfV/IyMA6JemnZmzQW8buIf7gzKL2Jlpd3zA77TzxTL62xRuskiwkDlUBIzqK11qS5nIJbEhWJNi6YH4n6GCDGBP4K49N4wAXJVY64p0dLxjWeSc+urIS1Uw6hS8Xq012SiIRPtw65aoX9EwL1TU/QwvzujJwtdkvFRWn+MZzr+kn75fiBzJd0VZvPFVnc3NEfSrQjMp4Zg3byqTh59YkO1/m0zJdkVv7HaVC0zznpWU/TC12nM/KPzwevKIXjureIE+QUf3RmxNwTbVEJinDlZMZYW5TgZxMprXDQns8UOFLQsAZATXeo51rw4WhDxs4E3Bk+IoXIjG5YCxXP+t737yjyVtrdHYucuxT+KJ2a/7fEj2hSqbjoKVY4n8kl4lqiPhuzKL/F8VJbW6Md8W9IQeqJI1JxZOW5Zf4M35A4vEP/uYLQ62fQPMSbP1D8pJ6/rugwaE5BEjCSiEfRp1XoRhpcXfGIrjHi9CI6Kwh/pSQaccrUCYAnUZH2jSbfs8XEikRtortlsh9UxtZEe/Z4bEb3PJ3+Y75kd96THG8Si/AV0Y2rMHbCuEQ5OkGOOgVa3ezw2t1TirodBe8T8YRiNyJRlwpli/8S6OmL3d4/8r8nWbsnjDg27vpFG6BVDhZa0KR3JmE0dm6PzjEyDx3ncohRnbQ7OlXkfjvVSeGKIWKtyvyD+YvwDtG3lfdFdzrSK99r1WH0+N5Dn0e+0p3klXZL+Wzu/4BwQdTrd5+WOEXf97XKGL3Lrcl7hx+PsuOd8YizA3SfVKLovWtrsWFrPjirN3ey41ekg0SvW2hMQDqnlqsG6LFFX1FIV0yoZ11yvKxK1ipJrhPDKe54/CVdZ5C6D5brEKuvW3gSjVWd9B0JpJdHM89n6PXKiNPtKNl7fzvKyr0/Yf6uo16vHNHrfKuTMDSeWe0ZuYIWfTTuteWouO5ZN8KO0GtmHr5pdkjcI1f1Db3uhBS6XMdX2r+Wp2h7nI1l1iTZElyiEss6+jfuPZO0UfPCk1tH0lQtvO6/63loeYe2LmWbhvnI+qRcvOsjXV9J91AZKn9+ltzbxH3qiuh0FI8mdIvlwYwMLftbua6yr6qMqU4aT35JuS7hen+Q/UHzx59ROSHxI8rPOuc0q95G2rO2/sx8Kk4qxYjJ5oAk1GrLVdLDQDt25+GKH0B0gh0H6MNSG0b1BqCRG8vqAxWbt3WSE7KyW4pkq1ATW+QTXVBZg3HiS6AVqYkw3kbwtX4Jz8KTxQ1J6La4IjQKvtaOnybf/It7iUQikUgkEonEgF/l0volhYd8rAAAAABJRU5ErkJggg==")!)!.cgImage!
    private static let widths = [4, 4, 9, 10, 8, 8, 8, 5, 6, 6, 10, 8, 5, 6, 4, 7, 8, 6, 8, 8, 8, 8, 8, 8, 8, 8, 4, 5, 7, 8, 7, 8, 10, 8, 8, 8, 8, 8, 8, 8, 8, 6, 8, 8, 8, 9, 8, 8, 8, 8, 8, 8, 8, 8, 8, 9, 8, 8, 8, 6, 7, 6, 8, 4, 5, 8, 8, 8, 8, 8, 7, 8, 8, 6, 8, 8, 6, 10, 8, 8, 8, 8, 8, 8, 7, 8, 8, 9, 8, 8, 8, 8, 4, 8, 9]
    private static let starts = widths.reduce([0]) { $0+[$0.last!+$1] }

    private static let labels = ArtworkCache(megabytes:2)
    static func bitmap(_ string: String) -> UIImage {
        labels.image(string) { drawLabel(string) }
    }
    private static func drawLabel(_ string: String) -> UIImage {
        let glyphs = string.unicodeScalars.map { (32...126).contains($0.value) ? Int($0.value)-32:31 }
        let width = glyphs.reduce(0) { $0+widths[$1] }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let size = CGSize(width:CGFloat(max(1,width)),height:14)
        return UIGraphicsImageRenderer(size:size,format:format).image { renderer in
            renderer.cgContext.interpolationQuality = .none
            var x: CGFloat = 0
            for index in glyphs {
                let w = CGFloat(widths[index])
                if let glyph = atlas.cropping(to:box(CGFloat(starts[index]),0,w,14)) {
                    UIImage(cgImage:glyph).draw(at:CGPoint(x:x,y:0))
                }
                x += w
            }
        }
    }
    static func label(_ string: String, shadow: Bool = false) -> UIImageView {
        let v = UIImageView(image:bitmap(string))
        v.isAccessibilityElement = true; v.accessibilityLabel = string
        v.layer.magnificationFilter = .nearest; v.layer.minificationFilter = .nearest
        if shadow {
            v.layer.shadowColor = UIColor.black.cgColor; v.layer.shadowOpacity = 1
            v.layer.shadowRadius = 0; v.layer.shadowOffset = CGSize(width:-1,height:1)
        }
        return v
    }
}

// The picker uses a 480 x 270 menu surface with nearest-neighbor sampling.
// Render from team data on each visit. Touch regions use the same geometry.
enum TeamCardArt {
    static let background = 0x05326e
    private static func png(_ data: String) -> UIImage {
        UIImage(data:Data(base64Encoded:data)!)!
    }
    // Button frames, half-star strips, large glyph sheet and high-resolution
    // marks from the supplied menu art. Other teams use the app's logo atlas.
    private static let sheet = png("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")
    private static let metrics: [Int:[Int]] = [
        32:[2,2,15,15,0],38:[105,65,13,15,2],45:[37,65,9,15,4],48:[2,65,13,15,2],
        49:[236,44,11,15,4],50:[221,44,13,15,2],51:[206,44,13,15,2],52:[191,44,13,15,2],
        53:[55,65,13,15,2],54:[209,65,13,15,2],55:[120,86,13,15,2],56:[224,65,13,15,2],
        57:[240,86,13,15,2],65:[150,86,13,15,2],66:[2,107,13,15,2],67:[135,86,13,15,2],
        68:[105,86,13,15,2],69:[90,86,13,15,2],70:[75,86,13,15,2],71:[60,86,13,15,2],
        72:[45,86,13,15,2],73:[32,86,11,15,4],74:[17,86,13,15,2],75:[2,86,13,15,2],
        76:[239,65,13,15,2],77:[176,44,13,15,2],78:[194,65,13,15,2],79:[161,44,13,15,2],
        80:[62,23,13,15,2],81:[32,23,13,15,2],82:[17,23,13,15,2],83:[2,23,13,15,2],
        84:[233,2,11,15,4],85:[218,2,13,15,2],86:[203,2,13,15,2],87:[188,2,13,15,2],
        88:[173,2,13,15,2],89:[160,2,11,15,4],90:[47,23,13,15,2]
    ]
    static let arrow = png("iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAAZ0lEQVR4nO2TwQ3AMAwCcfffuf30m6gYHKkSN4C52AQIIQSB+0WZcSnhSrAk4ApvCTjDaQF3OADUifCqWuZ82sDEyymBSf4hsLuhCjV41QVFkDrBxCboDrglWiV0SrR/wWQxQwjhKA/g+CQTTrIwygAAAABJRU5ErkJggg==")
    private static let rims = [png("iVBORw0KGgoAAAANSUhEUgAAAGoAAAAiCAYAAAC3KkyWAAAAo0lEQVR4nO3bMQrFIBAA0V0PbuHF/ZXBGMtP4sC8ShcLYUgXIyT9T45F771/eRHdZWbO+xJhpBOtTXIe1Frfv5EeWmvXenxZZQyMdI5di7I5pwMZCsJQEIaCMBSEoSAMBWEoCENBGArCUBCGgjAUhKEgDAVhKAhDQRgKwlAQhoIwFIShIAwFYSgIQ0FcoebfaPWtXYuM8JHAqeYXHWUd6Axrkx+TDB0+7hjsjQAAAABJRU5ErkJggg=="),
        png("iVBORw0KGgoAAAANSUhEUgAAACEAAAAiCAYAAADRcLDBAAAAcUlEQVR4nO3XsQ6AMAiE4YMHZ+DFcdBTNHUs0/1T25jwxQ1AnRkPVVVjQ82s330asJpn/SEitgMy8xl+/RGfBPzN8cV34wnBhGBCMCGYEEwIJgQTggnBhGBCMCHYjejr2c5WcwyYX4iB92bu34dpAAAcB0cdPjOUOqYAAAAASUVORK5CYII=")]
    private static let fills = [png("iVBORw0KGgoAAAANSUhEUgAAAGoAAAAiCAYAAAC3KkyWAAAAfElEQVR4nO3aMQ6EMAwAQcL//xw6hC5XImClmdJuLG3rbQPuM/4N55zz6UNYjTHOPvvvUqTvuLZYQvFNQkUIFSFUhFARQkUIFSFUhFARQkUIFSFUhFARQkUIFSFUhFARQkUIFSFUhFARQkUIFSFUhFARS6jrGy3v0gKAggOaQAw4hgIu2wAAAABJRU5ErkJggg=="),
        png("iVBORw0KGgoAAAANSUhEUgAAACEAAAAiCAYAAADRcLDBAAAAUElEQVR4nO3XMQ7AIAzFUML97xyGyqhqWAFV8huzfK9pTY9YHTMztw9HzO1+I+C7UyJuMAJGwAgYASNgBIyAETACRsAIGIES8X7Pdjq1o38agwQMOG1svgkAAAAASUVORK5CYII=")]
    private static let strips = [
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAFElEQVR4nGNgGAWjYBSMglEw5AEABc0AAenIvNkAAAAASUVORK5CYII="),
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAUUlEQVR4nLWTywoAIAgE3ej/f3m7FIgEEYxz8iDL4EPB41SLCBxESMX2u+mDCeWwVgVKEp9ehlq3JOT8rpA32SZKSvqsfMtixvh304I0jqYvX2BTDheJQUIMAAAAAElFTkSuQmCC"),
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAZUlEQVR4nMWTSwqAMBBDE/H+V46bjghtleoDs+qPmUfSsVjlsjZVdKMKlZI8P1rUDtSYUWGuEpHkzj3bn/sQcbuBjC4kwAjqT3agFKDEQZ6RF2zbI1OETne5N4v/b0W9a6OzVzoAQ5sWG2hugwIAAAAASUVORK5CYII="),
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAbUlEQVR4nK2TQQ7AIAgE3ab///L2IgmNYgvLnJSNyQQQowe6Mwr5kSutE0BSyk/c5Zfv7vypl1Ekl+74OwCpex5l3AD26zXrYZ5F3clFxASjvIIqSRupycw7g7xk3PK7v8arCHbAsf5mX9vlaR7X2yUd6tU28QAAAABJRU5ErkJggg=="),
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAbUlEQVR4nL2SUQrAIAxDzdj9r5z9qBRF20ZmvtRQ+khEORPNGYIf0qMOdgryyI/oFWZWWz0aOVWlAu7SAbBND0B6r1I36qIlgOdnF6p/cgIZADw/JRWyV95g6p1B/wqkBZDr/1sscyr2zfNT+gCNASokGGWLwgAAAABJRU5ErkJggg=="),
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAcklEQVR4nLVTQQ7AIAwqy/7/ZXZxi7HqQCMnLU3B1iJ8sDrjAJ9wKUlJhTzKt7jFvFHVPzXPzQBSuyOCs9cDmHanxwOQ9dVxoxTtGtjhFTh/Mgk13bD5Eya/kb9i5c5FXnZsb/fueF2DLhh5W+vYCi/hAchtNykuzWnPAAAAAElFTkSuQmCC"),
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAb0lEQVR4nLWSSw7AIAhEnab3vzLdqCFVYQwwK/URho9odxJ1RgHf6mEDp4tIKd/pJWJOWT23G25OlRm5WN0DMKfDcK8OZt3oiY4GUe4VwP7JxehnEOUpRc6VD7N+lySeUqQ2KFt/VNLWrvVblJv6ANZnPi0tGKDPAAAAAElFTkSuQmCC"),
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAbUlEQVR4nMWTUQ7AIAhD22X3v3L3owvZQKKR2C/lBSwSiFwyZx7guEJrtop0lN9R3mR8F3flfi8AjbojOex+hZMM/UTjZktyH6jkMybdQp9ut/MVk+/Ie7F2VxEPHafbXT3ezGAm4b+NNlbBXT0x/ksyZXtObgAAAABJRU5ErkJggg=="),
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAbklEQVR4nMWSQQ7AIAgEl6b//zK9qEEE9CCFkzI6AZEQB4s1FXAAwOOBYWEu5QDwWvc838Z1k0+vao4g6o6Iwu5vcF2XNW5qB11BNtd5708uIiXI5kdFjpF3WdvzT/yoSCkoG/8uGGtXMpfNp/gAH9xSNkF7xcQAAAAASUVORK5CYII="),
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAa0lEQVR4nM2TwQ7AIAhDW7P//+XuMoEo42bQk/Y1pogQ+1LY8wY+EhMkZXIbf6b+5y9vO88B+HOrqo5kWf0JTtLyDdey7+HmLh5DpsZYTQfPQlrLp/k7q4lb4m26u9u7BlyXsE9b1Do4AOAFm4BfO9B58fsAAAAASUVORK5CYII="),
        png("iVBORw0KGgoAAAANSUhEUgAAACkAAAAJCAYAAACvzAXAAAAAYklEQVR4nM2TwQ7AIAhDW7L//+Xu4NxkKkeBi8BrDAQgvGnwidlSuE0q6Z9K5xd89U4f/naQE4Ci7kiG3Z/g1t7VejRBBW5fzKWgAu9FviPv4idWBe6uu8p4d1yYr23MpfIbYjFmPcvW/84AAAAASUVORK5CYII=")
    ]
    private static let marks: [Int:UIImage] = [
        61:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAACSklEQVR4nO3cy03EQBAAURuRCTEQDfERDTEQizn1ZcSixfPp6lG9O/JKPcWu7bHPY7Hruq7VxzyO4zjP88w4bq+X7A+gv72uOlCU8/n2vuqQvx6/WkkWBDd9NWWX0/r4/jqOo05JFgQ3bRXRymlVKcmC4IavHno5LXpJFgQ3bNVUK6dFLcmC4LpXS/VyWrSSLAju9irZrZwWpSQLglt2NftZsXL/a9eSLQgOU1Dv//xdvxMtCC69oFG/luLvdyvJguDSCpp1nrFbSRYE54DgHBCcA4JzQHAOCM4BwaVfSQijnnqYdf8m6/NZEBymoHD3zP/ufaT/Wv35LAjOAcE5IDgHBOeA4BwQnAOCc0BwDgjOAcE5IDgHBOeA4BwQnAOCc0BwDgjOAcE5ILi0PQlxb3/0O0x3eaohWBBc+q6eWOmjduXsUk6wILj0gkLvyt+tnGBBcA4IzgHB3f4O2u1p6kB5y1WwILjuX3G7lEQrJ1gQ3LDzoKolUcsJFgQ3/EpClZLo5QQLgpt2LY5aUpVyggXBTb+aTSmpWjnBguCW3Q9qS3pk1nsIqpUTLAhu+R3VRyuZ/q6eLBYE54DgHBCcA4JzQHAOCM4BwWF2lvZqn5YYdT6UfQ3RguC2KSiMKim7nGBBcNsVFHqf4MsuJ1gQ3LYFBUoJd1kQHO7eCeXX0yi9eyEsCA5XUKhe0qhdRBYEhy0oVCtp9P47C4LDFxToJc3auWpBcGUKCrSSZu/5tiC4cgWF7JJWPS1hQXBlCwqj39j4rFV7wC0I7gc6j+vY1lTKCwAAAABJRU5ErkJggg=="),
        64:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAABt0lEQVR4nO3c0U3DMBQF0BSxElMwAvMxAlMwVPlAkUpUy3FK7Gs45wtFjdLmvRs7TsSyAAAAAAAAAAAAAMCyLMtl/eN6vV537XC5XOqfoqT1PD+d+3V41PNa0Y+3l107lDpAsn4qnafW8yxB4Z5bdyh1wLZj/luitr9/b1JqJChc8yxub2e8vn9+H+CPJ6l1DF/PS41Z3CSau7v1WrvtmNkT1fv3S1C4h7u5d0eVZout248er/cVQ4LCNd8HbW07pDar2W6vdXitg0vHq20/erySs2atEhTutBnVo53Yut9RR4/Xa3YqQeG63ZO03nGn6r1CIkHhut/Vn7Xqe5bRKyESFG7Yulh6kkYnZyVB4YaNQWmJqRn1fEuCwg0fg0pJWju210pC7XsYg7jr4dXso0rPa0YpvSsw+gmwBIWLfz/grFnf6LFlLwkKp0DhFChc9PX31m+NRbOMPSsJCqdA4RQo3BTX4VtHx6LZxp6VBIVToHAKFE6BwilQOAUKp0DhprknsBZHJAUKp0DhprgO37IWR5SpumlZxv/fgt4kKNxU3XRP7c3U2RKzJUEAAAAAAAAAAABAN1/8kep0bMWCkgAAAABJRU5ErkJggg=="),
        138:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAAC+ElEQVR4nO2d3XHcMAwGdRl3khpSTepLNakhtSQvRjKBjeGvyAX17ZvvPDqeiBUoiORdlxBCpOP3O6X/+7KiMaKft90NuAuLztfr9drdluv61x7jx9dvn77u2yuD4BxnkEWkj9BdJvn2ePzrvr0yCM4xBpUidXU7jNb2ePNlEBzECGeEWnO+//r539+jOSm6hxk12NqpHJSEY3JQiWi0NOt4dyGD4KTPQQZlFNeLzz2GDIJzTA6yyMtukkcGwTkmB3lG7+hXEeUeQwbBOSYHeXxEZjHKI4PgHGuQp2RUiV3GySA4x47iRrn7fqo0ejNkEBx1EBx1EJzHjOJqac09lkvuylUyCI4MemdVFbx29GbIIDgyqJO7c48hg+A83qDeUdsqZBCcxxq0eu5C6+jNkEFwHmdQrznegNGZqbXIIDiPM6iVyBzNzRbXdT3IoKwzTmUQnOMNmjVq62X0ODIITjqDavc92G3OLGQQnDQG0XYQaaW0J0+EDIKDN6g1l1BzT2lPnggZBAd7/S6ZMKtG1lqlnl2J0Aq75OBzUES0Y2Evu2p1pVGpDIKT1iBjNOLp1W0ZBEcdBEcdBEcdBEcdBAdbSTCyziWI5nD776FKQnLw90Gr56OVVi+0fn5U49M+CYeAN8iYVbWu/RzPaM3Pt19PVA8BP4ozdj0p7V2BN+vJrAyCow6Cow6CE47iolHL6nlo1Fk6q5BBcD4YVIrYbDM6syOD4Pw1iFY1fnruMWQQnOpa3GmRmQUZBOdNuYeNDIKDeR4kcz5HBsGpNuiutaG0HEhDBsHZloNGzaHmnt4rTbQKXAbBeWudLROtbKvd+cMfpxWqORGRSaXzYe/LIDjdOaj11+VHR2m7zOmdj1c6P7XHkUFwPkQj7b6EknN27bMtg+BganEeijmr8d9bBsEJo3NXLqKbc9d5ib63DIJTjNK7f0Xer9uhmuOZZZLWqCanOVqjikEpkqIVblmMiWi9wrReMWQQnGnRW6rFZTelltnnQQbB+QOttfdpt7pCBQAAAABJRU5ErkJggg=="),
        139:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAACq0lEQVR4nO3cW1LDMAyFYYdhJayB3cDy2A1sAbYCL6iTiCiSHdsR8H9vubTNTH0qX5KWAgAAAAAAAAAAAAAAAAAAAPwLn9+s7ezurr4AHFuuvoBerFQsyyLHre1l/Xpr+yokKLn7qy+glpcU7eXhcXNcb6+Scri9+pypiSJByaVP0E4LPjxfEiKeP942+/W2lSzr82bXJhKUXJpeXGttEZKMs6IJ1L3AUUhQctNrUK+k6MTo8/T5Vg2ykhetXaNrEglKbngNivbCojXFSkovXnKs80fVJBKUXPO3fVBL9FzW5vjoBAivV+ddh5Ucr4b1ThIJSq76W7aSsTpe1sdnJSYq2vurff2oJJGg5MxvNzpesVpQtuRoZ6/36f21lGL/UujenahNFAlK7vZtnp01Ft64wdL6ulazPs+qTcJLFAlK7t4br3j9/l4tMTpy76X3+0dnIKz1pdXxzQkkKLkfNcgb+XvjgF4tMzqSv9rOXNzudnSuUY+fSFByt/UgPYe22r95wU4vpJQyLjmzxle1ybTGObUzKVaNku+BBCX3Y0VV9yK8XoauXbPHFaN7YxbrLiDhJcmbeaAG/RKn1yxq132iLbT1Lp2zMxi9VnKt3l00OYIEJddt/by2FnnjHBG9F0C0ruD2uq9Of673vt66EQlKbliCRG2tGd3ivUR6dE3R+4U3txldcSVByXW/L270uKg2Oa29Resx1oMZF2/8uHnf6MoqCUouzfNBo55OqP28aAuvPd56DzcJSq5bgrz75bSG3/7d/b16faOf92l9XxKU3PCZhGjLvV2Q0dK8hLY+cTfrSblWJCi54eOg1f79C6hsubX373kj/6zJESQouWGtZ9Y/dERH7Ff/Y0grEoS5ftv/wXlIEAAAAAAAAAAAAAAAAAAAAADgz/sCos4EWnfrcl4AAAAASUVORK5CYII="),
        140:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAADNElEQVR4nO2dS1LrMBBFY8gC2AAzBuyENbMTBszYABtImZFSVKc6bUn9uXbuGb5HObalk2u1ZOV0IoQQQggh+2OpPgGLdV3XyOMvywJ9D56qT4Dc51x9AhrNnMvHa8rnoJpEg8CBNUjy8v3uerzfty/X40VBg8CBMygrexrtc1CziAaBA2eQxDt75HHRs4gGgXOOHqlbtO/87OyRaFlUfX9oEDjXDMruuc+fP3f/Pyp7tM+xsqjq/tAgcG6e4qJ7ruyp1dkjkVkkyb4/NAic8nGQNCcreyQyi9p5WVkZDQ0Cp9ygxqw58rt79HhoFQYaBE6ZQShPbRbV50mDwCnPIO/skf++9yyiQeDcGKT1mN6emN3z5HglKjuy7w8NAudqkDZinu2JWs+Oyh7t77yyyNtUq1JBg8A5a6tYvGcSozKh9UB5HVFV8qgandYONAic8HGQd7V69OnQO4uyKgw0CJy0SoK3OTIDtMxsf9d6/N4qDDQInPJa3CjVVeYsaBA44QZ5rTGoWqugkZVFNAgcd4Oq50+qmH061KBB4IRlEFpmRBGdRTQIHDeDHjV7JN5ZRIPAmTbIa0Xn3pFZ5GUSDQLHLYOq5nmiQKl20yBwhg2K6vHV7+N4V8lns4gGgTOdQVHZk71njpyRRZl5pUHgdO80kpU92nnNmmVdr1zD4IVlpHZeNAicZXQFZva4R1tB2sverpcGgZO+00jv50RXGNCvlwaBwwYChw0EDhsIHDYQOGwgcNhA4LCBwGEDgbN5p5Gjgn69NAicxZofmd0ZxHq3tJfo+SALr7fWtZ1LJDQInPCdRrbuL2D1JK81Clt/k8GaL/KugnOnkZ2yeVWP1yoX7bhWj63aO6j6t/NoEDjm97qcw89+e+EoM6oN+fRmZSsNAqd7ZWnU28waR3nfaPSbgAaBs3lsoa0nO0oPj0KrpGwd19EgcLpH59bKzEc3Ssua0ZWxNAic4fqWHNln166qsZ7KZG1xtJZIg8Bxe4tNq5Xt3axeUxpe1XcaBE74e6CjZjWyf7dUI9oUDRoETuqb1P+ZndH0JmtGtxcaBE6ZQRbeM6gWVYZY0CBCCCGEEELc+QPJkK1dsQSWLQAAAABJRU5ErkJggg=="),
        141:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAAEFElEQVR4nO2dvW0bQRCFjwYLEOBEDTB3aEAlKHEJ6sOx+1AJTlyCAYfK1YATAe6ADqgngnN8N7N/xzngfYnB4+7tkZ6Pc7u3u5omIYQQQgghhBBCCCGEEEIIIYQQ19ndquHj8Xhcen+32y1eG6vv1dsan259AWKZ/VoN2Yg/PPwoKm9h9b16YCumyaDkDDcIEW0j/s/d82K9w8PyeVl9r569LkYWw2RQcoZFiTXHM2Ztvv57Wnz/9ff3q8drzbLGRs8jg5LTPQdFzfEi2DOO1Y+aWpsDo3eJ8/Nd5mCcxzNJBiWnm0HRyELk//3yc7ncy6kcIt0aw+qjnodnUOtdosVeL87jmSSDktN8Fxft50TNsdy/fLtaD8dHEc2B3uex18k+B+4arUkyKDnFOYiNqdX2c5gJiDT860Vir3aBd5fpGW2v3yvHcpIMSk44B5WOqbEIZJFvf4ttO63GtBLNha3G2+9BBiXHzUGlY2qsv4LIYJHIOBt1eXxto1h7pcdLkUHJoQa1jqlZc0ojyuaiW+egWkr7a7Y/JIOSMzOolzml2P5A6/luhTWGPVdi4HvH/4MMSk7xSILXw/b6C54RaxnjjWDUno8ZAzNsbmWvlYM2wodBXu6pHZvKlkNYpONzR81i5awJrcig5DQ/Uc1ujndXZcf8eA6ZFsuxma72uP2Fwnn1PGij7FtzDyg1J9rDrn0CC+xdkpcj2N1VlNLcY03S86CN0ZyDPBOsWXiNyPn86/Wi/Nvj4eJ1dJYOYOe1vwxvj8/vx9/bMb8UUXOiuacWGZScaoNaR6sBjLERD+xvOitvzWPlWbnSMcfR5gAZlJxh64OiuQcRzSIbeIZEj3sm2fdr55b3QgYlZ7U1qgwW0V6ks/JglgtmueFpmiZuiNc+ciPet0Z5o9ZRZFBy9uixnkcUTm8gstjqgta50fNIOp3f64l7kV06h8H2s67fS87bt7D+l/08Z/NO5fG9aixuowzLQWyGpbcqYL7+5lSemfVhduXsH7Zux7bvzQd0c+Cs3btpmqbp/mWxmAzKzmxudtYnq73nEPRqnxFdN8RyD5BBySnOQeyujtErwm/9hLZX+6UmyqDk0PVBt5ph2srotau98HIPkEHJcVfYta4PAr2NGjUztHTVNoh+L1FzgAxKzuprVC21Eeutde09u4gR/fyl5gAZlJzinUZq90mofQLZmlN6U5prQO0+czIoOavt1cNY69l+KbXXX5trGDIoOd32LPX2xa7dy2eUYb2up1euYcig5Azf9RewJ4zZdgMGzNzRxlhkUHKGzUmwkcX2NK3dYb6VtffNrkUGJWe1maUs8vy/cjLmerz5d/rbDSJEiihZonand48shnjIICGEEEIIIYQQQgghhBBCCCGEEBvlPxLhllacML6nAAAAAElFTkSuQmCC"),
        142:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAACW0lEQVR4nO3dwVHDMBBGYZvJjVqogrqpglo4m5MyRsl6tUbS/kned4NhYhn54UQOzrIAAAAAAAAAAAAAAO5bswfg2bZtG/n467pK/w7esgeAY5fsAXiFfL1/pG4/uzAKEjetIOtI9Qr5/PkeMp7W7VvjnlUWBYkbVlB95FlHqlfI6APVe5Jojbvev1FFUZC4bgV5xVilZL8M8bZvFVbv36iiKEjc6YKixWSXcpY17rqsUUVRkLhwQeXIeNZiWtX711pUtCQKEtdcUF3OqxXjaS0qWhIFiXMLssrJLiZ6mWj2eK2ioiVRkDizIJVyel1QtR5n1v6U7URLoiBxNwVllzP4LQju9kbvZ7QkChKX/p6EYnY5ljKO7GepBQWJux4mWecelXKy3fm9r8tCQfKYIHFMkLiVc4+Weh4oSJzM66BWKq9PerP+olCQOCZIHBMkjgkSxwSJY4LEMUHiLmXVtF5RGH1dpL6y2Gr2CsSsFRVWsx8UEySOCRJ3XYt7tHPRaNnnnoKCxMmsZquUpLZaTkHibgrKOhfttv/n69FFZb3X3Dv3FBQkzjwHZZe0G8fd76v/f1AtWk5BQeLcZ3FeSbuf6z+643FN3V6U9T+qreUUFCSu+XWQVVKRXVQ27z4J0XIKChIXXkmoSyperajWYgru1fOkTq/F1UdEtKjd45wdwhSt94vrVUyNgsR1W82OFrX7Oe9x/zu0Q2fvWTqqmBoFiRt2Pcgrqmi4b3XHUcW3f3CvVe6bDYFPP8n+7IaG+3bz2Q2wpRfk4fODAAAAAAAAAAAAAAAA8HJ+ATtAaNp0D9vlAAAAAElFTkSuQmCC"),
        143:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAACW0lEQVR4nO3dS27CMBRG4aaiK+qSuq4uqSvqIB1dBoEoduLHufR8owqh1OL6x8QPeHuTJEmSJEkqtazrus5uxDPLsizPHs/W3qvee1xU7dzij4/P75ntuPv9+Sp6Xrb2nmWC4G7bB3r3iD1nE5GtvbVMENxDgsKoHtIqAdnaW8oEwVkgOAsEZ4HgLBDc7qe4vU8r1PuVbO0tZYLgHhK01+Oo9yvZ2lvLBMHdE9T6PfzI1R6erb1nmSC42+yVy9qVyGztvcoEwVkgOAsEZ4HgLBCcBYKzQHAWCM4Cwe2uB+m50XvDTRDc9ARRTytsjV4XitlzEwQ3LUGzVypLjV4H2r4uJghueIIou2VKzd7zbYLghidodo/MxgTBWSA4CwQ3fSaBLsayVmNn7dhoguAw90HUUwitk1N7PRMEt5ug2EEZs81R+bM9IcsphF5jzvb1K2WC4A7HoNZJohqVnNq93SYIrvhT3KsmiZqcYILgqu+DjpI0y9n/T01OMEFwl0+LbZNU69XGsFbJCSYI7vJc3HZMKpU1MaF3coIJgms2m13ac7LsJN0zKjnBBMG5olppbwYl3hkcg/4ZE3TSqCSZILj0Cbo6B3j1fqx3kkwQXPoEhdlzgb2SZILgXiZBoXZMar0y3DpJJgiuW4Koc27bHtxrj8VRkkqZILjuY9DodZ/aHay9dyudvZ7fk5DEsE9x2X67YXvd1kk6el4wQXDpT3lnOTVxdD2/JyEpCwRngeAsEJwFgsOc8qaa3V4TBDcsQdn2YlPaa4Lguv2aVJb1oEBtrwmSJEmSJKH8Ac5VQqcMj7YPAAAAAElFTkSuQmCC"),
        144:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAAD2ElEQVR4nO2dQW4bMQxF5Sa3CXqA3KSbAF30Fl33Fl4YyCY36QGCHKdwFy1hhDZNUuJovsf/7eLMjGSPnilxJLk1QgghhBBCCLkvdtUXPB6Px4sF7XblZd0DX9auALnO4+gFtDF/fn8NHRdl1LxsuWim0yBwug2SlmkZo3l5+nXx9cP+LVSOh275Xv2+//jWVd5sw2gQOMMxyMNqqdHzDvuYobrli7GH/eXjxVwp5/XjZ2vt3Dhdf13O0kbRIHAWM8gzx4o9+ryTSW8X/y+vS8v3zo/WT6MNk/OXNooGgZO+29HeW7SFWmZkiRppxR7BMtEySCPHVZlEg8AJxyAxx+sdZXl4fm+ttfb68e9va7zkYZnixa6Xp/a//M8mCdbr1nWl/vJ5jZpEg8Dp7sVZvSOhN7ZIi9UmWS3ZMk7MPJ0vx3++noyz5PXWrscmYTRmRqFB4HT34nTLrRpnoJI1qKo3R4PAKTMoixVrvOM1o+dHyWbFdbm9JtEgcLrHQVGs2GRdxzLLK9d7rnTqpV3GM0x6hdHnX1XQIHDc78XzDML13prXkq3zemOMV140RnhGZ+tlXScbi2gQOMMGRfGyv1Gycxu8cvX7ihqXrR8N2ijTDBKqTBK8jIZXbvZ4IWsSDdoo4buJbpIQNSpanyjRetOgjdFtkDBqkjDLKIvq8Y5H1CQaBE55Njs7su8dv4wyK3NgQYM2QvfTvqrnQkJvb8vKDVZlKKrJjodoEDjDsx+zJlX1+oTeuddRw3qz6VVPWmkQOGUz8a31OR7VRllkjRp9cuyVT4M2wmKrw6y1ntUtc5TeHFy2XjRoo0zfE6DKLKFqjoSmd4Wgh8wO4jhoI8DsqlFtVpZsJiNrUNYcgQaBs7pB1Tm9KFW5P49ecwQaBM7qBgleJmLt8dBscwQaBM5j7z5umtGWYu1WJXirE4TRudrZ6wl6Taww+vnSIHB22X3fNFXftUJ0B0dN9arrrDnWTNLRz5UGgXO2wi67x04Vlsmz9iPwVjeMjod6P1caBM7iOy56aHNmGeOBUg8aBM5qBo2aM2suw9rQIHBWj0FZxBxr5N7L7P0PotAgcHiDwOENAufmYpCAGjOqoUHg3JxBS43wUcdVNAgc3iBweIPAgYlBS8UAlKx0LzQInNUNqs6pCVsZJ9EgcMoMqppfd6sstXM+DQJn2CDU7/pZvbeqXyKzoEHgDP9+0ChVv2E3Wn6WpWay6pm6NAic1cdBs9HGrPWbDFY99Bx3GgTO8OqGW8PKXMx+/7oe1uoQGgTO7t4yAN5KvrXqYUGDCCGEEEIIIYQQQjbDX0+jWjyod5E5AAAAAElFTkSuQmCC"),
        145:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAADGklEQVR4nO3dMZITMRCFYQ/le2xERBFxjQ1IuAtH4C4kG+w1iCgiIk4yG7WraLurW1Jr3PL+X8pIFh4991ia8Z5OAAAAAAAAAAAAAIDbtt6G+77vmQPxbNvWPdZbVhn/h+yBINd5tINfv/9kjMMlM340SdLPUeP+8vnTUHsSVNxwgsSP569ZXf3n++vLlH5F9XGToOLSEjSLzHCZkb21SNeeWcnJRoKK4wQVxwkqrnwNEr21aNXaI0hQcd0JkpkrM1Rm9tEz9Og1NY+8D7KCMLryQYKKW6YGCV2LWtuthgQVl7YfpFeHV52xvXSi9So2+0EPKnxWqyXm57+/Tcd/e/o4aSS3ZSWKBBVnnsXexMjM7p2xrcnINjpuq31vokhQcVdnzdqz9xIjvBkYTUhrP/r4quMSVqJ0kkhQcZezFV31jc4Qa0ZaMz3ajxyn240eZ72ul8xoP95x1hoeCSru7CWnNQnR41pnrvc6Hq9d9OrT+v9YSdHJtY6z9rtIUHHhGuR9xmvev3ui/Uf1jjNau0bbU4MWddkPmr1Dml1Tou2z1uC8WtLL24ElQcWFd1R7a0rrVZz3urpd9DPe6ycqq7ZGkaDipt2TkDXDdD/Rflu/93jJuNcqOwkqLpyg3trTuqaVtaoc7bf39UZXNKLjJ0HFXRI06x7m1queWfcORPv1ap6uWdZxUd495ySoOLcGte5MWu1a2wu98ziabK+/rJ1XzVqJ8F6PBBXXvJIw63iPrFX1rhHqNa/e30kYXVNsrckkqDg3Qda+Retn96Pzrur0+8b3oAfh3pPgPYcTTViW1lqka88s0YRYV5Hck7Coqxrk3UOsr35m/5bOarzvWfr99N4/ElTcVYKsu+710w7W94rZzwlF752w9vpnPRWua4iulZo1Hv0JRYKKO+sz6T35ZdWk9/ZMqsVKkkW/36xmL+bqvjiLdabvxapFIuuXPrJEx8F9cYtZ7pdGLLNXCu6FBBW3fIKq1JhZSFBxnKDiOEHFpdWgVVe1q4+bBBW3zN8PEll//eRo/F4cAAAAAAAAAAAAAAAAwt4AFMsjc6syUCsAAAAASUVORK5CYII="),
        146:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAADCUlEQVR4nO2dUXLcIAxA7U5zgvZq7SHTq6UnaGc2X2RSdWVJILB2/d7f7hiDA29lZEy2DQAAAAAAAAAAAAAAAAAAACCf/ewGeLndbrfM8+37/hDX/uXsBsAxZUaRZUj2gLeErGIYBhXn6+oKNVOsAfv2mttUq76Ddi41C4OKM82gqCmWId9//u1tx916rfq0dq42C4OKk9brcmRFTek15KA9d7/3DvRoO2V9WUZhUHG6e9kyZtQUWV4r5z3OatdoeVkuyygMKk64V5s5ljG9psjy2fMfr4neclp5zaioSRhUHHdvSnN6jZH0/qb//vVyt9y3H3/ufq8dr9WntW80hkZNwqDimL2omZM9b0mYdxye38peW4Z526Uh/25ekzCoOGrvrTKnsToX15ujG73+qEkYVJz/eq2aOY3R+keXNHhjVPQuzzIJg4rzMXyteU41omb3JpfbyJbzK80ob7tkpqS171M/7NuGQeVJ06Q3VnlzbrNiYW9sstqh3SVGwaDi7NHY483q9s60vcy6q5R4DfsUQ/757EW7q8Og4oRjkNeQqElZz39GY1XWEnBi0EVQh6scgXJka887pAmzMxHZRLPio7HHAoOK4/7Bt2KENEUzSZ4vWs8sqsWeBgYVJzxMe2OTdpwVm1oOrOW+2ue31xdXeQ3riWzUhFkvPWBQcT66Pes5kDd2SDMamqFaNtky+mB9mqud0diUlUEgm/0gpN8qWSNamiA/t9giz9e+19a9WfSaY81zZs1/GhhUnOVrErQY5V0RasUiGbPk3Z9lwGwjGqxJeBJOXxcXNUrDMi3KLINYF/dkLF+bnWWMhow5Gr2xKPuJKWuzH5zT3w9qzDbLwmuUdryE94MuwmnvqGYboxkwi+j1847qk1JmnwQrZ+flYI+drvNJtDXZ7JNwUcrs1eM1ZvQthVG8hrJXz0WYlrKtsl+cVk8009A42EWL/eKuyPKdbc/es9Rr4mpTNDCoOCX2ht429s3WwKDilBglHvjfDQAAAAAAAAAAAAAAAAAAAAAAAODgHQLlTY3q8JuuAAAAAElFTkSuQmCC"),
        147:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAADX0lEQVR4nO2dy1UDMQxFJ5x0QB2s6L8EVtRBDWFlzsGJoo8lz7Pz7pagYeGLbHmkHAchhBByDpfsgLfb7WZ68OUSenYfPxpnFd7O/gPIc65ZgdrK/nr/cH3eaoAU3xtnNWgQOGGD+lxgNaf/vGaA18zdoEHguA3KWtGfP9/HcdAcDRoEjtmg7BUt5SCa8x8aBI5q0OiKbrmGRsSgQeCkVRJ6mjlWmHseQ4PAEQ3yrujemH5XpiE9R8ph2jlqF2gQOHcGWc2RjPHGIc+hQeAM7+KiOUA7H3nPT7vetNIgcMrOQVX0uW/3m1YaBM6fQd7dW9U9jjX3WH++ukk0CJzpOSha3X7VqjgNAgdmFzdqyK6G0SBwrii7t2g1W/v91aFB4EzLQd4cYb2R1cxb9fzToEHgDBuUfe+j5RZrFXx1cxo0CBy4c5D2LoNmTmP1GlyDBoEz3B/kfXfBGteKlLO8z0WFBoFjNqi/X6kiek5iJYGcwt8Op+o8M9r3E61ArL57a9AgcNLPQVUr+NUqCA0aBM7davPOP9De0ZbiWysC0jvfPbuZ06BB4KirTjv3ZE2tGo23KzQInLLVKnUbjBoZ7WJYtbpNg8BJnxfXkLoNtF2htNKjXQz9761mEg0CZ3gVodTwpPuf1SsPNAic8hvV2fF3uxeiQeBMf7O0MdpB18fdzZwGDQKnbBenze7JmnkavaFF3701aBA4aatIq5GhzO6RzkuoRtEgcNJ2cagrsKHtIlFrdDQInPJzUHRyY1WukuJq1e6sG2BvHBoEDlx/ULZp1uq4dD7S/gNYc1c0Dg0Cp8ygqnOPte9H69ibNXN1NA4NAuf0HBTdtXlnmXp7W2dNXtHi0CBw0g3yrpzsySPWe6dVqto0CJzTc5DGrF5U724r6xvEtAoGDQJn+jcRV9XaorkH5Z5KggaBA5uDvEZon+vJNt563vKaSoPAmTYv7uzZOd7nez9vNVyj383RIHDKc5A3R1Tnnqy4VYb15yIaBA5Md4N14mJPlpFRqg2jQeCEK7nee5azVzoa1tlDNAic0ysJ0dyzOtZaIQ0CJ2yQVA2Ovl+mxZXIupmN9hmNxunj8T5oMdL7g7Jn7Vhn+1hzl/YWjhVrnOhcvAYNAgf6jZYdGO2KoEGEEEIIecgvyXTlVw1qdI0AAAAASUVORK5CYII="),
        148:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAAEgklEQVR4nO2dW7bTMAxFXRZjgQnAyGAYMDKYAEym/FyxblWrR7JlRys5+6/Nw8klu7JkO9zaJu73+31XWzu43W63He182NEIGefj6gbEnJ+fv65uaityX6tNokHFWWaQNuf739+rmjqGt/tabRINKk66Qac3543/97XYJBpUnDSDrmKOZrVJNKg40wZd1RzNKpNoUHGGDaI5fbJNokHFCRtEc3xkmUSDiuM2iOaMMWsSDSoONIjm5DBqEg0qjmlQtjk/Pn2ZOr4ao3+PqEk0qDhPBq2OOd/+/Eo9326y5lZ4TaJBxVk+q0cQc6xOi0yb2zXfLMpR8/poUHFWzEnofi9iWL052e7ND6z9vN9Hjz8KGlScjBHVh8/WgyfmWL1C2Y5Mevf9w2fdPvo+sF/3hnbldTSoODMjqq21Z2PQk+V98hxPePezdR5taMdY13XtzuNoUHFGRlRba3avTGIMijka2d86Tve+NNrk0U6YlY8d1aujQcWJjKi21p7N0U+6/h4dh86DYpHVLop1ej99PtSL4/og0loLGOTtPaH9UEXBcR26EvCwHRlq9T718Za5767jYTvXB12UcC8OGRIt+kZ7ffqJ9uZjVh7k3V/jiJFc3XAFhisJ1gPS6Q2NNhFqF+VjCGt/6/jZXqAXGlSctGq29duuY1S0wuBtz8qjNNH9LazzdGIzVzecmeFanOB9kmfzH92eZtYAFLO8xnd6uYxBZ2a4Fhfd3xsTXmT+3Wo2yn+s8+rqud7fez/6OjvHMQadGc/qhtYaNgHVuqJ5CSIa01AMsXpjGuv+kCBcYXdSnv41rbnZKAZFTROsGGD1grxVbI03/4nmZ4FfFMagMzI8HmRt9z7Jwmxsmq0keK8T8aKiwDzozKSNB3nzgonZNg+xZ7Sm5h1/ilYWOhUWjgddAXcvzsI7R8FLdFaQPk4YNcuL1avNXudEg4ozPR6EzIlm+tZIpXc+nTA6kuqtKFixOBsaVJz0FXaj+RDKWyxmYxK6Dm/lZNUSVhpUnDSD0G/yaC8Lzf1G4zrWdgTKg1A1O2ueHA0qzrIYlDUuhOYOeD/r8+nr0dujcxNQ7OJ40ElJN8ib+Quj89NG8x9vbIpW41fV5mhQcbbHIFRrG13jKlgxDtUIUT6Exo9Yzb4o6QYJ0RV4CFQTi+YtlrkT18EVdldkmUGC7s2h+Wb6ODS+okdaHasNup+tdr1Ya1mj6PukQcVZbpBFZ7W2Nf/t5W+7d862/j7wrp+H86/6/2CtdwDRoOIcZpBgGRLtFVkmabwxCbWf9TZkVPmgQcU53KCjyV4Rlw0NKs5hBmXlDS/O31qze2loRVwVaFBxzN/b6AxTxK635O4i6+/x7o383X8LGlQc2GPJNunqeM0RaFBxYC/uKUOnSUNEzRFoUHEia1Rp0gCj5gg0qDgja1RpkoNZcwQaVJyZd5bSpA5Z5gg0qDgZa1RpUss3R6BBxclcYXdJk1aZI9Cg4qxY3XAJk1abI9Cg4qxc3dA16SysNkegQcXZNges2myZWXbNn6NBxfkHZYHyuKsFv2sAAAAASUVORK5CYII="),
        149:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAABmklEQVR4nO3cQU6DAABFQdB6bFce2xhcYSJJLYFSRn2zcmFN6eObWgnjNE3TENbT2U8gP7vMX3y8vZz5PLLw/Po+DEML4hUIVyBcgXAFwhUIVyBcgXAFwhUIVyBcgXAFwhUIVyBcgXAFwhUIVyBcgXAFwl1uf8s281Upt+hXE519HC0Id7cFLc+0cRzHNY9bXtl69qK042hBuN0Lms+4tWfa0vJx85n46CWpx9GCcJsXtPeMu2b+eY9akn4cLQhXIFyBcAXCFQj39S5u7WdO2Wbr69uCcJd7v//Pd3tf3xaEKxCuQLgC4QqEKxCuQLgC4QqEKxCuQLgC4QqEKxCuQLgC4QqEKxCuQLgC4QqEKxCuQLgC4QqEKxCuQLgC4QqEKxCuQLgC4QqEKxCuQLgC4QqEKxCuQLgC4QqE4+4y8lvvWXqUFoQrEK5AuNN/3/6VO88fpQXhDjs7lsu45uzF3LL2TolHLa0F4Q5fkL6QvY7++6kF4QqEKxCuQLgC4QqEKxCuQLgC4QqEKxCuQLgC4U7/f9Bf0afZ/9QnQzpa40VrY90AAAAASUVORK5CYII="),
        150:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAACbklEQVR4nO3c4ZGCMBCGYbmxDauwJ4uyJ6uwEO7XOjc4XLLZDXyE9/l3NyLg8rkkRi8XAAAAAACAWpN3g3me5x4HcjbTNFW99j+9DwQx19YNH7d75nGcxvP9cj2eBIlrTtAa7xUyqqx3GBIkLj1BduWcNUnL5Njr0JooEiQuPUHm7Hd5We8gJEjcsAV6vl9D9MFhCzSK4Qt09CQNX6Cjo0DiKJC4buOgkmhfaB1n7bXfViRI3G4JMrWfLJqsT3R77zdrTpIEids9QaOL9iwSJI4CiaNA4pp70JHntyK2Pm8SJK46QaOuKG09r+g4qna/JEicuwdlzUWp9bDa89pqLs/2Q4LEMZPgZAmwHlLqRfY41sUNigKJo0Di6EGNSr0o2nsMCRLnTlB0tb7a+MdEzyv7OAwJEledIHuP3WtNQC/R81r2ouX/o8dFgsS5Z7NLV0bpvdw7Ej87EiSOcVCSXnd/JEhcMUHe3rP8m14UQ4LEpfWgvUfgW2mdcWjdjgSJW01Q1mxsCb3ofyRIHOOgRrU9he8HDe4rQa3jnlqMi3xIkLhr9POd2ivdu5+tkhQ9/7VeFO09dlwkSNynB3nHO7U9wzueWj5uqyR5j8+bkNbnJ0HiGAcFra1pyFrDQYLEkaAkvXokCRJHgcRRIHGfHtR7zbTqmmyjev4kSNy19wg9a64u+3caap8v+vpEtydB4uTGQVutgShR6ZkkSBwFEkeBxMn1oGzenqO2QpYEiRs2QUe7W1tDgsRRIHEUSNzpC/S43eXu3P46fYHUDXsX56WaIhIkjgKJo0DiZL6Do/rL9nt/T4kEAQAAAACk/AI7JRLEEv5mBAAAAABJRU5ErkJggg=="),
        151:png("iVBORw0KGgoAAAANSUhEUgAAAGgAAABoCAYAAAAdHLWhAAAB0ElEQVR4nO3d3VHDMBBFYYtJQ5RCKxRCK5SSkswLy2QcEmPL8p5lzvfEAz/SXO0uCUGZJkmSJEmSJEmS6No8z3P2IrZorbWer6+235fsBei5S3zQeTCHO/rgV9mvFQT3c4yiN9NOVpyk3tnzy/ctsV8rCO7u+Dw6WdfP96ELeX37WK5j+l7H0CNO368VBHdZ/5SxsionxM9ZVlKsa3QlrbGC4O4qiH6iqtvaMawgOAOCMyC41d+Uznqc8N8fB+3dnxUEZ0BwBgT35/5O79VbVdmPFQRnQHAGBLe5r1fp3Y9UW78VBGdAcAYEt7ufV+vl1dYbrCA4A4IzILju57fovZ2+vjVWEJwBwRkQ3GF/Y6H1etp69rKC4AwIzoDgDn/NWXbvD9VnT7CC4AwIzoDghr3uOWsWLVWdPcEKgjMgOAOCG/6f1FmzqPrsCVYQnAHBGRDcaVc9Zd2J0yv7JhQrCM6A4AwI7vTrBqvMouzZE6wgOAOCMyC4tCtvqbOIMnuCFQRnQHAGBJd+7TplFtFmT7CC4AwIzoDg0mdQoL+HQhYrCM6A4AwIDtFnb2W9MxZt9gQrCM6A4AwIDtVvb539jsG02ROsIEmSJEmSJEmS1OkLoP8lv0i+vC8AAAAASUVORK5CYII=")
    ]

    private static func multiply(_ image: UIImage,_ rgb: Int) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size:image.size,format:format).image { ctx in
            let rect = CGRect(origin:.zero,size:image.size)
            image.draw(in:rect)
            rgba(rgb).setFill()
            ctx.fill(rect,blendMode:.multiply)
            image.draw(in:rect,blendMode:.destinationIn,alpha:1)
        }
    }
    static let blueStars = strips.map { multiply($0,0x5cc8ff) }
    static let redStars = strips.map { multiply($0,0xff4040) }
    private static let shadows = rims.map { multiply($0,0x606060) }
    private static let tinted = ArtworkCache(megabytes:3)

    static func plate(_ r: CGRect,_ tint: Int,card: Bool = false) {
        let i = card ? 0:1
        func paint(_ image: UIImage,_ rect: CGRect) {
            if rect.width == image.size.width { image.draw(in:rect); return }
            // Only the horizontal middle stretches. Keep the six-unit ends.
            let strips: [(Int,Int,CGFloat,CGFloat)] = [(0,6,0,6),(6,21,6,rect.width-12),(27,6,rect.width-6,6)]
            for (x,w,start,width) in strips {
                let crop = image.cgImage!.cropping(to:box(CGFloat(x),0,CGFloat(w),34))!
                UIImage(cgImage:crop).draw(in:box(rect.minX+start,rect.minY,width,34))
            }
        }
        paint(shadows[i],r)
        paint(rims[i],r.offsetBy(dx:2,dy:-2))
        // Cropping a tinted UIImage's CGImage loses the deferred tint.
        // Bake the color into the pixels before slicing the middle strip.
        let fill = tinted.image("\(i):\(tint)") { multiply(fills[i],tint) }
        paint(fill,r)
    }

    static func heading(_ title: String) {
        let glyphs = title.unicodeScalars.compactMap { metrics[Int($0.value)] }
        var x = 240-CGFloat(glyphs.reduce(0) { $0+$1[3] })/2
        for g in glyphs {
            let source = box(CGFloat(g[0]),CGFloat(g[1]),CGFloat(g[2]),19)
            if let glyph = sheet.cgImage!.cropping(to:source) {
                UIImage(cgImage:glyph).draw(at:CGPoint(x:x+CGFloat(g[4]),y:6.5))
            }
            x += CGFloat(g[3])
        }
    }

    static func label(_ name: String,_ center: CGPoint,width: CGFloat = 94,outline: Int? = nil) {
        let text = FieldType.bitmap(name.uppercased())
        let scale = min(1,width/text.size.width)
        let w = text.size.width*scale, h = text.size.height*scale
        let rect = box(center.x-w/2,center.y-h/2,w,h)
        if let outline {
            let ink = text.withTintColor(rgba(outline),renderingMode:.alwaysOriginal)
            for d: CGFloat in [-0.6,0.6] {
                ink.draw(in:rect.offsetBy(dx:d,dy:0))
                ink.draw(in:rect.offsetBy(dx:0,dy:d))
            }
        }
        text.draw(in:rect)
    }

    // The captured opening roster has different half-star totals from
    // several of the older community teams. These are display values only.
    static let opening: [Int:(Int,Int)] = [
        61:(7,8),64:(8,8),138:(8,8),139:(6,6),140:(7,7),141:(7,7),142:(8,8),143:(7,7),
        144:(8,8),145:(7,7),146:(7,8),147:(8,8),148:(7,7),149:(7,8),150:(8,8),151:(7,7)
    ]
    // The picker always shows the fixed opening roster. Saved and edited
    // rosters still calculate their own ratings on the matchup screen.
    private static var ratingsByID = opening
    static func ratings(_ team: School) -> (Int,Int) {
        if let rating = ratingsByID[team.id] { return rating }
        let chart = DepthChart(Campus.roster(team.id))
        let rating = (chart.rating(offense:true),chart.rating(offense:false))
        ratingsByID[team.id] = rating
        return rating
    }

    static func draw(_ team: School, name: String, mark: UIImage?, rect: CGRect, rating: (Int,Int)) {
        plate(rect,team.color,card:true)
        let center = CGPoint(x:rect.midX,y:rect.minY+12.24)
        let image = marks[team.id] ?? mark
        image?.draw(in:box(center.x-7.9104,center.y-7.9104,15.8208,15.8208),blendMode:.normal,alpha:0.70)
        let r = 255-((team.trim>>16)&255), g = 255-((team.trim>>8)&255), b = 255-(team.trim&255)
        let outline = r*r+g*g+b*b <= 10000 ? team.color:team.trim
        label(name,center,outline:outline)
        blueStars[rating.0].draw(at:CGPoint(x:rect.minX+11.8,y:rect.minY+18))
        redStars[rating.1].draw(at:CGPoint(x:rect.minX+54.2,y:rect.minY+18))
    }
}

extension Desk {
    func teamGrid(_ members: [School],title: String,conference: String?,page: Int = 0,
                  current: Int? = nil,back: @escaping ()->Void,
                  done: @escaping (Int)->Void) {
        screen(TeamCardArt.background)
        let shown = Array(members.dropFirst(page*16).prefix(16))
        let group = box(190,32,103.125,34), arrow = box(8,232,33,34)
        // Keep a 1456 × 819 backing surface on all devices. The reference
        // frame spans 390 of 393 points vertically, centered in the viewport.
        // The layer's contentScaleFactor can be 1 even on a Retina screen.
        let n: CGFloat = 91
        let fit = MenuCanvas.Layout.teamFit
        let firstRow = conference == nil ? 55:75
        func fitted(_ rect: CGRect) -> CGRect {
            box(240+(rect.minX-240)*fit,135+(rect.minY-135)*fit,rect.width*fit,rect.height*fit)
        }
        func button(_ name: String,_ rect: CGRect,_ action: @escaping ()->Void) -> UIButton {
            let b = UIButton(type:.custom)
            b.frame = fitted(rect)
            b.accessibilityLabel = name
            b.addAction(UIAction { _ in Audio.shared.cue("click",0.18); action() },for:.touchUpInside)
            b.addAction(UIAction { [weak b] _ in b?.backgroundColor = UIColor.white.withAlphaComponent(0.19) },for:[.touchDown,.touchDragEnter])
            b.addAction(UIAction { [weak b] _ in b?.backgroundColor = .clear },for:[.touchDragExit,.touchUpOutside,.touchCancel,.touchUpInside])
            board.addSubview(b)
            return b
        }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let size = CGSize(width:16*n,height:9*n)
        let art = UIGraphicsImageRenderer(size:size,format:format).image { output in
            let cg = output.cgContext
            cg.interpolationQuality = .none
            cg.setShouldAntialias(false)
            cg.scaleBy(x:n/30,y:n/30)
            rgba(TeamCardArt.background).setFill()
            cg.fill(box(0,0,480,270))
            TeamCardArt.heading(title)
            if let conference {
                TeamCardArt.plate(group,0xb59e65)
                TeamCardArt.label(conference,CGPoint(x:242.5,y:49),width:96)
            }
            TeamCardArt.plate(arrow,TeamCardArt.background)
            TeamCardArt.arrow.draw(in:box(9.5,232,32,32))
            for (i,team) in shown.enumerated() {
                let count = min(4,shown.count-4*(i/4))
                let x = 25+55*(4-count)+110*(i%4)
                let rect = box(CGFloat(x),CGFloat(firstRow+38*(i/4)),106,34)
                let name = team.nfl ? (NFL.clubs[team.id]?.team.team ?? team.name):team.name
                let rating = TeamCardArt.ratings(team)
                TeamCardArt.draw(team,name:name,mark:mark(team.id),rect:rect,rating:rating)
                let b = button(name,rect) { done(team.id) }
                b.tag = team.id
                b.accessibilityValue = "Offense \(Double(rating.0)/2), defense \(Double(rating.1)/2)"
                if team.id == current { b.accessibilityTraits.insert(.selected) }
            }
        }
        #if DEBUG && targetEnvironment(simulator)
        // A white plate can leave a working but invisible conference label.
        let sample = art.cgImage!.cropping(to:box(606,115,250,55))!
        let flags = CGBitmapInfo.byteOrder32Big.rawValue | CGImageAlphaInfo.premultipliedLast.rawValue
        let colors = CGContext(data:nil,width:250,height:55,bitsPerComponent:8,bytesPerRow:1000,
                               space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:flags)!
        colors.draw(sample,in:box(0,0,250,55))
        let bytes = colors.data!.assumingMemoryBound(to:UInt8.self)
        var goldPixels = 0, letters = 0
        withExtendedLifetime(colors) {
            for i in stride(from:0,to:55000,by:4) {
                if bytes[i] == 181 && bytes[i+1] == 158 && bytes[i+2] == 101 { goldPixels += 1 }
                if min(bytes[i],bytes[i+1],bytes[i+2]) > 240 { letters += 1 }
            }
        }
        if conference != nil {
            precondition(goldPixels > 5500 && letters > 50,"Missing conference plate or title")
        } else {
            precondition(goldPixels < 100,"Unexpected conference plate on the NFL grid")
        }
        #endif
        let surface = UIImageView(image:art)
        surface.frame = fitted(board.bounds)
        surface.layer.magnificationFilter = .nearest
        surface.layer.minificationFilter = .nearest
        board.insertSubview(surface,at:0)
        if let conference {
            let tab = button(conference,group,back)
            tab.accessibilityHint = "Change conference"
        }
        _ = button("arrow.left",arrow,back)
        if shown.isEmpty { text("NO SCHOOLS FOUND",box(40,105,400,30)) }
        func show(_ index: Int) {
            self.teamGrid(members,title:title,conference:conference,page:index,current:current,
                          back:back,done:done)
        }
        if members.count > 16 {
            if page > 0 { key("PREV",box(80,232,85,28)) { show(page-1) } }
            text("\(page+1) / \((members.count+15)/16)",box(182,232,116,27))
            if (page+1)*16 < members.count { key("NEXT",box(317,232,85,28)) { show(page+1) } }
        }
    }
}

private enum ExhibitionArt {
    static let title = UIImage(data:Data(base64Encoded:"iVBORw0KGgoAAAANSUhEUgAAAGkAAAATCAYAAACTOyOdAAAA1ElEQVR42u1ZQQ7DIAwj0/7/Ze+yXlBQY5JtTWdfKhUMTY1JEDbeADBYmFmauzN/BfdX8e5wH0O4PCRSAzwdOyJgXZtegbC9LZqYfcCy3Mp4vZicccPzzuPJSQ1gK+Ujq+Pok+G6liL67nIr4/XG2PlXqzY5qVNOEvIAAMb10Xwtkb6dX6ZtL1JASKQPuKnFdseUl3dxBytOpHA6nioc/rVwuKNb2FxTebyQkzodZpnEN6ufOXxWrDYmH5x9e1W8Z32YeeWkTk7SfdJ1uXJSA0ikBngBRhe2NW/npLsAAAAASUVORK5CYII=")!)!
    static let buttons = ["iVBORw0KGgoAAAANSUhEUgAAAEoAAAAiCAYAAAD4d09GAAAAoUlEQVR42u3asQ3DIBRF0fcoPFA2ggUySxaAjTJQGtzEDrZ+YpeRfG8FojuC6mPt6r130ZptS1IC6XeLiSOk6XZHSNLr+VjXaX8IUmyRJCnnzJM7KIF0EgoCoIACCiiggCKggAIKKKCAAoqAAgoooIACioACCqg/ghrHyFdvtPA4AK21ohNk25sbVUpBJUCS3r9ZGKt/r7X2+R+1bChGkqQZ6a0qX/4GEdQAAAAASUVORK5CYII=","iVBORw0KGgoAAAANSUhEUgAAAEoAAAAiCAYAAAD4d09GAAAAg0lEQVR42u3asQ0CMRBFwb8OKIjGqIXGKIjEREirs08iIEHMi+wNR868ifTN6n2Yc04cDaaq+n1A2nc0qT64XG+Ekjwf9+VlDUhrO4uB5bNAgQIFChQoUAIFChQoUKBACRQoUKBAgRIoUKBA/RBU/0b+93YWlVjSOKtvtIzjQCtSkrwARUAdPtZFqXgAAAAASUVORK5CYII=","iVBORw0KGgoAAAANSUhEUgAAACEAAAAiCAYAAADRcLDBAAAAiUlEQVR42u3YsRGAIAwF0P8pHMiNYAFncQHYyIFssBIxR2u4834qOIq8S6oPYarWWuFUJAkAYRag78cRYFm3zwHnsbdzsI8eANsnAECM0XUNtsJswHAdQgghhBBCCCGEEEIIIcSvEX0884qB7MNPztl9CiT5mkRKyR3QUvmsKFhKef4n7ssMAABc+JgqX5DZI1IAAAAASUVORK5CYII=","iVBORw0KGgoAAAANSUhEUgAAACEAAAAiCAYAAADRcLDBAAAAbklEQVR42u3YsQ2AMBBD0fgKBmIxZmExBqI5CoR0hFBiUfyrkjR+itI4rTHn6FpkZtpCJdV9uAGjPNWDaV4+B+zb+riRcALecuIPDxMECBAgQIAAAQIECBAgbIhaz1w18NbK3YW4b+Yxqurur4EDbzYdPhQ1wN8AAAAASUVORK5CYII="].map { UIImage(data:Data(base64Encoded:$0)!)! }
}

extension Desk {
    // rm_options_exh has its own controls. Keep the full settings menu
    // available on the title screen without crowding the exhibition room.
    func exhibitionOptions() {
        screen()
        photo(ExhibitionArt.title,box(187,7,105,19))
        func button(_ x: CGFloat,_ y: CGFloat,_ label: String,_ action: @escaping ()->Void) -> UIButton {
            let i = label.isEmpty ? 2:0
            let art = ExhibitionArt.buttons[i]
            let b = UIButton(type:.custom)
            b.frame = CGRect(origin:CGPoint(x:x,y:y),size:art.size)
            b.setBackgroundImage(art,for:.normal)
            b.setBackgroundImage(ExhibitionArt.buttons[i+1],for:.highlighted)
            b.addAction(UIAction { _ in Audio.shared.cue("click",0.18); action() },for:.touchUpInside)
            board.addSubview(b)
            if label.isEmpty {
                photo(FieldArt.graphic("arrowL"),box(2,0,32,32),b)
            } else {
                let v = FieldType.label(label)
                v.center = CGPoint(x:38,y:16)
                v.isAccessibilityElement = false
                b.addSubview(v)
            }
            return b
        }
        for x in [CGFloat(140),320] { photo(FieldArt.graphic("badge"),box(x,8,20,20)) }
        let weather = bound(prefs.exhibitionWeather ?? 0,0,3)
        let light = bound(prefs.exhibitionLight ?? 0,0,4)
        let rows = ["WEATHER","DRIVE\nDIRECTION","KICKOFF\nRETURNS","QUARTERS","TIME OF\nDAY"]
        let values = [
            ["RANDOM","SUN","RAIN","SNOW"][weather],
            ["RIGHT","LEFT","BOTH"][bound(prefs.scheme,0,2)],
            prefs.returns ? "ON":"OFF",
            String(prefs.minutes)+(prefs.minutes == 1 ? " MIN":" MINS"),
            ["RANDOM","DAY","AFTERNOON","EVENING","NIGHT"][light]
        ]
        for i in rows.indices {
            let x: CGFloat = i < 2 ? 230:231
            let y = CGFloat([46,88,128,170,212][i])
            let lines = rows[i].components(separatedBy:"\n")
            for (j,line) in lines.enumerated() {
                let v = FieldType.label(line)
                v.frame.origin = CGPoint(x:x-10-v.bounds.width,y:y+16+CGFloat(j*14-lines.count*7))
                board.addSubview(v)
            }
            let b = button(x,y,values[i]) {
                switch i {
                case 0: self.prefs.exhibitionWeather = (weather+1)%4
                case 1: self.prefs.scheme = (self.prefs.scheme+1)%3
                case 2: self.prefs.returns.toggle()
                case 3: self.prefs.minutes = self.prefs.minutes%3+1
                default: self.prefs.exhibitionLight = (light+1)%5
                }
                self.savePrefs(); self.exhibitionOptions()
            }
            b.accessibilityLabel = rows[i].replacingOccurrences(of:"\n",with:" ")
            b.accessibilityValue = values[i]
        }
        button(10,232,"") { self.exhibition() }.accessibilityLabel = "arrow.left"
    }
    func options(_ back: @escaping ()->Void) {
        let c = menuPage("OPTIONS",topBack:true,back:back)
        let titles = ["QUARTER","DIFFICULTY","DEFENSE","PASS STYLE","DRAG TO RUN","KICK RETURNS","WEATHER","NAMES","REPLAYS","VIBRATION","GAME SPEED","HELP"]
        let yn = { (b: Bool) in b ? "ON":"OFF" }
        let values = ["\(prefs.minutes) MIN",["EASY","NORMAL","HARD","EXTREME"][prefs.difficulty],yn(prefs.defense),prefs.extended ? "EXTENDED":"ORIGINAL",yn(prefs.steer),yn(prefs.returns),["CLEAR","RAIN","SNOW","NIGHT"][prefs.weather],yn(prefs.labels),prefs.replayTitle.replacingOccurrences(of:"EVERY\nPLAY",with:"ALL"),yn(prefs.vibration),prefs.slow ? "SLOW":"NORMAL","CONTROLS"]
        for i in titles.indices {
            let x = CGFloat(i/6)*224+17, y = CGFloat(i%6)*31+34
            c.label(titles[i],x,y+8,8,white,.left,limit:109)
            let b = c.key(values[i],box(x+115,y,93,24),0x2466a9) {
                switch i {
                case 0: self.prefs.minutes = self.prefs.minutes%3+1
                case 1: self.prefs.difficulty = (self.prefs.difficulty+1)%4
                case 2: self.prefs.defense.toggle()
                case 3: self.prefs.extended.toggle()
                case 4: self.prefs.steer.toggle()
                case 5: self.prefs.returns.toggle()
                case 6: self.prefs.weather = (self.prefs.weather+1)%4
                case 7: self.prefs.labels.toggle()
                case 8: self.prefs.cycleReplay()
                case 9: self.prefs.vibration.toggle()
                case 10: self.prefs.slow.toggle()
                default: self.guide(0) { self.options(back) }; return
                }
                self.savePrefs(); self.options(back)
            }
            b.accessibilityValue = values[i]
            b.accessibilityLabel = titles[i]
        }
        c.label("DRIVE DIRECTION",17,231,8,white,.left,limit:109)
        c.key(["RIGHT","LEFT","BOTH"][bound(prefs.scheme,0,2)],box(132,223,93,24),0x2466a9) {
            self.prefs.scheme = (self.prefs.scheme+1)%3
            self.savePrefs(); self.options(back)
        }
        c.label("STADIUM PULSE",241,231,8,white,.left,limit:109)
        c.key(yn(prefs.stadiumPulse != false),box(356,223,93,24),0x2466a9) {
            self.prefs.stadiumPulse = self.prefs.stadiumPulse == false
            self.savePrefs(); self.options(back)
        }
    }
    func guide(_ page: Int,_ back: (() -> Void)? = nil) {
        let topics = ["PASSING","RUNNING","BEFORE THE SNAP","COVERAGES","AFTER THE SNAP","KICKING","DYNASTY","QB CAREER"]
        let copy = [
            ["Touch the field to snap and drop back.","Hold and pull against the drive to aim.","Pull farther to lead a deeper route.","Tap a second finger for bullet or lob.","Lift to pass. Pull back to the start","and release for a quarterback keeper."],
            ["Touch the circled back for a handoff.","Your runner goes forward automatically.","Flick up or down to juke, back to stutter.","Flick forward to dive. Time it at contact","to truck a defender in front of you.","Enable DRAG TO RUN in Options to steer."],
            ["Tap CALL to set a coverage.","SHOW cycles through blitz, Cover 2,","Cover 3 and no disguise.","The QB sees the look you show. Your DBs","need time to get back to their real spots.","Tap a circled defender to start the play."],
            ["Cover 0: man coverage and extra rush.","Cover 1: man with one deep safety.","Cover 2: two deep, watch the middle.","Cover 3: three deep, protect the flats.","Prevent: keep the play in front of you.","Tap a call to close the coverage row."],
            ["Drag anywhere to move your defender.","Double tap in flight to jump for the ball.","Double tap to dive at a runner.","A missed dive leaves you on the turf.","Tap SWITCH to cycle nearby defenders.","A second finger can switch as you run."],
            ["Punts, field goals and extra points","use the same taps. Tap to set power.","Release to start the rush. Tap to aim","before a defender blocks the kick.","After a punt, tap a player to pursue.","On returns, follow the red ring."],
            ["Play or simulate one week at a time.","Recruit weekly. Higher interest helps.","Host a visit at home from week five.","Train players and watch their GPA.","Upgrade facilities with coaching credits.","Use the portal before Signing Day."],
            ["Create a high school quarterback.","Play ten senior games to draw attention.","Yards, scores and accuracy raise grades.","Visit up to three colleges, one per week.","A strong game helps you earn offers.","Choose your school on Signing Day."]]
        let c = menuPage("HOW TO PLAY") { if let back { back() } else { self.home(3) } }
        c.outline(topics[page],box(27,43,426,170))
        for (j,line) in copy[page].enumerated() {
            c.label(line.uppercased(),240,60+CGFloat(j)*25,9,white,limit:404)
        }
        c.key("PREV",box(100,230,80,29)) { self.guide((page+topics.count-1)%topics.count,back) }
        c.label("\(page+1) / \(topics.count)",240,241)
        c.key("NEXT",box(300,230,80,29)) { self.guide((page+1)%topics.count,back) }
    }
    func credits() {
        let c = menuPage { self.home(self.activeTab) }
        c.isAccessibilityElement = true
        c.accessibilityLabel = "Credits, John Jailbreak"
        c.art { p in
            p.step(box(42,90,396,90),white)
            p.step(box(44,92,392,86),MenuCanvas.navy)
            p.rect(box(189,84,102,13),MenuCanvas.navy)
            p.label("CREDITS",240,86,10)
            p.label("JOHN JAILBREAK",240,128,21,MenuCanvas.yellow)
        }
    }
    func trophies() {
        let c = menuPage("TROPHY ROOM") { self.home(3) }
        c.outline("RECORDS",box(18,46,444,170))
        var rows = [String]()
        for (i,slot) in slots.enumerated() {
            guard let p = slot?.program else { continue }
            let mode = p.career ? "CAREER":"DYNASTY"
            rows.append("SLOT \(i%5+1)   \(mode)   \(p.team.name)   \(p.record)   \(p.totals.yards) PASS YDS")
            rows += p.history
            if p.signed != 0 { rows.append("SIGNED WITH "+Campus.team(p.signed).name) }
        }
        if rows.isEmpty {
            c.label("START A DYNASTY OR CAREER TO SET RECORDS",240,126,8,MenuCanvas.secondary)
        } else {
            let list = scroll(box(24,55,432,156),rows.count)
            for (i,r) in rows.enumerated() { text(r.uppercased(),box(0,26*CGFloat(i),432,25),8,r.contains("CHAMPIONS") ? gold:white,list) }
        }
    }
    func slotPage(_ senior: Bool,_ manage: Bool = false) {
        let title = manage ? "SAVES & BACKUPS" : (senior ? "QB CAREER":"DYNASTY")
        let c = menuPage(title) { self.home(self.activeTab) }
        c.key("DYNASTY",box(80,31,150,23),senior ? c.base:sand) { self.slotPage(false,manage) }
        c.key("CAREER",box(246,31,150,23),senior ? sand:c.base) { self.slotPage(true,manage) }
        for row in 0..<5 {
            let i = row+(senior ? 5:0), y = CGFloat(row)*32+62
            let p = slots[i]?.program
            let desc = p.map { "\($0.team.name.uppercased())  \($0.record)  Y\($0.year)  \($0.stageTitle)" } ?? "EMPTY · NEW GAME"
            let w: CGFloat = manage ? 284:440
            let logo = p.flatMap { mark($0.school) }
            c.tile("Slot \(row+1) "+desc,box(19,y,w,26),fill:i == current ? 0x2466a9:c.base,art:{ pen in
                pen.label(String(row+1),16,9,9,MenuCanvas.yellow)
                if let p { pen.mark(p.team,logo,box(32,3,20,20)) }
                pen.label(desc,57,9,8,white,.left,limit:w-63)
            }) { self.openSlot(i) }
            if manage {
                if p != nil {
                    c.key("EXPORT",box(310,y,76,26)) { self.exportSave(i) }
                    c.key("RESET",box(393,y,67,26),0x96313a) {
                        self.notify("Reset slot \(row+1)?","This erases this save on this device.","Reset") {
                            do {
                                try self.storage.remove(i); self.slots[i] = nil; self.slotPage(senior,true)
                            } catch { self.notify("RESET FAILED",error.localizedDescription) }
                        }
                    }
                } else {
                    c.key("IMPORT",box(310,y,150,26)) { self.importIndex = i; self.importCareer = senior; self.loadPicker() }
                }
            }
        }
        if manage { c.label("HEISMAN 27 JSON · IMPORT INTO AN EMPTY SLOT",240,244,8,MenuCanvas.secondary) }
        else { c.key("SAVES & BACKUPS",box(149,231,185,29)) { self.slotPage(senior,true) } }
    }
    func debugLogPage() {
        let c = menuPage("EXPORT DEBUG LOG") { self.home(3) }
        let stats = GameDiagnostics.shared.summary()
        c.outline("THIS SESSION",box(18,43,444,67))
        let counts = [stats.events,stats.plays,stats.slow,stats.errors]
        for (i,name) in ["EVENTS","PLAYS","GAPS > 50 MS","ERRORS"].enumerated() {
            let x = CGFloat(75+i*110)
            c.label(String(counts[i]),x,60,14,MenuCanvas.yellow)
            c.label(name,x,85)
        }
        let status = stats.memoryOnly ? "STORAGE ERROR · SAVE BEFORE QUITTING":"RECENT SESSIONS · SAVED ON THIS DEVICE"
        c.label(status,240,130,9,stats.memoryOnly ? MenuCanvas.yellow:MenuCanvas.secondary)
        c.label("PLAYS, CONTROLS, FRAME TIMING, SETTINGS AND DEVICE DETAILS",240,152,8,white,limit:452)
        c.label("NO PLAYER NAMES OR SAVES. NOTHING IS SENT AUTOMATICALLY.",240,171,8,white,limit:452)
        c.key("SAVE TO FILES",box(124,192,232,34),MenuCanvas.yellow,11,ink:0x141414) { self.exportDebugLog() }
        c.key("CLEAR LOG",box(350,235,112,26),0x383a40) {
            self.notify("CLEAR DEBUG LOG?","Remove all local log history and restart the counters? Your saves and exported files will stay intact.","Clear") {
                do {
                    try GameDiagnostics.shared.clear()
                    self.removeLogCopy()
                    self.recordEnvironment()
                    self.debugLogPage()
                } catch {
                    GameDiagnostics.shared.failure("log.clear",error)
                    self.notify("CLEAR FAILED","Some log files could not be removed.")
                }
            }
        }
        c.label("HEISMAN 27 \(GameDiagnostics.version) · BUILD \(GameDiagnostics.build)",185,244,8,MenuCanvas.secondary)
    }
    private var logFolder: URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("NativePassLogExport",isDirectory:true)
    }
    func removeLogCopy() {
        if FileManager.default.fileExists(atPath:logFolder.path) {
            do { try FileManager.default.removeItem(at:logFolder) }
            catch { GameDiagnostics.shared.failure("log.cleanup",error) }
        }
        logPicker = nil
        logFile = nil
    }
    func prepareDebugLog() throws -> UIDocumentPickerViewController {
        removeLogCopy()
        GameDiagnostics.shared.event("EXPORT","format=txt")
        let file = try GameDiagnostics.shared.export(to:logFolder)
        let picker = UIDocumentPickerViewController(forExporting:[file],asCopy:true)
        picker.delegate = self
        logPicker = picker
        logFile = file
        return picker
    }
    func exportDebugLog() {
        guard presentedViewController == nil, logPicker == nil else { return }
        do { present(try prepareDebugLog(),animated:true) }
        catch {
            GameDiagnostics.shared.failure("log.export",error)
            notify("EXPORT FAILED","Check free space on this device and try saving the log again.")
        }
    }
    func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
        if controller === logPicker {
            GameDiagnostics.shared.event("EXPORT","cancelled")
            removeLogCopy()
        }
    }
    func exportSave(_ i: Int) {
        let u = storage.exportURL(i)
        let picker = UIDocumentPickerViewController(forExporting:[u],asCopy:true)
        present(picker,animated:true)
    }
    func loadPicker() {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes:[.json],asCopy:true)
        picker.delegate = self; present(picker,animated:true)
    }
    func documentPicker(_ controller: UIDocumentPickerViewController,didPickDocumentsAt urls: [URL]) {
        if controller === logPicker {
            GameDiagnostics.shared.event("EXPORT","copies=\(urls.count)")
            removeLogCopy()
            return
        }
        guard let url = urls.first, slots[importIndex] == nil else { return }
        do {
            let slot = try Storage.decode(Data(contentsOf:url),career:importCareer)
            try storage.replace(slot,importIndex); slots[importIndex] = slot; slotPage(importCareer,true)
        } catch { GameDiagnostics.shared.failure("save.import",error); notify("IMPORT FAILED","Choose a Heisman 27 or NativePass JSON save for the selected mode.") }
    }
    func openSlot(_ i: Int) {
        current = i; prefs.slot = i; savePrefs()
        if let slot = slots[i] {
            program = slot.program
            if let game = slot.match, program.next != nil { loadGame(resume:game) }
            else { hub() }
        } else {
            isSenior = i >= 5; setupName = isSenior ? "Alex King":"Coach"; starCount = 3
            newSchool = isSenior ? 10001:141; favorite = 64; setupProgram()
        }
    }
    func setupProgram() {
        let t = Campus.team(newSchool)
        screen(); header(isSenior ? "CREATE YOUR QB":"NEW DYNASTY") { self.slotPage(self.isSenior) }
        frame(isSenior ? "QUARTERBACK":"HEAD COACH",box(23,45,207,146))
        key(setupName,box(39,65,175,33),blue,10) {
            let d = UIAlertController(title:self.isSenior ? "Quarterback name":"Coach name",message:nil,preferredStyle:.alert)
            d.addTextField { $0.text = self.setupName; $0.autocapitalizationType = .words }
            d.addAction(UIAlertAction(title:"Cancel",style:.cancel))
            d.addAction(UIAlertAction(title:"Save",style:.default) { _ in
                let n = String((d.textFields?.first?.text ?? "").prefix(26)).trimmingCharacters(in:.whitespaces)
                if !n.isEmpty { self.setupName = n }; self.setupProgram()
            }); self.present(d,animated:true)
        }
        if isSenior {
            key("STARS   \(starCount)",box(39,109,175,27),sand) { self.starCount = self.starCount%5+1; self.setupProgram() }
            key("DREAM  "+Campus.team(favorite).name,box(39,145,175,27)) {
                self.pick(false,"DREAM SCHOOL",back:self.setupProgram) { self.favorite = $0; self.setupProgram() }
            }
        } else { text("BUILD YOUR PROGRAM\nRECRUIT A CLASS\nWIN THE NATIONAL TITLE",box(30,106,193,69),8,dim) }
        frame(isSenior ? "HIGH SCHOOL":"SCHOOL",box(248,45,207,146))
        logo(t.id,box(325,55,52,50))
        text(t.name.uppercased(),box(257,106,190,20),11)
        text(t.state+" · "+(isSenior ? t.mascot:t.conference),box(253,125,198,14),8,dim)
        key("CHANGE TEAM",box(272,147,159,28)) {
            self.pick(self.isSenior,"SELECT SCHOOL",back:self.setupProgram) { self.newSchool = $0; self.setupProgram() }
        }
        key("START",box(154,218,172,34),sand,12) {
            self.program = Program(school:self.newSchool,name:self.setupName,stars:self.starCount,favorite:self.favorite)
            self.save(); self.hub()
        }
    }
    func pick(_ hs: Bool,_ title: String,level: String = "FBS",back: @escaping () -> Void,done: @escaping (Int)->Void) {
        screen(); header(title,back)
        let all = hs ? Campus.schools:Campus.colleges.filter { $0.level==level }
        if !hs {
            for (i,div) in ["FBS","FCS","D2"].enumerated() {
                key(div,box(82+CGFloat(i)*110,32,101,31),level==div ? sand:nil) {
                    self.pick(false,title,level:div,back:back,done:done)
                }
            }
        }
        var groups = [String](), seen = Set<String>()
        for t in all {
            let name = hs ? t.state:t.conference
            if seen.insert(name).inserted { groups.append(name) }
        }
        if hs { groups.sort() }
        let cols = hs ? 8:4
        let w: CGFloat = hs ? 56:110, h: CGFloat = hs ? 26:36
        let y: CGFloat = hs ? 34:75
        let list = scroll(box(8,y,464,225-y),(groups.count+cols-1)/cols,h)
        for (i,g) in groups.enumerated() {
            let row = i/cols, n = min(cols,groups.count-row*cols)
            let x = (464-w*CGFloat(n))/2+CGFloat(i%cols)*w
            key(g,box(x+3,CGFloat(row)*h,w-6,h-5),nil,8,list) {
                let members = all.filter { hs ? $0.state == g:$0.conference == g }
                let groups = { self.pick(hs,title,level:level,back:back,done:done) }
                if hs { self.highSchoolList(members.sorted { $0.name < $1.name },g,0,back:groups,done:done) }
                else { self.teamGrid(members,title:title,conference:g,back:groups,done:done) }
            }
        }
        key("SEARCH ALL",box(155,232,163,28)) {
            let a = UIAlertController(title:"Find a school",message:nil,preferredStyle:.alert)
            a.addTextField { $0.placeholder = "School or mascot" }
            a.addAction(UIAlertAction(title:"Cancel",style:.cancel))
            a.addAction(UIAlertAction(title:"Search",style:.default) { _ in
                let query = a.textFields?.first?.text ?? ""
                let found = (hs ? Campus.schools:Campus.colleges).filter { ($0.name+" "+$0.mascot+" "+$0.abbr).localizedCaseInsensitiveContains(query) }
                let groups = { self.pick(hs,title,level:level,back:back,done:done) }
                if hs { self.highSchoolList(found.sorted { $0.name < $1.name },"SEARCH",0,back:groups,done:done) }
                else {
                    self.teamGrid(found.sorted { $0.name < $1.name },title:title,conference:"SEARCH",
                                  back:groups,done:done)
                }
            })
            self.present(a,animated:true)
        }
        key("RANDOM",box(367,232,98,28),sand) { if let s = all.randomElement() { done(s.id) } }
    }
    func highSchoolList(_ all: [School],_ group: String,_ page: Int,back: @escaping () -> Void,done: @escaping (Int)->Void) {
        screen(); header(group,back)
        if all.isEmpty { text("NO SCHOOLS FOUND",box(25,100,430,48)) }
        for (i,t) in all.dropFirst(page*12).prefix(12).enumerated() {
            let r = box(13+CGFloat(i%3)*153,34+CGFloat(i/3)*48,146,41)
            let b = key("",r,nil,8,nil) { done(t.id) }
            logo(t.id,box(6,6,29,29),b)
            text(t.name.uppercased(),box(39,5,100,16),8,white,b)
            text(t.state+" "+t.mascot,box(38,22,102,13),7,dim,b)
            b.accessibilityLabel = t.name
        }
        if page>0 { key("PREV",box(80,232,85,28)) { self.highSchoolList(all,group,page-1,back:back,done:done) } }
        text("\(page+1) / \(max(1,(all.count+11)/12))",box(182,232,116,27))
        if (page+1)*12<all.count { key("NEXT",box(317,232,85,28)) { self.highSchoolList(all,group,page+1,back:back,done:done) } }
    }
    private func selectLeague(_ league: ExhibitionLeague) {
        if league == .nfl && Audio.shared.enabled { CollegeAudio.preloadCatalog(nfl:true) }
        exhibitionLeague = league
        teams = league.matchup
        kits = [1,0]; stadiumID = 1
        rosters = teams.map(Campus.roster)
        let saved = UserDefaults.standard.integer(forKey:league.stadiumKey)
        venue = league.venue(saved,neutralCount:Self.neutralNames.count)
    }

    func exhibition(_ fresh: Bool = false) {
        Audio.shared.college.enter(.menu)
        if fresh {
            linked = false; humans = [true,false]
            selectLeague(.college)
            ballKind = bound(UserDefaults.standard.integer(forKey:"ball"),0,5)
        }
        let nfl = exhibitionLeague == .nfl
        let highMode = exhibitionLeague == .highSchool
        screen(MenuCanvas.navy)
        text(nfl ? "NFL EXHIBITION":"EXHIBITION GAME",box(60,4,360,25),16)
        if nfl {
            for side in 0...1 {
                let division = Campus.team(teams[side]).conference.uppercased()
                text(division,box(side == 0 ? 77:307,31,96,11),7,dim)
            }
        } else {
            for x in [CGFloat(80),378] { photo(FieldArt.graphic("badge"),box(x,8,21,21)) }
        }
        let previews = nfl ? nil:uniforms().previews
        for i in 0...1 {
            let x: CGFloat = i == 0 ? 11:409
            text("P\(i+1)",box(x,34,63,15))
            key(humans[i] ? "HUMAN":"CPU",box(x,49,63,31)) { self.humans[i].toggle(); self.exhibition() }
            key("CHANGE\nTEAM",box(x,89,63,31)) {
                let choose: (Int) -> Void = { id in
                    self.teams[i] = id; self.kits[i] = 1-i
                    self.rosters[i] = Campus.roster(id); self.exhibition()
                }
                if nfl { self.nflPicker(i,choose) }
                else {
                    let heading = highMode ? "EXHIBITION GAME":(i == 0 ? "EXHIBITION - AWAY":"EXHIBITION - HOME")
                    self.pick(highMode,heading,back:{ self.exhibition() },done:choose)
                }
            }
            let roster = key("ROSTER",box(x,129,63,31)) { self.rosterPage(i,false) }
            if !humans[i] {
                roster.isEnabled = false; roster.fill = 0x211f1f; roster.rim = 0x404040
                roster.layer.shadowOpacity = 0
            }
            let t = Campus.team(teams[i])
            let cx: CGFloat = i == 0 ? 124:356
            panel(box(cx-38,140,76,21),0x1b2839)
            panel(box(cx-45,147,90,7),0x1b2839)
            let pose = previews?[i] ?? NFLArt.preview(t.id,kits[i])
            photo(pose,box(cx-56,43,111,111),flip:i==1)
            let name = nfl ? NFL.clubs[t.id]!.team.team:t.name
            text(name.uppercased(),box(i==0 ? 9:256,164,218,23),16)
            for row in 0...1 {
                let attack = row != i
                let rating = DepthChart(rosters[i]).rating(offense:attack)
                let y = CGFloat(191+14*row)
                text(attack ? "OFFENSE":"DEFENSE",box(i==0 ? 37:365,y-6,78,13),8,white,nil,i==0 ? .right:.left)
                let stars = FieldArt.graphic("star_rating_b",rating)
                let format = UIGraphicsImageRendererFormat(); format.scale = 1
                let tinted = UIGraphicsImageRenderer(size:stars.size,format:format).image { ctx in
                    let rect = CGRect(origin:.zero,size:stars.size)
                    stars.draw(in:rect)
                    rgba(attack ? 0x60c7ff:0xff4040).setFill()
                    ctx.fill(rect,blendMode:.multiply)
                    stars.draw(in:rect,blendMode:.destinationIn,alpha:1)
                }
                photo(tinted,box(i==0 ? 121:318,y-4,41,9),flip:i==1)
            }
        }
        frame("UNIFORMS",box(184.5,41,111.5,55))
        for i in 0...1 {
            let choices = Campus.team(teams[i]).kits
            let order = (i==0 ? [1,0]:[0,1]) + Array(2..<choices.count)
            let selected = order.firstIndex(of:kits[i]) ?? 0
            let raw = choices[kits[i]]
            let number = raw.count > 10 ? raw[10]:kits[i]
            let name = number == 0 ? "HOME":(number == 1 ? "AWAY":"ALT\(number-1)")
            let x = CGFloat(213+53*i)
            key(name,box(x-19.5,49,39,31)) {
                self.kits[i] = order[(selected+1)%order.count]; self.exhibition()
            }
            for j in order.indices {
                let dx = CGFloat(j)*3 - CGFloat(order.count-1)*1.5
                panel(box(x+dx-0.75,i==0 ? 88:86,1.5,1.5),j==selected ? white:0)
            }
        }
        frame("BALL \(ballKind+1)",box(198,112,87,48))
        let ball = key("",box(208,120,70,31)) {
            self.ballKind = (self.ballKind+1)%6; UserDefaults.standard.set(self.ballKind,forKey:"ball"); self.exhibition()
        }
        photo(FieldArt.graphic("ball"+String(ballKind+1)),box(15,5,40,20),ball)
        symbol("xmark",10,232) { self.home(self.activeTab) }
        symbol("wrench.fill",50,232) { self.exhibitionOptions() }
        let name = neutralName ?? venue.map { Campus.team($0).name } ?? "HOME"
        let city = highMode ? "GENERIC":(name.count>12 ? String(name.prefix(11))+".":name)
        let stadium = key("STADIUM\n"+city.uppercased(),box(191,232,103,31)) {
            self.stadiumPicker(self.neutralName != nil)
        }
        if highMode { stadium.isEnabled = false; stadium.fill = 0x211f1f; stadium.rim = 0x404040; stadium.layer.shadowOpacity = 0 }
        key("SWITCH TO\n"+exhibitionLeague.next.title,box(304,232,110,31)) {
            self.selectLeague(self.exhibitionLeague.next)
            self.exhibition()
        }
        symbol("arrow.right",439,232) { self.newGame() }
    }
    func uniforms() -> FieldArt {
        let sets = (0...1).map { i -> [Int] in
            let choices = Campus.team(teams[i]).kits
            return choices[bound(kits[i],0,choices.count-1)]
        }
        return FieldArt(kits:sets,ballKind:ballKind)
    }
    static let neutralNames = [
        "68 Ventures Bowl",
        "Alamo Bowl",
        "Arizona Bowl",
        "Armed Forces Bowl",
        "Army vs Navy (neutral-site rivalry)",
        "Army-Navy Game",
        "Atlantic Coast Conference Championship Game",
        "Bahamas Bowl",
        "Big 12 Conference Championship Game",
        "Big Ten Conference Championship Game",
        "Birmingham Bowl",
        "Boca Raton Bowl",
        "Cactus Bowl",
        "Camellia Bowl",
        "Celebration Bowl",
        "Cheez-It Bowl",
        "Citrus Bowl",
        "College Football Playoff National Championship",
        "Cotton Bowl Classic",
        "Cure Bowl",
        "Duke's Mayo Bowl",
        "Famous Idaho Potato Bowl",
        "Fenway Bowl",
        "Fiesta Bowl",
        "First Responder Bowl",
        "Florida vs Georgia (neutral-site rivalry)",
        "Frisco Bowl",
        "Frisco Football Classic",
        "Gasparilla Bowl",
        "Gator Bowl",
        "Guaranteed Rate Bowl",
        "Hawaii Bowl",
        "Holiday Bowl",
        "Independence Bowl",
        "LA Bowl",
        "Las Vegas Bowl",
        "LendingTree Bowl",
        "Liberty Bowl",
        "Mid-American Conference Championship Game",
        "Military Bowl",
        "Music City Bowl",
        "Myrtle Beach Bowl",
        "Neutral Site",
        "New Mexico Bowl",
        "New Orleans Bowl",
        "Oklahoma vs Texas (Red River Rivalry)",
        "Orange Bowl",
        "Peach Bowl",
        "Pinstripe Bowl",
        "Poinsettia Bowl",
        "Pop-Tarts Bowl",
        "Puerto Rico Bowl",
        "Quick Lane Bowl",
        "ReliaQuest Bowl",
        "Rose Bowl Game",
        "Southeastern Conference Championship Game",
        "Sugar Bowl",
        "Sun Bowl",
        "Texas Bowl"
    ]
    var neutralName: String? {
        guard let value = venue, value < 0, Self.neutralNames.indices.contains(-value-1) else { return nil }
        return exhibitionLeague == .nfl ? "Super Bowl":Self.neutralNames[-value-1]
    }
    func stadiumPicker(_ neutral: Bool) {
        let nfl = exhibitionLeague == .nfl
        let preference = exhibitionLeague.stadiumKey
        screen(0x0b3069)
        let heading = text(neutral ? "NEUTRAL SITE":"STADIUM",box(12,3,456,32),21)
        heading.layer.shadowColor = UIColor.black.cgColor
        heading.layer.shadowOffset = CGSize(width:1,height:2)
        heading.layer.shadowOpacity = 1; heading.layer.shadowRadius = 0
        let field = UITextField(frame:box(-6,39,142,30))
        field.font = pixel(10); field.textColor = .white; field.backgroundColor = rgba(0x0c3772)
        field.layer.cornerRadius = 3
        field.attributedPlaceholder = NSAttributedString(string:neutral ? "Search venues":(nfl ? "Search NFL teams":"Search schools"),attributes:[.foregroundColor:rgba(0xaac7ed)])
        field.autocorrectionType = .no; field.autocapitalizationType = .none
        field.leftView = UIView(frame:box(0,0,5,12)); field.leftViewMode = .always
        field.layer.borderColor = UIColor.white.cgColor; field.layer.borderWidth = 1.5
        field.clearButtonMode = .whileEditing; field.returnKeyType = .done
        field.addAction(UIAction { [weak field] _ in field?.resignFirstResponder() },for:.editingDidEndOnExit)
        board.addSubview(field)
        func highlight(_ button: Tile,_ selected: Bool) {
            button.fill = selected ? white:0x0b3069
            for case let label as UILabel in button.subviews { label.textColor = rgba(selected ? 0x0b3069:white) }
            button.accessibilityTraits = selected ? [.button,.selected]:.button
            button.setNeedsDisplay()
        }
        let home = key("Home team",box(141,39,88,30),nil,9) {
            self.venue = nil; self.stadiumID = 1; UserDefaults.standard.removeObject(forKey:preference)
            self.exhibition()
        }
        highlight(home,venue == nil)
        let schools = key(nfl ? "Teams":"Schools",box(234,39,70,30),nil,9) { self.stadiumPicker(false) }
        let sites = key("Neutral site",box(310,39,109,30),nil,9) { self.stadiumPicker(true) }
        highlight(schools,!neutral); highlight(sites,neutral)
        key("Done",box(424,39,62,30),nil,9) { self.exhibition() }
        let desc = text("",box(-5,71,490,16),7,0xbdd9f8)
        func hint(_ name: String?,_ site: Bool) -> String {
            let stadium = name.map { "Playing at "+$0+(site ? " (neutral site).":".") } ?? "Playing at the home team's stadium (P2)."
            return stadium + (neutral ? " Pick a neutral venue.":(nfl ? " Pick an NFL team.":" Pick a school."))
        }
        desc.text = hint(neutralName ?? venue.map { Campus.team($0).name },neutralName != nil)
        let list = scroll(box(-7,91,494,157),0)
        list.keyboardDismissMode = .onDrag
        var entries = [(Int,String)]()
        if nfl {
            entries = neutral ? [(-1,"Super Bowl")]:NFL.clubs.values.map {
                ($0.team.teamUid,$0.team.team)
            }.sorted { $0.1 < $1.1 }
        } else if neutral {
            // Change presentation order only. Negative IDs are persisted by
            // the original array index on devices with existing selections.
            entries = Self.neutralNames.enumerated().map { (-$0.offset-1,$0.element) }
            if let i = entries.firstIndex(where:{ $0.1 == "Neutral Site" }) {
                let generic = entries.remove(at:i)
                entries.insert(generic,at:0)
            }
        }
        else { entries = Campus.colleges.map { ($0.id,$0.name) }.sorted { $0.1 < $1.1 } }
        var buttons = [Tile]()
        let empty = text(neutral ? "No matching venues.":(nfl ? "No matching teams.":"No matching schools."),box(10,12,474,27),8,dim,list)
        func filterVenues(_ raw: String) {
            let query = raw.trimmingCharacters(in:.whitespacesAndNewlines)
            var n = 0
            for (i,b) in buttons.enumerated() {
                let entry = entries[i]
                var words = entry.1
                if nfl, let club = NFL.clubs[entry.0] {
                    words += " "+club.team.code+" "+(club.team.stadiumOverride ?? "")
                }
                b.isHidden = !query.isEmpty && !words.localizedCaseInsensitiveContains(query)
                if !b.isHidden {
                    b.frame = box(2+CGFloat(n%3)*165,2+CGFloat(n/3)*39,160,34)
                    n += 1
                }
            }
            list.contentOffset = .zero; list.contentSize = CGSize(width:494,height:CGFloat((n+2)/3)*39+4)
            empty.isHidden = n != 0
        }
        for (id,name) in entries {
            let b = key("",box(0,0,160,34),nil,8,list) { [weak self,weak list] in
                guard let self = self, let list = list else { return }
                self.venue = id; self.stadiumID = 1
                UserDefaults.standard.set(id,forKey:preference)
                for case let button as Tile in list.subviews {
                    let selected = button.tag == id
                    if button.accessibilityTraits.contains(.selected) != selected { highlight(button,selected) }
                }
                if home.accessibilityTraits.contains(.selected) { highlight(home,false) }
                desc.text = hint(name,neutral)
            }
            b.tag = id; b.accessibilityLabel = name
            if id > 0 { logo(id,box(7,7,20,20),b) }
            else if nfl { photo(NFLArt.image("Logos/Midfield/NFL.png"),box(7,7,20,20),b) }
            let icon = id > 0 || nfl
            let label = text(name,box(icon ? 32:9,2,icon ? 122:142,30),8,white,b,.left)
            label.numberOfLines = 2
            highlight(b,id == venue)
            buttons.append(b)
        }
        field.addAction(UIAction { [weak field] _ in filterVenues(field?.text ?? "") },for:.editingChanged)
        filterVenues("")
    }
}
