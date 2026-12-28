import Foundation

/// 物資。每個標籤一種；自訂標籤都是陶土，但每個標籤各自一份餘額。
/// rawValue 從存檔第 4 版起寫進檔裡（地塊的 parts、carry），定了不能改。
enum TribeGoods: String, CaseIterable, Codable, Sendable {
    case grain, stone, pigment, wood, hide, clay
}

/// 存在手機上的一塊地。index 是字典的鍵：row * gridColumns + col，0...35。
struct TribePlot: Equatable, Codable {
    var typeId: String
    /// 0＝小東西；1...5＝那條線的第幾棟
    var tier: Int
    /// 已經投進來幾份
    var paid: Int
    var startedAt: Millis
    /// 付滿那一刻；還在蓋是 nil
    var doneAt: Millis?
    /// 有 item 的：哪種物資付了幾份，鍵是 TribeGoods 的 rawValue，paid 是總和。
    /// 沒有 item 的只有以前地圖的新建築有（哪個標籤付了幾份），讀進來就丟掉
    var parts: [String: Int]?
    /// 動工那一刻的價錢跟原價不一樣（學了折扣）才記；沒有就是原價。之後再學到折扣，這一棟不變
    var cost: Int?
    /// 一棵樹蓋的（存檔第 4 版起）：GroveItem.text。這時 typeId 只管顏色，tier 跟它一樣。
    /// 沒有＝第 3 版以前蓋的，照 typeId 與 tier 認
    var item: String?

    enum CodingKeys: String, CodingKey {
        case typeId, tier, paid, startedAt, doneAt, parts, cost, item
    }
}

extension TribePlot {
    /// 手機上那個檔用的。item、parts 寫壞不能拖垮整個檔：item 讀不懂留空字串，
    /// 清理時丟掉那一塊；parts 讀不懂的那幾種當沒付；tier、paid 不看（清理時照 item 與 parts 重算，
    /// 跟雲端檔的讀法一樣）。沒有 item 的有一欄不對就丟錯，TribeSaved 只丟那一塊。
    init(from decoder: Decoder) throws {
        let box = try decoder.container(keyedBy: CodingKeys.self)
        typeId = try box.decode(String.self, forKey: .typeId)
        startedAt = try box.decode(Millis.self, forKey: .startedAt)
        doneAt = try box.decodeIfPresent(Millis.self, forKey: .doneAt)
        guard box.contains(.item) else {
            tier = try box.decode(Int.self, forKey: .tier)
            paid = try box.decode(Int.self, forKey: .paid)
            cost = try box.decodeIfPresent(Int.self, forKey: .cost)
            parts = try box.decodeIfPresent([String: Int].self, forKey: .parts)
            return
        }
        tier = 0
        paid = 0
        item = (try? box.decode(String.self, forKey: .item)) ?? ""
        let loose = try? box.decode([String: TribeLoose<Int>].self, forKey: .parts)
        parts = (loose ?? [:]).compactMapValues(\.value)
    }
}

/// 字典裡一筆讀不懂只丟那一筆：樹的狀態跟地塊同一個檔，一顆節點寫壞不能讓房子跟著不見。
struct TribeLoose<Value: Decodable>: Decodable {
    var value: Value?

    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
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
    /// 蓋好的大房子，它開出的東西（同一排的技術、祭典、下一棟的蓋法）點過了：不能拆，只能搬
    var isRooted = false
    /// 這一棟開出樹上的哪幾顆：同一排的技術、祭典、下一棟的蓋法。小東西是空的
    var opens: [TreeNode] = []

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
    /// 進來的：從番茄算的累計（已套每日上限，取整數）、技術多給的、開包多帶的、以前地圖搬回來的、換進來的
    var earned: Int
    /// 出去的：投進地塊的、樹上點節點付的、換出去的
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
    /// 大房子：balance > 0；小東西：balance >= cost。要先學會的（gate 有值）一律 false
    var canStart: Bool
    /// 有值＝這一棟還不會蓋，要先到樹上點這一顆。cost 照樣是蓋的價錢，學的價錢在樹上那一格
    var gate: TreeNode?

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
    /// 進倉庫幾份（含技術多給的、開包多帶的）；今天超過上限是 0
    var amount: Int
    /// 有史以來第一顆：點起營火
    var isFirst: Bool
    /// 這顆讓部落到了新時代（多開一排地）；沒有是 nil
    var era: TribeEra?
    /// amount 裡面有幾份是技術多給的
    var bonus = 0
    /// 這趟的包開出什麼；nil＝沒有包（不到 10 分鐘、今天超過上限）
    var sack: SackOpen?
}

enum TribeDeed: Equatable {
    /// moved：搬到另一塊空地，不動物資
    case started, gave, cleared, moved
}

/// 動作成功的結果。畫面靠它決定講哪句、要不要震、怎麼拜。
struct TribeDone: Equatable {
    var deed: TribeDeed
    var plot: Int
    /// 動作之後這塊地上的東西；cleared 是拆掉之前的樣子。moved 的 plot 是搬過去的那一塊
    var built: TribeBuilt
    /// 這次動了幾份（送出去或退回來）；moved 是 0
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
    /// 拆：它開出的東西點過了，只能搬
    case rooted
    /// 點亮、換物資：還沒開（旁邊或上面那一棟沒蓋好、還沒學會以物易物）
    case notOpen
    /// 點亮、換物資：紀錄滿了
    case full
}
