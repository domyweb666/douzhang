import Foundation

private typealias Art = Tokens.Glow

/// 收下那一刻場景多大、在螢幕的哪裡：螢幕上的點換成場景的格用。純算，HomeTribeScene 量好交給 TribeDesk。
struct PixelKneelStage: Equatable {
    /// 場景的格子（PixelFieldGrid 的那幾個數字）
    var unit: Int
    var cols: Int
    var heightPx: Int
    var horizonPx: Int
    var scale: Double
    /// 場景左上角在螢幕上哪裡、多寬，單位都是點
    var left = 0.0
    var top = 0.0
    var width: Double
    /// 換到每個時代時地平線在第幾個螢幕像素，照時代的先後（PixelEraStage.swift）；沒量是空的
    var lines: [Int] = []

    var rows: Int {
        heightPx / max(1, unit)
    }

    /// 螢幕上的 y 在第幾格（從場景最上面往下算；底邊剛好對齊格子，零頭在最上面）
    func row(y: Double) -> Double {
        let below = Double(heightPx) - (y - top) * scale
        return Double(rows) - below / Double(max(1, unit))
    }

    /// 一格幾點；第幾格的上緣在螢幕上的 y（row 反過來）
    var cell: Double {
        Double(max(1, unit)) / scale
    }

    func y(row: Double) -> Double {
        let below: Double = (Double(rows) - row) * cell
        return top + Double(heightPx) / scale - below
    }

    /// 幾點是幾格（離左邊多遠、一秒多快都用它）
    func cells(_ points: Double) -> Double {
        points * scale / Double(max(1, unit))
    }

    /// 收下那一刻要知道的全部。home 是 +N 原位的中線（螢幕的 y），沒量到就當在地平線上面碎開的地方；
    /// thrown 有值＝拖著放開的：放手的中線與往下多快（點/秒）
    func cue(
        start: Double,
        folk: Int,
        amount: Int,
        home: Double?,
        thrown: (y: Double, speed: Double)?
    ) -> PixelKneelCue {
        let line = rows - (heightPx - horizonPx) / max(1, unit)
        var cue = PixelKneelCue(
            start: start,
            folk: folk,
            amount: amount,
            cols: cols,
            rows: rows,
            horizon: line,
            from: home.map { row(y: $0) } ?? Double(line) - Tokens.Kneel.splitLift
        )
        if let thrown {
            cue.from = row(y: thrown.y)
            cue.speed = cells(thrown.speed)
            cue.tapped = false
        }
        return cue
    }
}

/// 截圖走查定格在祭拜的哪一刻。
enum PixelKneelMoment: String, CaseIterable {
    /// +N 剛碎成光點、換頁換到一半、物資剛落地、第一拜額頭貼地、起身物資跳進地窖
    case chips, turn, land, down, store

    func past(in plan: PixelKneelPlan) -> Double {
        switch self {
        case .chips: plan.drop.burst + Tokens.Glow.crossTime * 0.9
        case .turn: PixelTurn.sunHalf
        case .land: plan.drop.full + Tokens.Glow.puffTime / 4
        case .down: (plan.downs.first ?? plan.begins) + Tokens.Glow.ringTime / 4
        case .store: plan.stores(1) + Tokens.Kneel.storeTime / 2
        }
    }
}

/// 正在演的那一場收下祭拜。時間表（plan）收下那一刻排好就不再算，每一格只問它幾秒、什麼樣子。
/// TribeDesk 拿著，HomeTribeScene 交給場景（PixelField）畫。
struct PixelKneelPlay: Equatable {
    let plan: PixelKneelPlan
    let goods: TribeGoods
    /// 減少動態：站在原地朝營火俯身，沒有別的
    let isStill: Bool
    /// 截圖走查用：定格在第幾秒，不結束
    let hold: Double?
    /// 幾秒之後不用每一格都畫、幾秒演完。要找走回去的時刻，所以先算好
    let calms: Double
    let ends: Double
    /// 先開包的那一趟：蓋到、升一級、亮相的那幾格，整個場景跟著震（PixelShake）。
    /// 跳過、面板收掉就拿掉
    var sack: SackPlan?
    /// 過了 calms：畫得少一點（TribeDesk 到時候改）
    var isCalm = false

    init(plan: PixelKneelPlan, goods: TribeGoods, isStill: Bool = false, hold: Double? = nil) {
        self.plan = plan
        self.goods = goods
        self.isStill = isStill
        self.hold = hold
        calms = isStill ? Tokens.Kneel.stillTime : plan.calms
        ends = isStill ? Tokens.Kneel.stillTime : plan.ends
    }

    /// 物資全部落地（沒有物資是村民開始動）的時刻：講「進倉庫了」等到這裡
    var landed: Double {
        isStill ? 0 : plan.drop.full
    }

    /// 場景的這個時刻是第幾秒；不在演（還早、演完了、手機時鐘被改）是 nil。
    /// 減少動態時場景停著、時刻留在過去，所以只要還留著就算在演
    func past(_ time: Double) -> Double? {
        if let hold {
            return hold
        }
        if isStill {
            return 0
        }
        let past = time - plan.cue.start
        guard past.isFinite, past > -Art.early, past < ends + Art.late else { return nil }
        return past
    }

    /// 又開始計時了：從這一刻的位置走回去。定格的、減少動態的、演完的沒有東西要走，回 nil
    func cut(at time: Double) -> PixelKneelPlay? {
        guard hold == nil, !isStill, let run = past(time), run < ends else { return nil }
        let moment = max(0, run)
        var next = plan
        if plan.cue.asker != nil {
            // 不講話了：走回平常的地方，不走去講話的位置
            var cue = plan.cue
            cue.asker = nil
            next = PixelKneelPlan(cue)
            next.strayed = plan.gait(0, at: moment).col
        }
        next.cut = moment
        return PixelKneelPlay(plan: next, goods: goods)
    }

    /// 這個人這一格的樣子。frozen 是減少動態時場景停在的時刻：站在畫面上本來的地方，不跳到別處
    func gait(_ index: Int, at past: Double, frozen: Double) -> PixelGait {
        guard isStill else { return plan.gait(index, at: past) }
        var cue = plan.cue
        cue.start = frozen
        return PixelKneelPlan.still(index, at: past, cue: cue)
    }

    /// 會動的那一層平常多久重畫一次（有祭典的再取比較小的）。先後：祭拜 → 走出去走回來 → 小拜 → 平常
    static func gap(
        _ play: PixelKneelPlay?,
        isWalking: Bool,
        isRiting: Bool,
        isFocusing: Bool
    ) -> Double {
        if let play {
            return play.isCalm ? Art.calmBeat : Art.busyBeat
        }
        if isWalking {
            return Art.busyBeat
        }
        return isRiting ? Tokens.TribeArt.riteBeat : PixelStroll.gap(isFocusing: isFocusing)
    }
}
