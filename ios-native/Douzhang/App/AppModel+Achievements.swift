import Foundation

/// 成就（多米 12-10：番茄鐘「加入成就」）。紀錄變了就算一次現在拿到哪些，新的從上面跳提示。
/// 只看存著的番茄：作廢的不算、不數連續；拿到的不會拿走，清除所有資料才一起清。
extension AppModel {
    /// 讀完檔、存檔、匯入、同步拉下來之後都叫。讀不懂的本機檔不算：那份不是真的紀錄。
    /// quiet：整份換掉（匯入）時只記不跳。
    func syncAchievements(quiet: Bool = false) {
        guard loaded, !unreadable else { return }
        achievements.sync(earned: TomatoAchievements.earned(state), quiet: quiet)
    }
}

@MainActor
extension TomatoAchievements {
    /// 番茄帳的成就本，存在這支手機的 UserDefaults。
    static func book(defaults: UserDefaults? = .standard) -> VeggieAchievementBook {
        VeggieAchievementBook(app: app, all: all, defaults: defaults)
    }
}
