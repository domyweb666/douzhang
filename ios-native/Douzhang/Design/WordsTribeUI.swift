import Foundation

/// 部落的場景、半頁、物資列與日記的字。神職、建築、物資、精怪、神諭與發生過的事的句子在 WordsTribe.swift。
/// 一樣只講看得到的事：不催、不寫還沒有的數字。份數一律從規則與型別帶進來，不寫在字裡。
enum WordsTribeUI {
    /// 設定那一列、整頁部落的讀屏標題都是這兩個字
    static let title = "部落"
    static let diary = "日記"
    static let goTribe = "去部落"
    /// 還沒收過就點地
    static let needFire = "先收下第一趟，部落才點得起火"
    static let menuTitle = "這塊地要蓋什麼"
    static let halfway = "蓋到一半"
    static let laterFirst = "要先拆後面那一棟"
    static let spiritsTitle = "精怪"
    static let oracleTitle = "神諭"
    static let historyTitle = "發生過的事"
    /// 還沒收過時，日記那張卡裡的一句
    static let historyEmpty = "收下第一趟，這裡就會有第一筆。"
    /// 學會儀式之後，卡片上那一行可以點的字
    static let cardOpen = "看建議"
    /// 還沒看過的神諭、建議卡旁邊的小字
    static let fresh = "新的"
    private static let fireLit = "部落點起了營火"
    private static let stop = "。"

    // MARK: 收下一顆

    /// 剛收下的這顆換到什麼。今天超過上限就講事實，不寫加了多少。
    static func gain(_ got: TribeGain) -> String {
        guard got.amount > 0 else {
            let spent = "\(got.tagName) \(Words.duration(got.minutes))，今天的物資領完了"
            return got.isFirst ? fireLit + stop + spent : spent
        }
        let plus = "\(WordsTribe.goodsName(got.goods)) +\(got.amount)"
        guard !got.isFirst else { return fireLit + stop + plus }
        // 技術多給的講清楚是哪來的，不然會以為算錯
        return got.bonus > 0 ? "\(plus)（多的 \(got.bonus) 份是技術給的）" : "\(plus)，進倉庫了"
    }

    static func eraOpened(_ era: TribeEra) -> String {
        "\(eraIn(era))，\(rowOpened)"
    }

    /// 換時代的布條上那兩行：同一句拆開
    static func eraIn(_ era: TribeEra) -> String {
        "進了\(WordsTribe.eraName(era))"
    }

    static let rowOpened = "多開了一排地"

    /// 最上面那句話：這顆順便到了新時代，就接在後面當第二句。
    static func gainFull(_ got: TribeGain) -> String {
        guard let era = got.era else { return gain(got) }
        return gain(got) + stop + eraOpened(era)
    }

    // MARK: 點地

    /// 還沒開的那幾排。差的時間取整到分鐘（跟日記那一行同一個算法），最少寫 1 分。
    static func rowLocked(_ era: TribeEra, hours: Double) -> String {
        let minutes = max(1, (hours * TribeRule.minutesPerHour).rounded())
        return "\(WordsTribe.eraName(era))才會開墾到這裡，還差 \(Words.duration(minutes))"
    }

    // MARK: 空地的選單

    /// 「工作的石斧」：兩個自訂標籤蓋的東西同名，帶著標籤才分得出來。
    static func offerName(_ offer: TribeOffer) -> String {
        "\(offer.tagName)的\(WordsTribe.thingName(offer.god, tier: offer.tier))"
    }

    static func houseCost(_ offer: TribeOffer) -> String {
        "\(smallCost(offer))，可以先送一部分"
    }

    static func smallCost(_ offer: TribeOffer) -> String {
        "\(WordsTribe.goodsName(offer.goods)) \(offer.cost) 份"
    }

    /// 小東西要付滿，大房子可以先送一部分。
    static func offerCost(_ offer: TribeOffer) -> String {
        offer.tier == 0 ? smallCost(offer) : houseCost(offer)
    }

    static func have(_ balance: Int) -> String {
        "你有 \(balance)"
    }

    static func offerSpoken(_ offer: TribeOffer) -> String {
        "\(offerName(offer))，\(offerCost(offer))，\(have(offer.balance))"
    }

    static var menuShort: String {
        "倉庫裡的物資還不夠。小東西要 \(TribeRule.smallCost) 份。"
    }

    static func menuWait(_ count: Int) -> String {
        "還有 \(count) 樣要等物資。想要哪種物資，就用那個標籤專注。"
    }

    // MARK: 工地與蓋好的

    /// 「工作的石斧」。
    static func thingTitle(_ built: TribeBuilt) -> String {
        built.craft == nil ? "\(built.tagName)的\(thing(built))" : thing(built)
    }

    /// 「石頭 60／100」。
    static func amount(_ built: TribeBuilt) -> String {
        "\(goods(built)) \(built.paid)／\(built.cost)"
    }

    static func give(_ built: TribeBuilt) -> String {
        "送 \(built.canGive) 份\(goods(built))過去"
    }

    static func giveNone(_ built: TribeBuilt) -> String {
        "\(goods(built))用完了，用「\(built.tagName)」專注就有"
    }

    /// 還沒送過任何一份的工地，就不寫退回幾份。
    static func drop(_ built: TribeBuilt) -> String {
        built.paid > 0 ? "不蓋了，\(built.paid) 份全部退回" : "不蓋了"
    }

    static func tearDown(_ built: TribeBuilt) -> String {
        "拆掉，\(built.paid) 份全部退回"
    }

    /// 有折扣、有技術多給的之後，份數換不回專注了多久，所以只寫份數。
    static func madeOf(_ built: TribeBuilt) -> String {
        "\(built.cost) 份\(goods(built))蓋的。"
    }

