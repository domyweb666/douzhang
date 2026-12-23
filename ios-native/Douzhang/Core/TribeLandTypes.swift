import Foundation

/// 物資。每個標籤一種；自訂標籤都是陶土，但每個標籤各自一份餘額。
enum TribeGoods: String, CaseIterable {
    case grain, stone, pigment, wood, hide, clay
}

/// 存在手機上的一塊地。index 是字典的鍵：row * gridColumns + col，0...35。
struct TribePlot: Equatable, Codable {
    var typeId: String
    /// 0＝小東西；1...5＝那條線的第幾棟；新建築一律 1
    var tier: Int
    /// 已經投進來幾份
    var paid: Int
    var startedAt: Millis
    /// 付滿那一刻；還在蓋是 nil
    var doneAt: Millis?
    /// 只有新建築有：哪個標籤付了幾份，拆掉照這個退
    var parts: [String: Int]?
}

/// 地上的一樣東西（畫面與像素圖看的）。
struct TribeBuilt: Equatable {
    var typeId: String
    var god: TribeGod
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    var tier: Int
    var paid: Int
    var cost: Int
    /// 現在按「送」會送幾份：min(餘額, cost - paid)；蓋好的是 0
    var canGive: Int
    /// 蓋好的大房子，同一條線後面還有更高的一棟（蓋好或在蓋）：要先拆後面的
    var laterFirst: Bool
    /// 新建築是哪一種；標籤線的房子、小東西是 nil
    var craft: CraftKind?

    var isDone: Bool {
        paid >= cost
    }

    var share: Double {
        cost > 0 ? min(1, Double(paid) / Double(cost)) : 1
    }
}

enum TribePlotState: Equatable {
    /// 空地，這一排要到這個時代才開
    case locked(TribeEra)
    case empty
    /// 蓋到一半（只有大房子會）
    case site(TribeBuilt)
    case done(TribeBuilt)
}

/// 一個標籤的倉庫。
struct TribeStock: Equatable, Identifiable {
    /// typeId
    var id: String
    var god: TribeGod
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    /// 從番茄算出來的累計（已套每日上限，取整數）
    var earned: Int
    /// 已經投進地塊的
    var spent: Int
    /// max(0, earned - spent)。紀錄變少（匯入、同步）時不會是負的
    var balance: Int
}

/// 空地選單的一列。每塊空地看到的都一樣。
struct TribeOffer: Equatable, Identifiable {
    var typeId: String
    var god: TribeGod
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    var tier: Int
    var cost: Int
    var balance: Int
    /// 大房子：balance > 0；小東西：balance >= cost
    var canStart: Bool

    var id: String {
        "\(typeId)-\(tier)"
    }
}

/// 最後收下的那顆換到什麼。
struct TribeGain: Equatable {
    /// 那顆的編號（跟 TribeGift.key 同一個算法）
    var key: String
    /// keptAt
    var time: Millis
    var typeId: String
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    var minutes: Double
    /// 進倉庫幾份；今天超過上限是 0
    var amount: Int
    /// 有史以來第一顆：點起營火
    var isFirst: Bool
    /// 這顆讓部落到了新時代（多開一排地）；沒有是 nil
    var era: TribeEra?
}

enum TribeDeed: Equatable {
    case started, gave, cleared
}

/// 動作成功的結果。畫面靠它決定講哪句、要不要震、怎麼拜。
struct TribeDone: Equatable {
    var deed: TribeDeed
    var plot: Int
    /// 動作之後這塊地上的東西；cleared 是拆掉之前的樣子
    var built: TribeBuilt
    /// 這次動了幾份（送出去或退回來）
    var moved: Int
    /// started／gave 之後付滿了。cleared 一律 false
    var finished: Bool
}

enum TribeFail: Error, Equatable {
    /// 還沒收過番茄
    case noFire
    /// 這一排還沒開
    case locked(TribeEra)
    /// index 不在 0...35
    case outOfRange
    /// 動工：這塊地有東西了
    case taken
    /// 動工：這條線現在不能蓋這個（順序不對、已有工地、標籤不在）
    case notOffered
    /// 動工：小東西沒付滿的量；大房子餘額是 0
    case short(need: Int)
    /// 送、拆：這塊是空的
    case nothingHere
    /// 送：已經蓋好
    case alreadyDone
    /// 送：餘額是 0
    case nothingToGive
    /// 拆：要先拆後面那一棟
    case laterFirst
}
