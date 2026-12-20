import Foundation

/// 更新提示記在這支手機上的四件事（UserDefaults，不進備份、不同步）：
/// 開關、上次哪一天查過、已經提示過哪一版、上次開啟時是哪一版。
struct UpdateNoticeStore {
    var defaults: UserDefaults
    var prefix: String

    private func key(_ name: String) -> String {
        "\(prefix).\(name)"
    }

    /// 設定頁「產品更新」開關。沒設過是開著
    var isEnabled: Bool {
        get { defaults.object(forKey: key("enabled")) as? Bool ?? true }
        nonmutating set { defaults.set(newValue, forKey: key("enabled")) }
    }

    /// 上次查詢是哪一天（使用者所在時區的日曆日，成功失敗都算）
    var lastCheckDay: String? {
        get { defaults.string(forKey: key("lastCheckDay")) }
        nonmutating set { defaults.set(newValue, forKey: key("lastCheckDay")) }
    }

    /// 已經提示過的最新版本號：這一版不再跳，有更新的才再跳
    var promptedVersion: String? {
        get { defaults.string(forKey: key("promptedVersion")) }
        nonmutating set { defaults.set(newValue, forKey: key("promptedVersion")) }
    }

    /// 上次開啟時的版本。沒有紀錄＝全新安裝（或第一次裝到有這個模組的版本）
    var lastOpenedVersion: String? {
        get { defaults.string(forKey: key("lastOpenedVersion")) }
        nonmutating set { defaults.set(newValue, forKey: key("lastOpenedVersion")) }
    }

    /// 測試開關「清除更新提示紀錄」：三筆紀錄清掉，開關不動
    func clearRecords() {
        for name in ["lastCheckDay", "promptedVersion", "lastOpenedVersion"] {
            defaults.removeObject(forKey: key(name))
        }
    }

    /// 這一刻在使用者時區是哪一天（2026-12-20）
    static func day(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
}
