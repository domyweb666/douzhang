import Foundation

/// 村民出門探險的字：出門膠囊與半頁、見聞卡、見聞錄、讀屏。
/// 發現與紀念物的名字在 WordsTripFinds.swift，村民問的事在 WordsTripAsk.swift。
/// 只講村民做了什麼，不催、不評價。走不到只是在路上睡一晚。
enum WordsTrip {
    // MARK: 地點與路程

    static func placeName(_ place: TripPlace) -> String {
        switch place {
        case .river: "河邊"
        case .forest: "森林"
        case .mountain: "山上"
        }
    }

    /// 「25 分鐘」。不到一分鐘的也寫 1，不出現 0。
    static func minutes(_ value: Double) -> String {
        "\(max(1, TribeRule.whole(value.rounded(.up)))) 分鐘"
    }

    static func left(_ minutes: Double) -> String {
        "還要走 \(WordsTrip.minutes(minutes))"
    }

    // MARK: 出門膠囊與半頁

    /// 「去森林」「讓他們自己挑」；走到一半的後面接還要走多久。
    static func capsule(_ next: TripNext) -> String {
        guard let place = next.place else { return anyPlace }
        let plan = "去\(placeName(place))"
        return next.left.map { "\(plan)，\(left($0))" } ?? plan
    }

    /// 現在沒有新的路可以走。
    static func stroll(_ place: TripPlace) -> String {
        "去\(placeName(place))走走"
    }

    static let capsuleHint = "換個地方去"
    static let sheetTitle = "這趟去哪裡"
    static let anyPlace = "讓他們自己挑"
    static let anyNote = "他們會挑一個還有東西沒看過的地方"
    static let known = "這裡走熟了"
    static let allKnown = "這幾條路他們都走熟了"
    /// 哪裡都抽不到，但還有東西要人多一點才帶得回來
    static let nearKnown = "附近的東西都看過了"
    /// 選的地點暫時沒有新東西，接在狀態後面
    static let swap = "這趟他們會自己挑別的地方"
    static let confirm = "就這樣"

    static func halfway(_ left: Double) -> String {
        "走到一半，還要 \(minutes(left))"
    }

    /// 讓他們自己挑、可是有走到一半的。
    static func resume(_ next: TripNext) -> String {
        "他們會接著走上次沒走完的路：\(capsule(next))"
    }

    static func unseen(_ count: Int) -> String {
        "這裡還有 \(count) 樣沒看過"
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

    /// 卡片最下面的小字：「石頭 +25」。第一趟與今天領完了的照原本那句。
    static func goods(_ gain: TribeGain) -> String {
        guard gain.amount > 0, !gain.isFirst else { return WordsTribeUI.gain(gain) }
        return "\(WordsTribe.goodsName(gain.goods)) +\(gain.amount)"
    }

    /// 收下後直接回待機時，最上面那句話。那趟到了新時代就接著講。
    static func welcome(_ end: TripEnd, era: TribeEra?) -> String {
        guard let era else { return welcome(end) }
        return "\(welcome(end))。\(WordsTribeUI.eraOpened(era))"
    }

    private static func welcome(_ end: TripEnd) -> String {
        switch end {
        case let .found(find):
            "他們從\(placeName(find.place))回來了，帶了\(name(find))"
        case let .camped(place, left, _):
            "他們在\(placeName(place))紮營，\(WordsTrip.left(left))"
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

    /// 有線索的格子直接寫名字，圖還是剪影。
    static func hintSpoken(_ find: TripFind) -> String {
        "\(unknownSpoken)，\(name(find))"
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
