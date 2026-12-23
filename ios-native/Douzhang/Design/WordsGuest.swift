import Foundation

/// 客人的字：叫什麼、等的時候說什麼、東西叫什麼。順序就是規則的第幾位（TripGuest.who），圖也照這個順序。
/// 名字避開手上的東西、房子、小東西、精怪，部落裡才不會有兩樣同名（WordsNamesTests 會查）。
enum WordsGuest {
    /// back 是都來過一輪之後再來說的那句
    struct Entry {
        var name: String
        var asks: String
        var back: String
        var item: String
        var line: String
    }

    static let entries: [Entry] = [
        Entry(
            name: "走錯路的商人",
            asks: "「我的貨在山上，人在這裡。有吃的嗎？」",
            back: "「這次貨跟人都在，錢包不在。」",
            item: "一副算盤",
            line: "珠子少兩顆，他說那兩顆是零頭。"
        ),
        Entry(
            name: "砍柴的老伯",
            asks: "「借坐一下。坐一下要配點東西。」",
            back: "「路過。腳自己走進來的。」",
            item: "堆得很直的柴",
            line: "沒有人敢抽第一根。"
        ),
        Entry(
            name: "找斧頭的人",
            asks: "「斧頭掉進河裡了，我不敢說是哪一把。」",
            back: "「新的那把也掉了，同一條河。」",
            item: "一把斧頭",
            line: "撈起來還在滴水。他說送你們，他買新的了。"
        ),
        Entry(
            name: "種麥子的姊妹",
            asks: "「背袋破了，走了三天才發現。」",
            back: "「背袋補好了，換鞋子破了。」",
            item: "一小片麥子",
            line: "沿著她們走過的路長出來的。"
        ),
        Entry(
            name: "怕高的信差",
            asks: "「信要送到山頂，我想先吃飽再說。」",
            back: "「山頂回信了，我又要再爬一次。」",
            item: "綁在半山腰的布條",
            line: "他爬到一半就綁上去，說到這裡也算。"
        ),
        Entry(
            name: "打鐵的學徒",
            asks: "「師傅叫我把那個搬回家。太重了。」",
            back: "「搬回去了。師傅說搬錯一個。」",
            item: "丟在路邊的鐵砧",
            line: "四個人抬，抬到一半睡了個午覺。"
        ),
        Entry(
            name: "不講話的樵夫",
            asks: "他指指鍋子，再指指自己。",
            back: "他又指指鍋子，這次自己帶了碗。",
            item: "空心的樹",
            line: "對著洞講話，它不會說出去。"
        ),
        Entry(
            name: "舉旗子的人",
            asks: "「走在最前面，回頭後面沒有人了。」",
            back: "「字想好了，走到這裡又忘了。」",
            item: "一面空白的布",
            line: "他說字要等想到再寫。"
        ),
        Entry(
            name: "忘東忘西的婆婆",
            asks: "「枴杖借人了，借給誰我忘了。」",
            back: "「我是不是來過？這個鍋子好眼熟。」",
            item: "發芽的枴杖",
            line: "插在河邊太久，已經拔不起來了。"
        ),
        Entry(
            name: "追鳥的小孩",
            asks: "「牠往那邊飛，我往這邊跌倒。」",
            back: "「牠又往那邊飛，我這次沒跌倒。」",
            item: "一根藍色的毛",
            line: "他說大根的不稀奇，這根是牠自己給的。"
        ),
        Entry(
            name: "剪樹的人",
            asks: "「我只剪一棵，剪完就走。」",
            back: "「上次那棵長歪了，我來看一下。」",
            item: "剪尖的樹",
            line: "剪了一個下午，退後一步，又剪了一個下午。"
        ),
        Entry(
            name: "石匠兩兄弟",
            asks: "「蓋門蓋到吵架，一人蓋一半。」",
            back: "「和好了。又蓋一座，又吵了。」",
            item: "接起來的石拱門",
            line: "兩邊差一根手指寬，塞了一顆石頭。"
        ),
        Entry(
            name: "賣鍋子的人",
            asks: "「鍋子賣完了，只剩蓋子。」",
            back: "「蓋子也賣完了，現在賣湯匙。」",
            item: "一座舊窯",
            line: "裡面還有一個沒人來拿的碗。"
        ),
        Entry(
            name: "等下雪的人",
            asks: "「聽說這裡會下雪？我等三年了。」",
            back: "「去年下了，我剛好在睡覺。」",
            item: "光禿禿的樹",
            line: "他說先放一棵，雪來了比較像。"
        ),
    ]

    /// 用物資半頁最上面那行後面接的
    static let calm = "客人會一直等，不急。"
    static let atHome = "有客人在部落裡等。"

    static func name(_ who: Int) -> String {
        entry(who)?.name ?? ""
    }

    static func item(_ who: Int) -> String {
        entry(who)?.item ?? ""
    }

    /// 等的時候說的話。
    static func says(_ guest: TripGuest) -> String {
        let found = entry(guest.who)
        return (guest.isBack ? found?.back : found?.asks) ?? ""
    }

    /// 拿到他的東西時講的那句。再來過的東西一樣，換一句。
    static func line(_ guest: TripGuest) -> String {
        guest.isBack ? "跟上次那個擺在一起，剛好一對。" : entry(guest.who)?.line ?? ""
    }

    private static func entry(_ who: Int) -> Entry? {
        entries.indices.contains(who) ? entries[who] : nil
    }

    // MARK: 招待

    static func host(_ guest: TripGuest) -> String {
        "招待\(name(guest.who))"
    }

    /// 招待完那句。spot 是東西放在哪。
    static func hosted(_ guest: TripGuest, spot: LandSpot) -> String {
        let side = WordsLand.side(spot)
        return "\(name(guest.who))吃飽了，說\(side)有樣東西要給你們。地圖上那格會亮。"
    }

    /// 走開過的格子都放了東西時：物資沒有動。
    static let noRoom = "地圖上沒有空的地方放他的東西。再走開幾格就行，物資沒有動。"

    static func arrived(_ guest: TripGuest) -> String {
        "\(name(guest.who))\(guest.isBack ? "又來了" : "來了")，在部落裡等。"
    }

    // MARK: 地圖

    static func lit(_ guest: TripGuest) -> String {
        "\(name(guest.who))說這裡有東西。"
    }

    /// 首頁的地圖不能拖，那格可能在畫面外，所以要講在哪一邊
    static func goal(_ guest: TripGuest, spot: LandSpot) -> String {
        "\(name(guest.who))說\(WordsLand.side(spot))有東西。這趟就去拿。"
    }

    static func litCells(_ count: Int) -> String {
        "有\(count > 1 ? " \(count) " : "一")格亮著，客人說那裡有東西。"
    }

    // MARK: 拿回來

    static let placed = "擺在部落裡了，有一個人為了它搬來。"

    static func history(_ guest: TripGuest) -> String {
        "\(name(guest.who))留下\(item(guest.who))"
    }

    static func hostedHistory(_ guest: TripGuest) -> String {
        "招待了\(name(guest.who))"
    }

    // MARK: 讀屏

    static func spoken(_ guest: TripGuest) -> String {
        "\(name(guest.who))在營火旁邊等，點兩下看要招待幾份"
    }

    /// 擺在部落裡的，新的在後。
    static func shelf(_ guests: [TripGuest]) -> String {
        "擺在部落裡的：\(guests.map { item($0.who) }.joined(separator: "、"))"
    }
}
