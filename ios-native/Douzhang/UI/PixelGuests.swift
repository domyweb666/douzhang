import SwiftUI

private typealias Art = Tokens.TribeArt

extension TribeBuilt {
    /// 地上這一樣畫哪張圖：湊出來才想得到的有自己的圖，其他照那條線的第幾棟
    var sprite: PixelSprite {
        craft.map { PixelArt.craft($0) } ?? PixelArt.thing(god, tier: tier)
    }
}

/// 擺在部落裡的一樣東西：第幾位客人的、擺在哪。
struct PixelGoody: Equatable {
    var who: Int
    /// 中心在寬的幾成
    var share: Double
    /// 往下挪一點
    var isLow: Bool
}

/// 客人留下的東西怎麼擺。最新的 goodyMost 樣，後排、前排輪流放，後排滿了都放前排，不佔地塊。
/// 第幾樣就固定在哪個位子，多一樣的時候前面的不會跟著搬家；放滿了才從最舊的位子換掉。
enum PixelGoodies {
    static func back(_ list: [Int]) -> [PixelGoody] {
        row(list, isBack: true)
    }

    static func front(_ list: [Int]) -> [PixelGoody] {
        row(list, isBack: false)
    }

    private static func row(_ list: [Int], isBack: Bool) -> [PixelGoody] {
        let shares = isBack ? Art.goodyBack : Art.goodyFront
        return list.indices.suffix(Art.goodyMost).compactMap { index -> PixelGoody? in
            let spot = slot(index % Art.goodyMost)
            guard spot.isBack == isBack, shares.indices.contains(spot.place) else { return nil }
            return PixelGoody(
                who: list[index],
                share: shares[spot.place],
                isLow: spot.place % 2 == 1
            )
        }
    }

    /// 第幾個位子在哪一排的第幾個。
    private static func slot(_ seat: Int) -> (isBack: Bool, place: Int) {
        let paired = Art.goodyBack.count * 2
        guard seat < paired else { return (false, seat - Art.goodyBack.count) }
        return (seat % 2 == 0, seat / 2)
    }
}

extension PixelFieldGrid {
    /// 第 seat 位等著的客人左邊在第幾格
    func guestCol(_ seat: Int, width: Int) -> Int {
        let shares = Art.guestShares
        return col(shares[min(max(0, seat), shares.count - 1)], width: width)
    }

    /// 客人點得到的框（點）。只從最後一排地的腳下面算到底邊：泡泡疊到地上的那截不算，
    /// 才不會擋到點地；左右撐到手指點得到
    func guestFrame(_ seat: Int) -> CGRect {
        let wide = PixelArtSpirits.villager.width
        let line = foot(row: rows - 1)
        let left = CGFloat(guestCol(seat, width: wide) * unit) / scale
        let body = CGFloat(wide * unit) / scale
        let reach = max(body, Art.touchSide)
        return CGRect(
            x: left + (body - reach) / 2,
            y: CGFloat(line) / scale,
            width: reach,
            height: CGFloat(max(0, heightPx - line)) / scale
        )
    }

    func isGuest(_ point: CGPoint, count: Int) -> Bool {
        (0 ..< max(0, count)).contains { guestFrame($0).contains(point) }
    }

    /// 一樣東西左邊在第幾格：中心對在寬的幾成，不出界
    func goodyCol(_ goody: PixelGoody, width: Int) -> Int {
        let left = TribeRule.whole(Double(cols) * goody.share) - width / 2
        return min(max(0, left), max(0, cols - width))
    }

    /// 讀屏念「擺在部落裡的」那一塊：地平線下面、第一排地上面
    var goodyFrame: CGRect {
        rect(
            x: 0,
            y: horizonPx - Art.goodySink * unit,
            cols: cols,
            rows: Art.goodySink * 2
        )
    }
}

extension PixelFieldPainter {
    /// 後面那排在地塊之前畫，前面那排在地塊之後畫，前後才對
    func drawGoodies(
        isBack: Bool,
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        let list = isBack ? PixelGoodies.back(goodies) : PixelGoodies.front(goodies)
        let line = isBack
            ? grid.horizonPx + Art.goodySink * grid.unit
            : grid.heightPx - Art.goodyFoot * grid.unit
        for goody in list {
            let sprite = PixelArt.goody(goody.who)
            let low = goody.isLow ? Art.goodyStep * grid.unit : 0
            let col = grid.goodyCol(goody, width: sprite.width)
            stage.stamp(sprite, &context, col: col, foot: line + low)
        }
    }
}

extension PixelFolkPainter {
    /// 客人站著等，頭上一顆泡泡一上一下；村民出門時只站著，沒有泡泡
    func drawGuests(beat: Int, _ context: inout GraphicsContext, stage: PixelStage) {
        let looks = PixelArtFolk.looks.count
        for (seat, who) in guests.prefix(Art.guestShares.count).enumerated() {
            let sprite = PixelArt.folk(who, pose: .walk, looks: looks)
            let col = grid.guestCol(seat, width: sprite.width)
            stage.stamp(sprite, &context, col: col, foot: grid.frontFoot)
            guard outing == nil else { continue }
            let bubble = PixelArtTrek.meal
            let lift = sprite.height + Art.askLift + (beat + seat) % 2
            stage.stamp(
                bubble,
                &context,
                col: col + (sprite.width - bubble.width) / 2,
                foot: grid.frontFoot - lift * grid.unit
            )
        }
    }

    /// 不是蓋在地上的那種拜：光點從營火上面往天空飄
    func drawSkySparks(
        _ rises: [Int],
        _ context: inout GraphicsContext,
        stage: PixelStage
    ) {
        let spark = PixelArtSmalls.spark
        let left = (grid.cols - Art.skySparkWide) / 2
        let room = Art.skySparkWide - spark.width
        for (index, rise) in rises.enumerated() {
            let col = left + room * index / max(1, rises.count - 1)
            let lift = Art.skySparkLift + (index % 2) * Art.sparkStep + rise
            stage.stamp(spark, &context, col: col, foot: grid.frontFoot - lift * grid.unit)
        }
    }
}
