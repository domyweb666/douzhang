import Foundation
import Observation

private typealias Art = Tokens.Era

/// 換時代時一層現在動不動：在動就照時鐘，停著就一直畫 held 那一秒的樣子。
struct PixelEraPace: Equatable {
    var isAwake = false
    var held = 0.0

    /// 這一格畫第幾秒。clock 是時鐘上的第幾秒；剛從停著變成會動的那一格時鐘還是舊的，不往回走
    func past(_ clock: Double?) -> Double {
        isAwake ? max(held, clock ?? held) : held
    }
}

/// 換時代走到哪了，照 PixelEraBeat 一個一個改。一樣一個欄位：哪一層變了只叫醒讀它的那個畫面，
/// 別的層（尤其那兩張不重畫的天地）不跟著重算。
@Observable
final class PixelEraPaces {
    var tide = PixelEraPace()
    var skyline = PixelEraPace()
    var plots = PixelEraPace()
    /// 布條展開了（左上牌子同一刻換字）、布條開始收了、不用每一格都畫了
    var isFlagged = false
    var isFolding = false
    var isCalm = false

    subscript(layer: PixelEraLayer) -> PixelEraPace {
        get {
            switch layer {
            case .tide: tide
            case .skyline: skyline
            case .plots: plots
            }
        }
        set {
            switch layer {
            case .tide: tide = newValue
            case .skyline: skyline = newValue
            case .plots: plots = newValue
            }
        }
    }
}

/// 截圖走查定格在換時代的哪一刻；字是第幾秒的一百倍。
enum PixelEraMoment: String, CaseIterable {
    /// 舊的沉到一半、新的顏色擴到一半、新的牆立到一半、最大的一座落定而且布條剛展開、全村歡呼
    case sink = "75"
    case wave = "140"
    case wall = "230"
    case land = "345"
    case cheer = "400"

    var past: Double {
        (Double(rawValue) ?? 0) / 100
    }
}

/// 正在演的那一次換時代。時間表（plan）收下那一刻排好，走到哪記在 paces。
/// TribeDesk 拿著（TribeDesk+Epoch），HomeTribeScene 交給場景畫，牌子、布條、休息那一行也問它。
struct PixelEraPlay {
    let plan: PixelEraPlan
    let paces: PixelEraPaces
    /// 截圖走查用：定格在第幾秒，不結束
    let hold: Double?

    /// 底下那一對天地現在是哪個時代的
    enum Ground: Equatable {
        /// 還沒開始擴散、正在擴散（舊的上面疊新的，新的有遮罩）、蓋滿了
        case old, both, new
    }

    init(plan: PixelEraPlan, hold: Double? = nil) {
        let paces = PixelEraPaces()
        if let hold {
            for layer in PixelEraLayer.allCases {
                paces[layer] = PixelEraPace(held: hold)
            }
            paces.isFlagged = plan.plateHop(at: hold) > 0 || plan.banner(at: hold) != nil
            paces.isFolding = plan.showsNote(at: hold)
        }
        self.init(plan: plan, paces: paces, hold: hold)
    }

    private init(plan: PixelEraPlan, paces: PixelEraPaces, hold: Double?) {
        self.plan = plan
        self.paces = paces
        self.hold = hold
    }

    var isStill: Bool {
        plan.cue.isStill
    }

    /// 景與衣服還要照表換的那一份。減少動態、又開始計時的直接是新的樣子，是 nil
    var scenery: PixelEraPlay? {
        isStill || plan.cut != nil ? nil : self
    }

    /// 場景的這個時刻是第幾秒；不在演是 nil
    func past(_ time: Double) -> Double? {
        hold ?? plan.past(time)
    }

    var ground: Ground {
        guard !paces.tide.isAwake else { return .both }
        switch plan.tide(at: paces.tide.held) {
        case .old: return .old
        case .spreading: return .both
        case .new: return .new
        }
    }

    /// 左上牌子寫哪個時代
    var plate: TribeEra {
        scenery == nil || paces.isFlagged ? plan.cue.into : plan.cue.from
    }

    var showsBanner: Bool {
        plan.cut == nil && paces.isFlagged && !paces.isCalm
    }

    /// 布條正蓋著大時間下面那一行：字放大時那一行比布條寬，兩邊會露出來
    var coversLine: Bool {
        showsBanner && !paces.isFolding
    }

    /// 休息那頁「進了◯◯時代」那一行可以出來了
    var showsNote: Bool {
        plan.cut != nil || paces.isFolding
    }

    /// 表上的這一刻到了：哪一層開始動、停下來，布條與牌子換到哪
    func follow(_ beat: PixelEraBeat) {
        switch beat.kind {
        case let .wakes(layer):
            paces[layer] = PixelEraPace(isAwake: true, held: beat.time)
        case let .rests(layer):
            paces[layer] = PixelEraPace(held: rest(layer, after: beat.time))
        case .flag:
            paces.isFlagged = true
        case .fold:
            paces.isFolding = true
        case .calm:
            paces.isCalm = true
        case .rumble, .wall, .far, .open, .pop, .big, .end:
            break
        }
    }

    /// 停下來要畫第幾秒的樣子：下一次開始動的前一刻（沒有下一次就是演完的樣子）。
    /// 停著的那一段本來就沒有東西在變，取最晚的才不會停在差一格的地方
    private func rest(_ layer: PixelEraLayer, after time: Double) -> Double {
        let next = plan.runs(layer).map(\.lowerBound).filter { $0 > time }.min()
        return next.map { max(time, $0 - Art.restSlack) } ?? .infinity
    }

    /// 場景的格子跟排的時候不一樣（換頁之後大小變了）：照現在的格子重排一次，走到哪照舊。
    /// 一樣的話就是原來那一份
    func fitted(_ grid: PixelFieldGrid) -> PixelEraPlay {
        guard scenery != nil, plan.cue.now != grid else { return self }
        var cue = plan.cue
        cue.now = grid
        cue.was = grid.rowed(cue.was.rows)
        guard let next = PixelEraPlan(cue) else { return self }
        return PixelEraPlay(plan: next, paces: paces, hold: hold)
    }
}

extension PixelEraStand {
    /// 圖的第 row 列（0 最上面）畫在第幾列；nil 不畫。腳那條線不動：
    /// 只露出上面幾列的整段往下移，壓扁的拿掉中間一列
    func line(_ row: Int, tall: Int) -> Int? {
        guard rows >= tall else {
            return row < rows ? row + tall - rows : nil
        }
        guard squash > 0 else { return row }
        let flat = tall / 2
        return row == flat ? nil : row < flat ? row + squash : row
    }
}

extension PixelEraPlan {
    /// 場景往下挪的那幾點在第幾秒要換（shake 問這幾刻就夠了，中間不變）
    var shakes: [Double] {
        let rumbles = Array(stride(from: Art.rumbleAt, to: Art.rumbleEnd, by: Art.rumbleBeat))
        let lands: Double = Art.bigAt + Art.bigTime
        let quakes = [0, Art.quakeDown, Art.quakeUp, Art.quakeEnd].map { lands + $0 }
        return rumbles + [Art.rumbleEnd] + quakes
    }
}
