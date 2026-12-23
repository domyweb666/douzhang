import Foundation

/// 花物資的字：「用物資」半頁、據點、乾糧、湊出來才想得到的九種建築。
/// 份數與人數從規則帶進來；只講做了會怎樣，不催。
enum WordsSpend {
    static let title = "用物資"
    static let campSection = "據點"
    static let guestSection = "客人"
    static let campsDone = "據點都是石頭屋了。"
    static let plotHint = "村民想到新的蓋法，點一塊空地就看得到。"

    /// 半頁最上面那行。
    static func total(_ count: Int) -> String {
        count > 0 ? "倉庫剩 \(count) 份，任何物資都可以。" : "倉庫空了，下一趟回來就有。"
    }

    static func cost(_ count: Int) -> String {
        "\(count) 份"
    }

    static func short(_ count: Int) -> String {
        "還差 \(count) 份"
    }

    static func price(_ cost: Int, need: Int) -> String {
        need > 0 ? short(need) : WordsSpend.cost(cost)
    }

    static func more(_ folk: Int) -> String {
        "多 \(folk) 個人。"
    }

    static func spoken(_ name: String, price: String) -> String {
        "\(name)，\(price)"
    }

    // MARK: 據點

    /// 0 是帳篷。最高那個不叫石屋：無名之神已經有一棟石屋。
    static func campName(_ level: Int) -> String {
        switch level {
        case 0: "帳篷"
        case 1: "草屋"
        default: "石頭屋"
        }
    }

    static func campEffect(_ level: Int) -> String {
        level == 1
            ? "附近的動靜看得遠一格，住在那裡的人會說配什麼剛好。"
            : "從它旁邊三格內出發，多走一格。"
    }

    /// 「東北邊」；家寫「家裡」。同一邊不只一個時帶上隔幾格。
    static func campSide(_ spot: LandSpot, among spots: [LandSpot]) -> String {
        guard spot != .home else { return "家裡" }
        let side = WordsLand.side(spot)
        let twins = spots.filter { $0 != .home && WordsLand.side($0) == side }
        return twins.count > 1 ? "\(side) \(spot.gap(.home)) 格" : side
    }

    /// 「東北邊的帳篷改成草屋」。next 是要改成的那一級。
    static func raise(_ side: String, to next: Int) -> String {
        "\(side)的\(campName(next - 1))改成\(campName(next))"
    }

    static func raised(_ side: String, to next: Int, folk: Int) -> String {
        "\(raise(side, to: next))了，多了 \(folk) 個人。"
    }

    // MARK: 日記

    static func history(_ deed: TripDeed) -> String {
        switch deed {
        case let .raised(spot, level, _): raise(campSide(spot, among: []), to: level)
        case let .hosted(guest, _): WordsGuest.hostedHistory(guest)
        case let .brought(guest, _): WordsGuest.history(guest)
        }
    }

    // MARK: 乾糧

    static let food = "乾糧"
    static let foodBuy = "換一份乾糧"
    static let foodLine = "下一趟多走一格，吃完就沒了。"
    static let foodHeld = "帶好了，下一趟多走一格。"
    static let foodReady = "乾糧帶好了，下一趟多走一格。"

    // MARK: 新建築

    static let ideas = "村民想到的"

    static func name(_ kind: CraftKind) -> String {
        switch kind {
        case .coop: "雞舍"
        case .cart: "推車棚"
        case .wood: "木工棚"
        case .drums: "鼓樓"
        case .paint: "畫圖的屋子"
        case .stall: "換乾糧的攤子"
        case .bath: "澡堂"
        case .books: "講古的大屋"
        case .sun: "看太陽的高台"
        }
    }

    static func effect(_ kind: CraftKind) -> String {
        switch kind {
        case .coop: "天沒亮就有人起床，比較常撿到意外的東西。"
        case .cart: "每趟多搬 5 份回來。"
        case .wood: "改據點、招待客人都便宜兩成。"
        case .drums: "湊成一樣之後，同一次休息可以再湊一樣。"
        case .paint: "看得到的動靜，全都有人說得出配什麼剛好。"
        case .stall: "出門前可以換乾糧，下一趟多走一格。"
        case .bath: "路過的人會進來坐，開始有客人上門。"
        case .books: "坐得下兩位客人，可以挑先招待誰。"
        case .sun: "整張地圖的動靜都看得到，客人也早一趟到。"
        }
    }

    static func idea(_ kind: CraftKind) -> String {
        "村民想到新的蓋法：\(name(kind))。到部落點一塊空地就能蓋。"
    }

    static func built(_ kind: CraftKind) -> String {
        "\(name(kind))蓋好了，多了 \(kind.folk) 個人。"
    }

    static func paid(_ count: Int) -> String {
        "花了 \(count) 份物資蓋的。"
    }

    static func refunded(_ count: Int) -> String {
        "\(count) 份物資退回倉庫"
    }
}
