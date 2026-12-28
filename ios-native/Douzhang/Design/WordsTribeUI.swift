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
        // 有包的趟寫等級與多帶幾份（KK-開包規格 7.1）
        if got.sack != nil {
            return (got.isFirst ? fireLit + stop : "") + WordsSack.line(got)
        }
        let plus = WordsSack.list(got.shares)
        guard !got.isFirst else { return fireLit + stop + plus }
        // 房子多給的講清楚是哪來的，不然會以為算錯
        return got.bonus > 0 ? "\(plus)（多的 \(got.bonus) 份是房子給的）" : "\(plus)，進倉庫了"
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

    /// 一棵樹只有一座水井，不分標籤（LL 規格 4.2）。
    static func offerName(_ offer: TribeOffer) -> String {
        WordsTribe.thingName(offer.god, tier: offer.tier)
    }

    /// 要付什麼：「穀子 240 份、木頭 160 份」。一次付清。
    static func offerCost(_ offer: TribeOffer) -> String {
        let need = GroveShare.list(offer.need)
        return amounts(need.isEmpty ? [GroveShare(goods: offer.goods, amount: offer.cost)] : need)
    }

    /// 下一樣還不夠：「還差木頭 32 份、穀子 120 份」
    static func offerLack(_ offer: TribeOffer) -> String {
        "還差\(amounts(GroveShare.list(offer.lack)))"
    }

    private static func amounts(_ shares: [GroveShare]) -> String {
        shares.map { "\(WordsTribe.goodsName($0.goods)) \($0.amount) 份" }.joined(separator: "、")
    }

    static func have(_ balance: Int) -> String {
        "你有 \(balance)"
    }

    static func offerSpoken(_ offer: TribeOffer) -> String {
        "\(offerName(offer))，\(offerCost(offer))"
    }

    static var menuShort: String {
        "倉庫裡的物資還不夠。小東西要 \(TribeRule.smallCost) 份。"
    }

    /// 最下面那顆：其他的都在樹上看
    static let menuAll = "去科技樹看全部"

    /// 下一樣那一列讀屏念的
    static func nextSpoken(_ offer: TribeOffer) -> String {
        "下一樣，\(offerName(offer))，\(offerLack(offer))，\(seeTree)"
    }

    // MARK: 工地與蓋好的

    /// 工地與蓋好的都只寫那一樣的名字：一棵樹不分標籤。
    static func thingTitle(_ built: TribeBuilt) -> String {
        thing(built)
    }

    /// 「石頭 60／100」。
    static func amount(_ built: TribeBuilt) -> String {
        "\(goods(built)) \(built.paid)／\(built.cost)"
    }

    static func give(_ built: TribeBuilt) -> String {
        "送 \(built.canGive) 份\(goods(built))過去"
    }

    /// 三十樣裡的釘得住（蓋過的那一排都開著），包就會先帶它缺的。
    /// 自訂標籤的、蓋到一半的小東西不在樹上，釘不了：只寫還差幾份。
    static func giveNone(_ built: TribeBuilt) -> String {
        guard built.tier > 0, TribeRule.presetGods[built.typeId] != nil else {
            return "\(goods(built))用完了，還差 \(built.cost - built.paid) 份"
        }
        return "\(goods(built))用完了，去科技樹釘這一樣"
    }

    /// 還沒送過任何一份的工地，就不寫退回幾份。
    static func drop(_ built: TribeBuilt) -> String {
        built.paid > 0 ? "不蓋了，\(built.paid) 份全部退回" : "不蓋了"
    }

    static func tearDown(_ built: TribeBuilt) -> String {
        "拆掉，\(built.paid) 份全部退回"
    }

    /// 「240 份穀子、160 份木頭蓋的。」有折扣、有房子多給的之後，份數換不回專注了多久，所以只寫份數。
    static func madeOf(_ built: TribeBuilt) -> String {
        let paid = GroveShare.list(built.parts)
        let shares = paid.isEmpty ? [GroveShare(goods: built.goods, amount: built.cost)] : paid
        let names = shares.map { "\($0.amount) 份\(WordsTribe.goodsName($0.goods))" }
        return names.joined(separator: "、") + "蓋的。"
    }

    static func godLine(_ god: TribeGod) -> String {
        "\(WordsTribe.godName(god))管這一棟。"
    }

    // MARK: 動作之後那句話

    /// 「水井蓋好了」；樹開了下一排就接著講「水井蓋好了，第 3 排開了」。
    static func built(_ done: TribeDone, row: Int? = nil) -> String {
        let line = "\(thing(done.built))蓋好了"
        return row.map { "\(line)，第 \($0) 排開了" } ?? line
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
        WordsTribe.thingName(built.god, tier: built.tier)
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

/// 科技樹接上部落的字：去看樹、搬家、選地模式。
extension WordsTribeUI {
    static let seeTree = "看樹"
    static let toTree = "去樹上看"
    /// 要選地蓋、可是一塊空地都沒有
    static let landFull = "地滿了，先拆一樣小東西"
    static let moveHouse = "搬到別塊地"
    /// 三十樣蓋好了只能搬
    static let rooted = "樹上的房子蓋好就不拆了，可以搬到別塊地"
    /// 選地模式「取消」念什麼
    static let plantCancel = "取消，不選地了"

    static func plantBar(_ name: String) -> String {
        "點一塊空地，蓋\(name)"
    }

    static func moveBar(_ name: String) -> String {
        "點一塊空地，把\(name)搬過去"
    }

    /// 選了地才發現不夠了（別台剛花掉）。
    static func plantShort(_ offer: TribeOffer) -> String {
        "\(offerName(offer))\(offerLack(offer))"
    }

    static func moved(_ done: TribeDone) -> String {
        "\(WordsTribe.thingName(done.built.god, tier: done.built.tier))搬過去了"
    }
}
