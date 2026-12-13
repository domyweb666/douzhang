import Foundation
import Observation

/// 現在畫哪一套主題。畫面讀 Tokens.Colors 時會讀到這裡的 palette，換主題後自己重畫（照蒜日子的 ThemeState）。
/// 選的那套跟外觀一樣是這支手機的偏好：存在 UserDefaults，不進備份檔、不同步。
/// 試看與「買了沒」只放在記憶體：買了沒由 RootView 照 Purchases 告知，試看由主題頁開關。
@Observable
final class ThemeState {
    static let shared = ThemeState()
    static let storageKey = "theme"

    private(set) var palette = ThemePalette.sage
    /// 正在試看的那套（沒買的人點了要買的那幾套）
    private(set) var previewing: ThemeID?
    private(set) var status = FullStatus.unknown

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        apply()
    }

    /// 選進設定的那套
    var selected: ThemeID {
        ThemeID(stored: defaults.string(forKey: Self.storageKey))
    }

    func setStatus(_ next: FullStatus) {
        guard next != status else { return }
        status = next
        apply()
    }

    /// 主題頁點了一列：能用的直接選進設定；沒買的只試看，不存。
    func pick(_ id: ThemeID) {
        guard ThemeRule.canApply(id, status: status) else {
            previewing = id
            apply()
            return
        }
        previewing = nil
        defaults.set(id.rawValue, forKey: Self.storageKey)
        apply()
    }

    /// 離開主題頁：試看的換回原本那套。
    func endPreview() {
        guard previewing != nil else { return }
        previewing = nil
        apply()
    }

    /// 清除所有資料：回到鼠尾草。
    func reset() {
        previewing = nil
        defaults.removeObject(forKey: Self.storageKey)
        apply()
    }

    private func apply() {
        let id = ThemeRule.shown(selected: selected, previewing: previewing, status: status)
        guard id != palette.id else { return }
        palette = ThemePalette.find(id)
    }
}
