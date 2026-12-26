import Foundation

/// 首頁後面那個部落在四態各是什麼規矩：點不點得到、讀屏念不念、停不停、多久重算一次。
/// 場景四態共用同一個（HomeTribeScene），不能用 if 切，所以每一條都是一個開關，全部在這裡算。純算。
struct TribeSceneRule: Equatable {
    /// 現在是哪一態（TribeSceneRule.phase 算的）
    var phase: Phase
    /// 新手收下第一趟、要在休息那頁點地蓋第一樣（TribeDesk.asksForPlot）
    var asksForPlot = false
    /// 新手第一樣剛蓋好（TribeDesk.firstBuilt）
    var hasBuilt = false

    /// 首頁現在畫哪一態：跟 HomeScreen 換哪一頁同一個先後。clock 是 AppModel.phase
    static func phase(hasFocus: Bool, hasRest: Bool, clock: Phase) -> Phase {
        if hasFocus {
            return clock == .bell ? .bell : .focus
        }
        return hasRest && clock == .rest ? .rest : .idle
    }

    /// 這一趟還沒收下：計時中或鈴響。場景只看
    var isRunning: Bool {
        phase == .focus || phase == .bell
    }

    /// 整塊場景是一顆鈕，點哪裡都開整頁部落：休息的時候，除了新手要蓋第一樣那一步
    var opensWhole: Bool {
        phase == .rest && !asksForPlot
    }

    /// 地塊、精怪一個一個點得到
    var takesPlots: Bool {
        !isRunning && !opensWhole
    }

    /// 讀屏略過整個場景：點不到地塊的時候。休息走天空上那一行的按鈕
    var isSilent: Bool {
        !takesPlots
    }

    /// 只看：不開半頁、不震、不拜（TribeYard.locked）。新手第一樣剛蓋好時雖然點不到地，還是要拜、要輕震
    var isLocked: Bool {
        isRunning || (opensWhole && !hasBuilt)
    }

    /// 村民舉著手等你收下
    var cheers: Bool {
        phase == .bell
    }

    /// 走動停不停。away 是人在地窖；covered 是整頁部落或樹頁蓋在上面，計時中不會有那兩頁，不看它
    func isPaused(away: Bool, covered: Bool) -> Bool {
        away || (covered && !isRunning)
    }

    /// 場景多久自己重算一次（秒）：計時中照太陽與天色的 running，其他時候放到 resting 那麼久。
    /// 內容變了照樣馬上重畫，不等這個
    func beat(running: Double, resting: Double) -> Double {
        isRunning ? running : resting
    }

    /// 收下祭拜要不要當場清掉：看不到了就不演，回來不補。dialing 是改長度的整頁刻度尺蓋在上面
    static func hidesKneel(
        away: Bool,
        covered: Bool,
        dialing: Bool = false,
        inBackground: Bool
    ) -> Bool {
        away || covered || dialing || inBackground
    }

    /// 按開始的日落日出要不要當場清掉：不在計時中了（結束、響了）、看不到了
    static func hidesSunup(_ phase: Phase, away: Bool, inBackground: Bool) -> Bool {
        phase != .focus || away || inBackground
    }

    /// 場景用的地平線。fresh 是照天空那一塊新算的；floor 有值＝這段時間地不准往上縮（往下數是正的）：
    /// 收下時天空那一塊會變高變矮，一格的大小跟著變，正在演的村民就會跳。
    static func horizon(_ fresh: CGFloat, floor: CGFloat?) -> CGFloat {
        guard let floor, floor.isFinite else { return fresh }
        return max(fresh, floor)
    }
}

/// 收下那一刻地面多高：之後地面不准比這個高，一格的大小才不會變。
/// 記的是離底邊多遠：這一頁變矮（冒出一行字、鍵盤頂上來）時地平線跟著底邊上去，格子不會被壓小。
/// 寬不一樣（轉向、分割畫面）就不算數。
struct TribeFloor: Equatable {
    /// 地平線離底邊幾個螢幕像素
    var groundPx: Int
    var width: CGFloat

    /// 場景現在這麼大，地平線在第幾點。落在那個像素的正中間：再換回像素時不會少一個
    func y(width: CGFloat, heightPx: Int, scale: CGFloat) -> CGFloat? {
        guard self.width == width, scale > 0 else { return nil }
        return (CGFloat(heightPx - groundPx) + 0.5) / scale
    }
}

/// 村民這一刻在哪一態、有沒有話要講：前後兩刻比一下，知道要不要叫他走回去。
struct TribeTalkMark: Equatable {
    var phase: Phase
    var isTalking: Bool

    /// 待機或休息裡，停在同一態就講完了（又蓋一樣、搬走第一樣）：走回去，不用跳的。
    /// 換態才沒話講的不算：按開始的由 TribeDesk.leftHome 叫，叫兩次會走到一半又從頭走
    func hushes(after old: TribeTalkMark) -> Bool {
        guard phase == .idle || phase == .rest, old.phase == phase else { return false }
        return old.isTalking && !isTalking
    }
}
