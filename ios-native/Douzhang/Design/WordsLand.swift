import Foundation

/// 迷霧地圖的字：動靜、腳印、走到一格看到什麼、底板那一行、讀屏。風景的句子在 WordsLandLines.swift。
/// 只講村民做了什麼、霧裡看得到什麼，不催、不評價。
enum WordsLand {
    static let home = "家。火一直都在。"
    static let cloud = "雲太厚了，現在還過不去。"
    static let whole = "看整張"
    static let wholeTitle = "整張地圖"

    static func bioName(_ bio: LandBio) -> String {
        switch bio {
        case .meadow: "草地"
        case .river: "河邊"
        case .forest: "森林"
        case .mountain: "山上"
        }
    }

    static func sign(_ sign: LandSign) -> String {
        switch sign {
        case .smoke: "那邊在冒煙。"
        case .glow: "那邊有一點一點的光。"
        case .sound: "那邊有聲音，斷斷續續的。"
        case .shadow: "霧裡有個很大的影子。"
        }
    }

    /// 「東北邊」。east 往東是正的、south 往南是正的；兩個都是 0 就是原地。
    static func heading(east: Int, south: Int) -> String {
        let side = east > 0 ? "東" : east < 0 ? "西" : ""
        let polar = south < 0 ? "北" : south > 0 ? "南" : ""
        return side.isEmpty && polar.isEmpty ? "旁邊" : "\(side)\(polar)邊"
    }

    /// 從家算起在哪一邊。偏得不多的只講一個方向，跟腳印同一個分法。
    static func side(_ spot: LandSpot) -> String {
        let isWide = abs(spot.x) * 2 >= abs(spot.y)
        let isTall = abs(spot.y) * 2 >= abs(spot.x)
        return heading(east: isWide ? spot.x : 0, south: isTall ? spot.y : 0)
    }

    // MARK: 底板那一行

    /// 選了一格講那格的動靜、還要走幾格、配什麼剛好；沒選講亮著的格子或可以點。
    static func status(_ shot: TripSnapshot) -> String {
        guard let target = shot.target else { return waiting(shot) }
        if let guest = shot.news[target] {
            return WordsGuest.goal(guest, spot: target)
        }
        let head = shot.signs[target].map { sign($0) } ?? "往這邊走。"
        let far = shot.far ?? 1
        let way = far > 1 ? "還要走 \(far) 格。" : "這趟就會到。"
        return head + way + (shot.matches[target].map { match($0) } ?? "")
    }

    private static func waiting(_ shot: TripSnapshot) -> String {
        if let lit = shot.news.keys.first {
            let count = shot.news.count
            return (count == 1 ? side(lit) : "") + WordsGuest.litCells(count)
        }
        if shot.edge.isEmpty {
            return cleared(shot)
        }
        if shot.hasFood {
            return WordsSpend.foodReady
        }
        return shot.trips > 0
            ? "點霧裡的一格，決定往哪走。不點，他們自己挑。"
            : "四周都是霧。點一格，或直接開始。"
    }

    /// 人還少、沒有推車棚的搬不了東西，就不寫會搬回來。
    private static func cleared(_ shot: TripSnapshot) -> String {
        if !shot.guests.isEmpty {
            return "霧都散了。\(WordsGuest.atHome)"
        }
        return shot.haul > 0
            ? "霧都散了。出門會搬東西回來，也會有人來。"
            : "霧都散了。出門走走，也會有人來。"
    }

    /// 看過那邊的村民說配手上的什麼。不說那是什麼。
    static func match(_ match: LandMatch) -> String {
        switch match {
        case let .with(item): "村民說，配\(WordsTrip.name(item))剛好。"
        case .none: "村民說，手上沒有東西配得上。"
        }
    }

    // MARK: 走到一格

    static func title(_ stop: LandStop) -> String {
        if let guest = stop.guest {
            return WordsGuest.item(guest.who)
        }
        if let find = stop.find {
            return WordsTrip.name(find)
        }
        if stop.isBase {
            return "帳篷"
        }
        return stop.way == nil ? bioName(stop.bio) : "一排腳印"
    }

    static func line(_ stop: LandStop) -> String {
        if let guest = stop.guest {
            return WordsGuest.line(guest)
        }
        if let find = stop.find {
            return WordsTrip.line(find)
        }
        if stop.isBase {
            return "這裡地很平，他們先搭了起來。以後可以從這裡出發。"
        }
        return stop.way.map { prints($0) } ?? sight(stop)
    }

    /// 帶回東西的那格剛好也是平地或腳印：多講一句。
    static func extra(_ stop: LandStop) -> String? {
        if stop.guest != nil {
            return WordsGuest.placed
        }
        guard stop.find != nil else { return nil }
        if stop.isBase {
            return "他們也在這裡搭了帳篷。"
        }
        return stop.way.map { "旁邊還有一排腳印，\(prints($0))" }
    }

    /// 點走過的格子：「第 3 趟，蜂蜜。被叮了十一下，每個人都說值得。」
    static func told(_ stop: LandStop) -> String {
        "第 \(stop.trip) 趟，\(title(stop))。\(line(stop))\(extra(stop) ?? "")"
    }

    /// 點改成最高的據點：「東北邊的石頭屋。從它旁邊三格內出發，多走一格。」
    static func told(camp side: String, level: Int) -> String {
        "\(side)的\(WordsSpend.campName(level))。\(WordsSpend.campEffect(level))"
    }

    private static func prints(_ way: LandWay) -> String {
        let side = heading(east: way.east, south: way.south)
        return "往\(side)去了，\(way.near ? "土還是濕的" : "看不到盡頭")。"
    }

    private static func sight(_ stop: LandStop) -> String {
        let lines = sights[stop.bio] ?? []
        guard !lines.isEmpty else { return "" }
        return lines[max(0, stop.roll) % lines.count]
    }

    // MARK: 讀屏

    static let mapSpoken = "地圖"
    static let aimed = "這趟往這裡走"
    static let aimHint = "點兩下往這裡走"
    static let unaimHint = "點兩下取消"

    /// 從家算起在哪邊、隔幾格：「家的東北邊 4 格」。
    static func place(_ spot: LandSpot) -> String {
        "家的\(heading(east: spot.x, south: spot.y)) \(spot.gap(.home)) 格"
    }

    /// 霧裡的一格。隔著一層霧的才看得出地形；bio 是 nil 就只講動靜。
    static func fog(
        _ spot: LandSpot,
        bio: LandBio?,
        sign: LandSign?,
        match: LandMatch? = nil
    ) -> String {
        let ground = bio.map { "，\(bioName($0))" } ?? ""
        let hint = sign.map { "，\(WordsLand.sign($0))" } ?? ""
        return "\(place(spot))\(ground)\(hint)\(match.map { WordsLand.match($0) } ?? "")"
    }

    static let campHint = "點兩下看改建要幾份"

    static func litSpoken(_ spot: LandSpot, guest: TripGuest) -> String {
        "\(place(spot))，亮著。\(WordsGuest.lit(guest))"
    }

    static func campSpoken(_ spot: LandSpot, level: Int) -> String {
        "\(place(spot))，\(WordsSpend.campName(level))"
    }

    static func walked(_ count: Int) -> String {
        "走過的地方，\(count) 格"
    }

    static func walkedHint(isOpen: Bool) -> String {
        isOpen ? "點兩下收起來" : "點兩下一格一格聽"
    }

    static func walkedSpoken(_ stop: LandStop) -> String {
        "\(place(stop.spot))，\(told(stop))"
    }
}
