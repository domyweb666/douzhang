import Foundation

/// 示意圖裡一顆番茄後面接什麼。
enum RhythmGap: Equatable {
    /// 休幾分；long 是長休息（或智能計時做滿 100 分多休的那次）
    case rest(minutes: Int, long: Bool)
    /// 不計時：休息不倒數，按開始才接下一顆
    case open
    /// 這一排最後一顆，後面不畫
    case end
}

/// 示意圖裡的一顆番茄：做幾分、後面接什麼。
struct RhythmStep: Equatable {
    var focus: Double
    var after: RhythmGap
}

/// 番茄工作法頁最上面那張示意圖畫什麼（12-15 多米選比較稿 B「番茄串」）。純函式：
/// 休幾分直接問真的在算休息的那兩個函式（Store.restAfter、Store.smartRest），圖跟實際行為不會對不上。
enum RhythmSample {
    /// len＝範例裡一顆做幾分（現在選的標籤的長度）。
    static func steps(_ settings: AppSettings, len: Double) -> [RhythmStep] {
        switch settings.restMode {
        case .auto: auto(settings, len: len)
        case .smart: smart()
        case .own: own(len: len)
        }
    }

    /// 照我設的：畫完整一輪，最後一顆後面是長休息；長休息關著就畫幾顆短休息。
    private static func auto(_ settings: AppSettings, len: Double) -> [RhythmStep] {
        let every = settings.restLongEvery
        let count = every > 0 ? every : Params.rhythmSampleBeans
        return (1 ... count).map { nth in
            let plan = Store.restAfter(settings, len: len, beansToday: nth)
            return RhythmStep(focus: len, after: .rest(minutes: plan.minutes, long: plan.long))
        }
    }

    /// 智能計時：三顆長短不一樣的，休息跟著變；加起來剛好做滿 100 分，最後那次多休。
    private static func smart() -> [RhythmStep] {
        var before = 0.0
        return Params.rhythmSmartSample.map { focus in
            let plan = Store.smartRest(focused: focus, before: before)
            before += focus
            return RhythmStep(focus: focus, after: .rest(minutes: plan.minutes, long: plan.long))
        }
    }

    /// 不計時：番茄中間是「按開始」，最後一顆後面不畫。
    private static func own(len: Double) -> [RhythmStep] {
        let count = Params.rhythmSampleBeans
        return (1 ... count).map { nth in
            RhythmStep(focus: len, after: nth < count ? .open : .end)
        }
    }
}
