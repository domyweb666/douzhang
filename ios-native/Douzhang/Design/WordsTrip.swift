import Foundation

/// 村民出門的字：見聞卡、收下後那句、「東西」那頁、日記裡的一行。
/// 地圖上的字在 WordsLand.swift，湊東西在 WordsMix.swift，發現與紀念物的名字在 WordsTripFinds.swift，
/// 村民問的事在 WordsTripAsk.swift。只講村民做了什麼，不催、不評價。
enum WordsTrip {
    static func placeName(_ place: TripPlace) -> String {
        switch place {
        case .river: "河邊"
        case .forest: "森林"
        case .mountain: "山上"
        }
    }

    // MARK: 見聞卡

    static let campTitle = "在門口紮營"
    static let backTitle = "回來了"
    static let backLine = "這趟走的是走過的路。"
    static let nextStop = "還有一個地方"
    static let someone = "有人找你"
    static let someoneHint = "有個村民有事想問你"
    static let toMix = "拿出來看看"
    static let fine = "好"

    /// 帶東西回來的那格前面加「帶回來：」，其他就是那格的名字。
    static func cardTitle(_ stop: LandStop) -> String {
        let title = WordsLand.title(stop)
        return stop.find == nil && stop.guest == nil ? title : "帶回來：\(title)"
    }

    /// 隊伍自己走開的那格，標題上面的小字。
    static func team(_ stop: LandStop) -> String? {
        guard stop.isTeam else { return nil }
        return "\(stop.isThird ? "第三隊" : "第二隊")自己走開的"
    }

    static let hauledTitle = "霧都散了"
    static let hauledLine = "他們去搬了一趟東西回來。"

    /// 不到一分鐘的也寫 1，不出現 0。
    static func camp(_ minutes: Double) -> String {
        let whole = max(1, TribeRule.whole(minutes.rounded(.down)))
        return "生了一堆火，聊到睡著。這 \(whole) 分鐘留到下一趟。"
    }

    /// 卡片最下面的小字：「石頭 +25，多搬了 5 份」。第一趟與今天領完了的照原本那句。
    static func goods(_ gain: TribeGain, haul: Int = 0) -> String {
        guard gain.amount > 0, !gain.isFirst else { return WordsTribeUI.gain(gain) }
        let plus = "\(WordsTribe.goodsName(gain.goods)) +\(gain.amount)"
        return haul > 0 ? "\(plus)，多搬了 \(haul) 份" : plus
    }

    /// 收下後直接回待機時，最上面那句話。那趟到了新時代就接著講。
    static func welcome(_ end: TripEnd, era: TribeEra?) -> String {
        guard let era else { return welcome(end) }
        return "\(welcome(end))。\(WordsTribeUI.eraOpened(era))"
    }

    private static func welcome(_ end: TripEnd) -> String {
        switch end {
        case let .walked(stops): welcome(stops)
        case .camped: "他們在門口紮營，下一趟接著走"
        case .hauled: "他們搬了一趟東西回來"
        }
    }

    private static func welcome(_ stops: [LandStop]) -> String {
        let brought = stops.filter { $0.find != nil || $0.guest != nil }
        if !brought.isEmpty {
            let names = brought.map { WordsLand.title($0) }
            return "他們回來了，帶了\(names.joined(separator: "、"))"
        }
        if stops.contains(where: \.isBase) {
            return "他們回來了，在外面搭了一座帳篷"
        }
        return stops.last.map { "他們從\(WordsLand.bioName($0.bio))回來了" } ?? "他們回來了"
    }

    // MARK: 東西那頁

    static let thingsPlain = "他們的東西"
    static let thingsNote = "淡掉的已經用完了。"
    static let thingsHint = "點一樣，看它怎麼來的。"
    static let talesTitle = "村民記下的"

    static let thingsShort = "東西"

    /// 待機右上那顆：「東西 12」。
    static func things(_ count: Int) -> String {
        "\(thingsShort) \(count)"
    }

    /// 湊過才講幾樣，不講總數。
    static func thingsTitle(made: Int) -> String {
        made > 0 ? "湊出 \(made) 樣" : thingsPlain
    }

    /// 固定的、抽到的怎麼來的：「第 3 趟，12月20日從森林帶回來的」。
    static func broughtBack(_ find: TripFind, trip: Int?, time: Millis) -> String {
        let day = WordsTribeUI.historyDay(time)
        let head = trip.map { "第 \($0) 趟，" } ?? ""
        return "\(head)\(day)從\(placeName(find.place))帶回來的"
    }

    static func keptOn(_ time: Millis) -> String {
        "\(WordsTribeUI.historyDay(time))留下來的"
    }

    static func mixedFrom(_ recipe: MixRecipe) -> String {
        "\(name(recipe.first))跟\(name(recipe.second))湊的"
    }

    // MARK: 日記「發生過的事」

    static func history(_ find: TripFind) -> String {
        "從\(placeName(find.place))帶回\(name(find))"
    }

    static func history(_ kind: MixKind) -> String {
        "湊出\(WordsMix.name(kind))"
    }
}
