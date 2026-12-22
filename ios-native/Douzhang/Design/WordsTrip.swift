import Foundation

/// 村民出門探險的字：出門膠囊與半頁、見聞卡、見聞錄、讀屏。
/// 發現與紀念物的名字在 WordsTripFinds.swift，村民問的事在 WordsTripAsk.swift。
/// 只講村民做了什麼，不催、不評價。走不到只是在路上睡一晚。
enum WordsTrip {
    // MARK: 地點與工具

    static func placeName(_ place: TripPlace) -> String {
        switch place {
        case .river: "河邊"
        case .forest: "森林"
        case .mountain: "山上"
        }
    }

    static func toolName(_ tool: TripTool) -> String {
        switch tool {
        case .bare: "空手"
        case .torch: "火把"
        case .blade: "石刀"
        case .jar: "水罐"
        }
    }

    static func carry(_ tool: TripTool) -> String {
        tool == .bare ? toolName(tool) : "帶\(toolName(tool))"
    }

    /// 「25 分鐘」。不到一分鐘的也寫 1，不出現 0。
    static func minutes(_ value: Double) -> String {
        "\(max(1, TribeRule.whole(value.rounded(.up)))) 分鐘"
    }

    static func left(_ minutes: Double) -> String {
        "還要走 \(WordsTrip.minutes(minutes))"
    }

    // MARK: 出門膠囊與半頁

    /// 「去森林・帶火把」；走到一半的後面接還要走多久（left 有值）。
    static func capsule(_ find: TripFind, left: Double?) -> String {
        let deep = find.depth > 1 ? "深處" : ""
        let plan = "去\(placeName(find.place))\(deep)・\(carry(find.tool))"
        guard let left else { return plan }
        return "\(plan)，\(WordsTrip.left(left))"
    }

    /// 現在沒有新的路可以走。
    static func stroll(_ place: TripPlace) -> String {
        "去\(placeName(place))走走"
    }

    static let capsuleHint = "換地方或換工具"
    static let sheetTitle = "這趟去哪裡"
    static let toolTitle = "帶什麼"
    static let deep = "往深處走"
    static let fresh = "這樣走還沒試過"
    static let known = "這條路走熟了"
    static let confirm = "就這樣"

    static func halfway(_ left: Double) -> String {
        "走到一半，還要 \(minutes(left))"
    }

    /// 選的那條沒有新東西時，村民會自己改走哪一條。
    static func knownSwap(_ next: TripFind) -> String {
        "\(known)，他們會改成「\(capsule(next, left: nil))」"
    }

    static func peopleShort(_ count: Int) -> String {
        "再多 \(count) 個人，他們才敢往深處走"
    }

    static func placeSpoken(_ place: TripPlace, minutes: Double) -> String {
        "\(placeName(place))，\(WordsTrip.minutes(minutes))"
    }

    // MARK: 見聞卡

    static let put = "放進部落"
    static let collect = "收進見聞錄"
    static let fine = "好"
    static let putDone = "放好了，去部落看看"

    static func campTitle(_ place: TripPlace) -> String {
        "在\(placeName(place))紮營"
    }

    static func backTitle(_ place: TripPlace) -> String {
        "從\(placeName(place))回來了"
    }

    private static let campLines: [TripPlace: [String]] = [
        .river: [
            "水聲太大，誰都沒睡好。",
            "草鞋全濕了，在火邊排成一排烤。",
            "月亮映在水裡，他們看了很久才睡。",
            "有人說夢話，講的都是魚的名字。",
        ],
        .forest: [
            "撐起一塊皮，就是今天的屋頂。",
            "貓頭鷹叫了一整晚，沒有人敢回話。",
            "柴撿太多，火堆比人還高。",
            "半夜聽見腳步聲，早上才發現是松鼠。",
        ],
        .mountain: [
            "把最後一塊餅分成四份。",
            "風太大，帳篷是大家用手抓著過夜的。",
            "睡在石頭上，起來背上都是印子。",
            "雲就在腳邊，有人伸腳踩踩看。",
        ],
    ]

    private static let knownLines: [TripPlace: [String]] = [
        .river: [
            "這條路閉著眼睛也會走。",
            "他們撿了幾顆扁石頭打水漂，打到天黑。",
        ],
        .forest: [
            "每棵樹都認得，有幾棵還取了名字。",
            "走到一半就開始聊晚餐要吃什麼。",
        ],
        .mountain: [
            "哪塊石頭會鬆，他們都記住了。",
            "爬到老地方坐一下，看完風景就下山。",
        ],
    ]

    /// 這條路第幾次紮營（1 起），四句輪流。
    static func camp(_ place: TripPlace, times: Int) -> String {
        turn(campLines[place] ?? [], times: times)
    }

    /// 第幾次走熟的路（1 起），兩句輪流。
    static func familiar(_ place: TripPlace, times: Int) -> String {
        turn(knownLines[place] ?? [], times: times)
    }

    private static func turn(_ lines: [String], times: Int) -> String {
        guard !lines.isEmpty else { return "" }
        return lines[(max(1, times) - 1) % lines.count]
    }

    /// 卡片最下面的小字：「石頭 +25」。第一顆與今天領完了的照原本那句。
    static func goods(_ gain: TribeGain) -> String {
        guard gain.amount > 0, !gain.isFirst else { return WordsTribeUI.gain(gain) }
        return "\(WordsTribe.goodsName(gain.goods)) +\(gain.amount)"
    }

    /// 收下後直接回待機時，最上面那句話。那顆到了新時代就接著講。
    static func welcome(_ end: TripEnd, era: TribeEra?) -> String {
        guard let era else { return welcome(end) }
        return "\(welcome(end))。\(WordsTribeUI.eraOpened(era))"
    }

    private static func welcome(_ end: TripEnd) -> String {
        switch end {
        case let .found(find):
            "他們從\(placeName(find.place))回來了，帶了\(name(find))"
        case let .camped(find, left, _):
            "他們在\(placeName(find.place))紮營，\(WordsTrip.left(left))"
        case let .familiar(place, _):
            "他們從\(placeName(place))回來了"
        }
    }

    // MARK: 見聞錄

    static let book = "見聞錄"
    static let keepsTitle = "紀念物"
    static let keepsEmpty = "村民來問你事情時，有些回答會留下一樣東西。"
    static let talesTitle = "村民記下的"
    static let unknown = "？"
    static let unknownSpoken = "沒看過的"
    static let show = "擺出來"
    static let hide = "收起來"
    static let shelfFull = "部落擺滿了，先收一樣起來"

    /// 「7／24」。
    static func count(_ found: Int) -> String {
        "\(found)／\(TripFind.all.count)"
    }

    static func bookTitle(_ found: Int) -> String {
        "\(book) \(count(found))"
    }

    /// 有線索的格子：「帶火把」「深處・帶火把」。
    static func hint(_ find: TripFind) -> String {
        find.depth > 1 ? "深處・\(carry(find.tool))" : carry(find.tool)
    }

    static func hintSpoken(_ find: TripFind) -> String {
        "\(unknownSpoken)，\(hint(find))"
    }

    static func broughtBack(_ time: Millis) -> String {
        "\(WordsTribeUI.historyDay(time))帶回來的"
    }

    static func keptOn(_ time: Millis) -> String {
        "\(WordsTribeUI.historyDay(time))留下來的"
    }

    /// 日記「發生過的事」那一行。
    static func history(_ find: TripFind) -> String {
        "從\(placeName(find.place))帶回\(name(find))"
    }

    static func itemSpoken(_ item: TripItem) -> String {
        "\(name(item))，點兩下看說明"
    }
}
