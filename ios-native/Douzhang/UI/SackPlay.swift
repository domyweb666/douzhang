import Foundation

private typealias Art = Tokens.Sack

/// 村民頭上那一包：中心離畫面正中間幾格、腳離地平線幾格（往下是正的）。
struct SackSeat: Equatable {
    var col: Double
    var foot: Double
}

/// 開包畫在哪：場景多大（跟收下祭拜同一份）、面板的上緣、包從哪裡拋出來。
struct SackPlace: Equatable {
    var stage: PixelKneelStage
    /// 最上面那一排（牌子、物資條）的下緣，螢幕的 y：面板從這裡往下
    var top: Double
    var seat: SackSeat

    /// 地平線在第幾格（從場景最上面往下算，跟 PixelKneelCue.horizon 同一個）
    var line: Int {
        stage.rows - (stage.heightPx - stage.horizonPx) / max(1, stage.unit)
    }

    /// 光芒的中心、稀有的東西在第幾格
    var core: Int {
        line - Art.coreLift
    }

    var rareRow: Int {
        line + Art.rareDrop
    }

    /// 正中間那一格的中心離場景左邊幾點
    var midX: Double {
        (Double(stage.cols / 2) + 0.5) * stage.cell
    }

    /// 第幾格的上緣離場景上緣幾點
    func y(row: Double) -> Double {
        stage.y(row: row) - stage.top
    }

    /// 扛包的那一個：離營火最近的。鈴響時舉籃子的（PixelFolkPainter.porter）跟按下時拋出來的是同一個，
    /// 所以鈴響那一刻挑一次、一路用同一個編號
    static func porter(folk: Int, time: Double, cols: Int) -> Int? {
        let middle = Double(cols - Tokens.Kneel.body) / 2
        return (0 ..< max(0, folk)).min { left, right in
            let near = abs(PixelStroll.col(left, time: time, cols: cols) - middle)
            let far = abs(PixelStroll.col(right, time: time, cols: cols) - middle)
            return near < far
        }
    }

    /// 那一個村民這一刻頭上的包在哪
    static func seat(porter: Int, time: Double, stage: PixelKneelStage) -> SackSeat {
        let left = PixelStroll.col(porter, time: time, cols: stage.cols)
        let below = (stage.heightPx - stage.horizonPx) / max(1, stage.unit)
        let head = Tokens.TribeArt.frontFoot + PixelArtPoses.villagerRaise.height
        return SackSeat(
            col: left + Double(Tokens.Kneel.body) / 2 - Double(stage.cols) / 2,
            foot: Double(below - head)
        )
    }
}

/// 正在演的那一包。TribeDesk 拿著、SackLayer 畫；時間表排好就不再算。
struct SackPlay: Equatable {
    let plan: SackPlan
    /// 面板的上緣（place.top）由畫的那邊照物資條現在的下緣給（under）
    var place: SackPlace
    /// 面板第一行寫的：哪個標籤、幾分
    let tagName: String
    let minutes: Double
    let color: TomatoColor
    /// 面板那兩行各是哪幾種：自己換到的加房子給的、開包多帶的。加起來就是這趟拿到的
    let sure: [GroveShare]
    let more: [GroveShare]
    /// 面板下面那塊小牌：收下這趟之後的下一樣。nil 是不放（樣本頁）
    var goal: GroveGoal?
    /// 截圖走查用：定格在第幾秒，不結束、不收點擊
    var hold: Double?
    /// 演到一半點了一下：那一刻（秒，場景的時刻）。之後直接是結束的樣子
    var skipped: Double?
    /// 結束後點了一下：從那一刻開始淡掉
    var closed: Double?

    /// 收下的這趟有包才有；沒有包是 nil。start 是按下的時刻，跟祭拜同一個
    init?(
        gain: TribeGain,
        teases: [SackRare],
        start: Double,
        place: SackPlace,
        isStill: Bool
    ) {
        guard let sack = gain.sack, gain.amount > 0 else { return nil }
        let cue = SackCue(
            start: start,
            grade: sack.grade,
            base: max(0, gain.amount - gain.bonus - sack.extra),
            tech: gain.bonus,
            extra: sack.extra,
            rare: sack.rare,
            teases: teases,
            isStill: isStill
        )
        plan = SackPlan(cue)
        self.place = place
        tagName = gain.tagName
        minutes = gain.minutes
        color = gain.color
        let usual = GroveShare(goods: gain.goods, amount: gain.amount - sack.extra)
        sure = gain.sure.isEmpty ? [usual] : gain.sure
        let extra = [GroveShare(goods: gain.goods, amount: sack.extra)].filter { $0.amount > 0 }
        more = gain.sure.isEmpty ? extra : gain.more
    }

    /// 面板放在物資條下面：foot 是它的下緣在螢幕的 y
    func under(_ foot: Double) -> SackPlay {
        var next = self
        next.place.top = foot
        return next
    }

    /// 場景的這個時刻是從按下起算第幾秒。點掉了、減少動態就一直是最後的樣子
    func past(_ time: Double) -> Double {
        if let hold {
            return hold
        }
        if plan.cue.isStill || skipped != nil {
            return plan.last
        }
        let past = time - plan.cue.start
        return past.isFinite ? min(plan.last, max(0, past)) : plan.last
    }

    /// 演完的時刻：之後面板停著，不用每一格都畫
    var rests: Double {
        skipped ?? plan.cue.start + plan.ends
    }

    /// 開始淡掉、整層拿掉的時刻
    var closes: Double {
        let wait = plan.rare == nil ? Art.restTime : Art.restRare
        return closed ?? rests + wait
    }

    var gone: Double {
        closes + Art.fadeTime
    }

    /// 整層這一格多濃：減少動態淡入、最後淡掉
    func fade(_ time: Double) -> Double {
        guard hold == nil else { return 1 }
        let into = plan.cue.isStill
            ? SackPlan.part(time, from: plan.cue.start, over: Art.stillTime) : 1
        return into * (1 - SackPlan.part(time, from: closes, over: Art.fadeTime))
    }

    /// 點了一下場景：演到一半就跳到結束的樣子，停著就開始淡掉，已經在淡的不變
    func tapped(at time: Double) -> SackPlay {
        guard hold == nil else { return self }
        var next = self
        if time < rests {
            next.skipped = time
        } else if time < closes {
            next.closed = time
        }
        return next
    }
}

extension PixelKneelCue {
    /// 收下有包的趟：祭拜從字母蓋到那一格開始，小包從包的中心落下來，照等級拜幾下。
    /// 減少動態不排開場，村民照原地俯身的演
    func opened(by play: SackPlay) -> PixelKneelCue {
        guard !play.plan.cue.isStill else { return self }
        var cue = self
        cue.opens = play.plan.hit
        cue.bows = Art.bows[play.plan.cue.grade.rawValue]
        cue.from = Double(play.place.core)
        cue.speed = 0
        cue.tapped = false
        return cue
    }
}
