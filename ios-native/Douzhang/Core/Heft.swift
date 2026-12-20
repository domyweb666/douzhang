import Foundation

/// 最後一段的脈動：離到點多久開始（毫秒，最多佔這顆的幾成）、一下多久（秒）、放大幾成。
struct PulseRule {
    var windowMs: Double
    var share: Double
    var period: Double
    var depth: Double
}

/// 拖著番茄時的重量：往下跟幾成、左右與往上最多能拉多遠、往下過多少算收下、
/// 甩的話至少先拉到門檻的幾成、照放手的速度估會到多遠才算。
struct PullRule {
    var follow: Double
    var side: Double
    var lift: Double
    var pass: Double
    var flickFrom: Double
    var flick: Double
}

/// 手感層（12-20）的算法：剛開始嗎、最後一段脈動多大、拖著番茄時跟多少、放開算不算收下。
/// 純函式，只看這顆、時鐘與手指；數值在 Design/TokensHeft.swift。
enum Heft {
    /// 這顆是不是剛按開始（開始到現在不到 windowMs）：剛開始的才演番茄落桌。
    static func justStarted(_ run: FocusRun, now: Millis, windowMs: Double) -> Bool {
        !run.flowed && now - run.startedAt < windowMs
    }

    /// 脈動從離到點多久開始：短的顆照比例縮，不然一分鐘的番茄會從頭跳到尾。
    static func pulseWindow(_ run: FocusRun, rule: PulseRule) -> Double {
        min(rule.windowMs, max(0, run.endAt - run.startedAt) * rule.share)
    }

    /// 現在在不在脈動的那一段：還沒到點、而且離到點夠近。
    static func pulses(_ run: FocusRun, now: Millis, rule: PulseRule) -> Bool {
        let left = run.endAt - now
        return left > 0 && left <= pulseWindow(run, rule: rule)
    }

    /// 這一刻比原本大幾成（0 到 depth）。照剩下的時間算，不另外記拍子：
    /// 進到那一段的那一刻是 0，接得上原本的大小；回前景、換到聚焦模式也不會跳拍。
    static func pulse(_ run: FocusRun, now: Millis, rule: PulseRule) -> Double {
        guard pulses(run, now: now, rule: rule), rule.period > 0 else { return 0 }
        let into = (pulseWindow(run, rule: rule) - (run.endAt - now)) / Params.msPerSecond
        return rule.depth * (1 - cos(2 * Double.pi * into / rule.period)) / 2
    }

    /// 越拉越緊：拉得再遠也到不了 limit。
    static func rubber(_ distance: Double, limit: Double) -> Double {
        guard distance > 0, limit > 0 else { return 0 }
        return limit * (1 - 1 / (distance / limit + 1))
    }

    /// 手指走了這麼遠，番茄跟多遠：往下跟 follow 成，左右與往上越拉越緊。
    static func pull(x: Double, y: Double, rule: PullRule) -> (x: Double, y: Double) {
        let across = rubber(abs(x), limit: rule.side) * (x < 0 ? -1 : 1)
        let down = y > 0 ? y * rule.follow : -rubber(-y, limit: rule.lift)
        return (across, down)
    }

    /// 往下拉了幾成（0–1），到 1 就是過門檻了。
    static func progress(pulled: Double, rule: PullRule) -> Double {
        guard rule.pass > 0 else { return 0 }
        return min(1, max(0, pulled / rule.pass))
    }

    /// 放開算不算收下：拉過門檻，或拉了一段再往下甩。predicted 是照放手速度估的落點（一樣算過重量）。
    static func letsGo(pulled: Double, predicted: Double, rule: PullRule) -> Bool {
        if pulled >= rule.pass {
            return true
        }
        return pulled >= rule.pass * rule.flickFrom && predicted >= rule.flick
    }

    /// 這顆記了幾筆（念頭＋有人找）；沒有在跑的就是 0。
    static func jotted(_ run: FocusRun?) -> Int {
        guard let run else { return 0 }
        return run.notes.count + run.pings.count
    }
}
