import Foundation

/// 物資。一種一個數字，不分標籤；自訂標籤都是陶土，併成一份。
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
    /// 以前的「要先拆後面那一棟」，現在一律 false
    var laterFirst = false
    /// 三十樣蓋好就不能拆，只能搬：它給過的物資會倒扣
    var isRooted = false
    /// 以前的「開出樹上的哪幾顆」，現在一律空的
    var opens: [TreeNode] = []
    /// 付了哪幾種、各幾份；paid 是總和
    var parts: [TribeGoods: Int] = [:]

    var isDone: Bool {
        paid >= cost
    }

    /// 算哪條線的：六神有預設標籤的就是那個標籤；一棵樹蓋的 typeId 只管顏色。
    var line: String {
        TreeTable.presetId(god) ?? typeId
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

/// 一種物資的倉庫。固定六個，照 TribeGoods 的順序。
struct TribeStock: Equatable, Identifiable {
    /// 物資的 rawValue
    var id: String
    var god: TribeGod
    var goods: TribeGoods
    /// 設定裡第一個給這種物資的標籤：畫面還沒換成物資自己的顏色之前用
    var tagName: String
    var color: TomatoColor
    /// 進來的：每一趟分到的、以前地圖搬回來的、換進來的
    var earned: Int
    /// 出去的：投進地塊的、換出去的。以前點亮節點付的不算，這就是退回
    var spent: Int
    /// max(0, earned - spent)。算還差幾份要用真的負數（earned - spent），不然會少報
    var balance: Int
}

/// 空地選單的一列。每塊空地看到的都一樣。
struct TribeOffer: Equatable, Identifiable {
    var item: GroveItem
    /// 蓋下去房子是哪個標籤的顏色：最後收下的那一趟
    var typeId: String
    var god: TribeGod
    /// 自己那一種（大房子還要另一種，看 need）
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    var tier: Int
    /// 要的加起來幾份、裡面已經有幾份
    var cost: Int
    var balance: Int
    /// 每一種都夠了才蓋得成，一次付清
    var canStart: Bool
    /// 以前的「要先學哪一顆」，現在一律沒有
    var gate: TreeNode?
    /// 要哪幾種、各幾份，與其中還差的
    var need: [TribeGoods: Int] = [:]
    var lack: [TribeGoods: Int] = [:]

    var id: String {
        item.text
    }
}

/// 一種物資幾份。面板的一行可以有兩三個。
struct GroveShare: Equatable, Sendable {
    var goods: TribeGoods
    var amount: Int
}

/// 最後收下的那顆換到什麼。
struct TribeGain: Equatable {
    /// 那顆的編號（跟 TribeGift.key 同一個算法）
    var key: String
    /// keptAt
    var time: Millis
    var typeId: String
    /// 帶回來最多的那一種；全部看 sure 與 more
    var goods: TribeGoods
    var tagName: String
    var color: TomatoColor
    var minutes: Double
    /// 進倉庫幾份（含房子給的、開包多帶的）；今天超過上限是 0
    var amount: Int
    /// 有史以來第一顆：點起營火
    var isFirst: Bool
    /// 這顆讓部落到了新時代（多開一排地）；沒有是 nil
    var era: TribeEra?
    /// amount 裡面有幾份是房子給的
    var bonus = 0
    /// 這趟的包開出什麼；nil＝沒有包（不到 10 分鐘、今天超過上限）
    var sack: SackOpen?
    /// 面板的兩行：自己換到的加房子給的分成哪幾種、開包多帶的分成哪幾種。加起來是 amount
    var sure: [GroveShare] = []
    var more: [GroveShare] = []
    /// 這趟是 S 級，另外多給的祭典畫面；都有了是 nil
    var show: TreeShow?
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
    /// 動工：現在不能蓋這個（那一排還沒開、蓋過了、有以前的工地）
    case notOffered
    /// 動工、換物資：一共還差幾份
    case short(need: Int)
    /// 送、拆：這塊是空的
    case nothingHere
    /// 送：已經蓋好
    case alreadyDone
    /// 送：餘額是 0
    case nothingToGive
    /// 拆：要先拆後面那一棟
    case laterFirst
    /// 拆：三十樣蓋好了只能搬
    case rooted
    /// 換物資：還沒開（市集沒蓋好、以前也沒學過以物易物）
    case notOpen
    /// 換物資：紀錄滿了
    case full
}
