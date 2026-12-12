import Foundation
import Observation
import UIKit
import VeggieKit

/// 一個 app 的成就本（蔬菜家族共用的樣子，從薯記搬來，改成番茄帳的代號與命名）：
/// 記哪些解鎖了、什麼時候，負責跳提示。存在這支手機的 UserDefaults，不進備份檔。
/// defaults 傳 nil 就只放在記憶體（測試用）。
@MainActor
@Observable
final class VeggieAchievementBook {
    let app: String
    let all: [VeggieAchievement]
    /// 解鎖的 id → 解鎖時間
    private(set) var unlocked: [String: Date] = [:]
    /// 上面滑下來那一條裡的成就；空的就是沒有那一條。一次拿到好幾個合成一條（照豆鍵）
    private(set) var banner: [VeggieAchievement] = []
    /// 拿到了還沒點開看過的 id：卡片上的「新」、詳情打開時「啪」貼上來。
    /// 只有會跳提示的那幾次才算新；第一次同步、匯入只記不跳，也不算新
    private(set) var fresh: Set<String> = []
    @ObservationIgnored private let defaults: UserDefaults?
    /// 同步過一次了沒。第一次（剛更新、剛裝好）只記不跳，舊使用者才不會一次跳一整排
    @ObservationIgnored private var synced = false

    private var key: String {
        "veggie.achievements.\(app)"
    }

    private var syncedKey: String {
        "veggie.achievements.\(app).synced"
    }

    private var freshKey: String {
        "veggie.achievements.\(app).fresh"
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
            fresh = Set(store.stringArray(forKey: freshKey) ?? [])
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
        let newly = all.filter { earned.contains($0.id) && unlocked[$0.id] == nil }
        if newly.isEmpty, synced {
            return
        }
        for item in newly {
            unlocked[item.id] = now
        }
        if synced, !quiet, !newly.isEmpty {
            show(newly)
        }
        synced = true
        defaults?.set(true, forKey: syncedKey)
        persist()
    }

    /// 那一條收掉。
    func dismissBanner() {
        banner = []
    }

    func isFresh(_ id: String) -> Bool {
        fresh.contains(id)
    }

    /// 詳情打開了：這個不再算「新」。
    func markSeen(_ id: String) {
        guard fresh.remove(id) != nil else { return }
        defaults?.set(Array(fresh), forKey: freshKey)
    }

    /// 清除所有資料時一起清掉。清完的下一次同步照常會跳。
    func reset() {
        unlocked = [:]
        fresh = []
        banner = []
        defaults?.removeObject(forKey: freshKey)
        persist()
    }

    /// 新拿到的併進那一條（還開著就接在後面），記成新的，震一下。
    private func show(_ newly: [VeggieAchievement]) {
        banner += newly.filter { !banner.contains($0) }
        fresh.formUnion(newly.map(\.id))
        defaults?.set(Array(fresh), forKey: freshKey)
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