    static func godLine(_ god: TribeGod) -> String {
        "\(WordsTribe.godName(god))管這一棟。"
    }

    // MARK: 動作之後那句話

    /// 大房子蓋好會在樹上開出東西，接在後面講。
    static func built(_ done: TribeDone) -> String {
        if let craft = done.built.craft {
            return WordsSpend.built(craft)
        }
        let line = "\(thing(done.built))蓋好了"
        let names = openedNames(done.built)
        return names.isEmpty ? line : "\(line)，開出：\(names)"
    }

    static func begun(_ done: TribeDone) -> String {
        "\(thing(done.built))動工了，先送了 \(done.moved) 份"
    }

    static func raised(_ done: TribeDone) -> String {
        "送了 \(done.moved) 份，\(thing(done.built))又高了一點"
    }

    /// 沒有退回任何一份（還沒送過的工地）就只講拿掉了。
    static func refunded(_ done: TribeDone) -> String {
        guard done.moved > 0 else { return "\(thing(done.built))拿掉了" }
        guard done.built.craft == nil else { return WordsSpend.refunded(done.moved) }
        return "\(done.moved) 份\(goods(done.built))退回倉庫"
    }

    // MARK: 物資列與讀屏

    /// 膠囊上的字：「石頭 120」。
    static func stockChip(_ stock: TribeStock) -> String {
        "\(WordsTribe.goodsName(stock.goods)) \(stock.balance)"
    }

    static func stockSpoken(_ stock: TribeStock) -> String {
        let name = WordsTribe.goodsName(stock.goods)
        guard stock.balance > 0 else { return "\(name)用完了，\(stock.tagName)" }
        return "\(name) \(stock.balance) 份，\(stock.tagName)"
    }

    /// 一塊地念什麼。還沒開的一排只有一個讀屏元件，所以念第幾排。
    static func plotSpoken(_ state: TribePlotState, index: Int) -> String {
        let row = index / TribeRule.gridColumns + 1
        switch state {
        case .empty:
            return "空地，第 \(row) 排第 \(index % TribeRule.gridColumns + 1) 塊"
        case let .site(built):
            return "\(thing(built))，\(halfway)，\(amount(built))"
        case let .done(built):
            return thing(built)
        case let .locked(era):
            return "第 \(row) 排，\(WordsTribe.eraName(era))才會開墾"
        }
    }

    static func eraChipSpoken(_ era: TribeEra) -> String {
        "\(diary)，\(WordsTribe.eraName(era))"
    }

    private static func thing(_ built: TribeBuilt) -> String {
        built.craft.map { WordsSpend.name($0) }
            ?? WordsTribe.thingName(built.god, tier: built.tier)
    }

    private static func goods(_ built: TribeBuilt) -> String {
        WordsTribe.goodsName(built.goods)
    }

    // MARK: 日記

    static func total(hours: Double) -> String {
        "一共專注 \(Words.duration(hours * TribeRule.minutesPerHour))"
    }

    /// 還在出沒的精怪那一行：「冒出念頭・撐過 3／10 次」。
    static func spiritLine(_ spirit: TribeSpirit) -> String {
        "\(WordsTribe.spiritSource(spirit.kind))・\(WordsTribe.spiritProgress(spirit))"
    }

    /// 每一件事前面的日期：「12月20日」。
    static func historyDay(_ time: Millis) -> String {
        Words.monthDay(Store.dayKey(time))
    }
}

/// 科技樹接上部落的字：空地清單「要先學會」、蓋好的開出什麼、搬家、選地模式。
extension WordsTribeUI {
    static let seeTree = "看樹"
    static let toTree = "去樹上看"
    static let moveHouse = "搬到別塊地"
    /// 開出的技術、祭典或蓋法學過了，按拆只出這一句
    static let rooted = "它開出的東西學會了，拆不掉，可以搬到別塊地"
    /// 選地模式「取消」念什麼
    static let plantCancel = "取消，不選地了"

    /// 空地清單：下一棟還不會蓋。「要先學會蓋法，穀子 50 份」。
    static func gateCost(_ offer: TribeOffer, learn: Int) -> String {
        "要先學會蓋法，\(WordsTribe.goodsName(offer.goods)) \(learn) 份"
    }

    static func gateSpoken(_ offer: TribeOffer, learn: Int) -> String {
        "\(offerName(offer))，\(gateCost(offer, learn: learn))，\(seeTree)"
    }

    /// 這一棟在樹上開出的那幾顆的名字，用頓號接；小東西、沒開出東西的回空字串。
    static func openedNames(_ built: TribeBuilt) -> String {
        guard built.tier >= 1, !built.opens.isEmpty else { return "" }
        return WordsTreeNodes.opened(built.god, row: built.tier - 1).joined(separator: "、")
    }

    /// 蓋好的房子半頁那一行：「它開出了：引水、祈雨、倉庫的蓋法」。
    static func opened(_ built: TribeBuilt) -> String {
        "它開出了：\(openedNames(built))"
    }

    static func plantBar(_ name: String) -> String {
        "點一塊空地，蓋\(name)"
    }

    static func moveBar(_ name: String) -> String {
        "點一塊空地，把\(name)搬過去"
    }

    /// 選了地才發現那種物資一份都沒有。
    static func plantShort(_ offer: TribeOffer) -> String {
        "\(WordsTribe.goodsName(offer.goods))用完了，用「\(offer.tagName)」專注就有"
    }

    static func moved(_ done: TribeDone) -> String {
        "\(WordsTribe.thingName(done.built.god, tier: done.built.tier))搬過去了"
    }
}
