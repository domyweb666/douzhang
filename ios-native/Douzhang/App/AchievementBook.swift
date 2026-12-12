import Foundation
import Observation
import UIKit
import VeggieKit

/// 一個 app 的成就本（蔬菜家族共用的樣子，從薯記搬來，改成番茄帳的代號與命名）：
/// 記哪些解鎖了、什麼時候，負責排隊跳提示。存在這支手機的 UserDefaults，不進備份檔。
/// defaults 傳 nil 就只放在記憶體（測試用）。
@MainActor
@Observable
final class VeggieAchievementBook {
    let app: String
    let all: [VeggieAchievement]
    /// 解鎖的 id → 解鎖時間
    private(set) var unlocked: [String: Date] = [:]
    /// 現在要跳的那個提示
    private(set) var banner: VeggieAchievement?
    @ObservationIgnored private var queue: [VeggieAchievement] = []
    @ObservationIgnored private let defaults: UserDefaults?
    /// 同步過一次了沒。第一次（剛更新、剛裝好）只記不跳，舊使用者才不會一次跳一整排
    @ObservationIgnored private var synced = false

    private var key: String {
        "veggie.achievements.\(app)"
    }

    private var syncedKey: String {
        "veggie.achievements.\(app).synced"
    }

    init(app: String, all: [VeggieAchievement], defaults: UserDefaults? = .standard) {
        self.app = app
        self.all = all
        self.defaults = defaults
        if let store = defaults {
            synced = store.bool(forKey: syncedKey)
            if let raw = store.dictionary(forKey: key) as? [String: Double] {
                unlocked = raw.mapValues { Date(timeIntervalSince1970: $0) }
            }
        }
    }

    var count: Int {
        all.filter { unlocked[$0.id] != nil }.count
    }

    var total: Int {
        all.count
    }

    func isUnlocked(_ id: String) -> Bool {
        unlocked[id] != nil
    }

    func unlockedAt(_ id: String) -> Date? {
        unlocked[id]
    }

    /// 分組，照 all 的順序。
    var groups: [AchievementGroup] {
        var order: [String] = []
        var map: [String: [VeggieAchievement]] = [:]
        for item in all {
            if map[item.group] == nil {
                order.append(item.group)
            }
            map[item.group, default: []].append(item)
        }
        return order.map { AchievementGroup(title: $0, items: map[$0] ?? []) }
    }

    /// 把現在達成的丟進來，新解鎖的記下時間、排隊跳提示。拿到的不會因為這份少了就拿走。
    /// quiet：只記不跳（匯入一整份備份時，不要一口氣跳十幾個）。
    func sync(earned: Set<String>, quiet: Bool = false, now: Date = Date()) {
        let fresh = all.filter { earned.contains($0.id) && unlocked[$0.id] == nil }
        if fresh.isEmpty, synced {
            return
        }
        for item in fresh {
            unlocked[item.id] = now
        }
        if synced, !quiet {
            queue.append(contentsOf: fresh)
            showNext()
        }
        synced = true
        defaults?.set(true, forKey: syncedKey)
        persist()
    }

    /// 提示收掉，換下一個。
    func dismissBanner() {
        banner = nil
        showNext()
    }

    /// 清除所有資料時一起清掉。清完的下一次同步照常會跳。
    func reset() {
        unlocked = [:]
        queue = []
        banner = nil
        persist()
    }

    private func showNext() {
        guard banner == nil, !queue.isEmpty else { return }
        banner = queue.removeFirst()
        if VeggieHaptics.isEnabled {
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    private func persist() {
        defaults?.set(unlocked.mapValues { $0.timeIntervalSince1970 }, forKey: key)
    }
}

/// 成就頁的一組。
struct AchievementGroup: Identifiable {
    let title: String
    let items: [VeggieAchievement]

    var id: String {
        title
    }
}
