import Foundation

/// 八套主題的代號。存進手機的是 rawValue，改了她選過的就忘了。
/// 順序就是主題頁的順序：茄紫第一（預設、免費），後面七套照蒜日子。
enum ThemeID: String, CaseIterable {
    case qiezi, sage, hongdou, qingci, lanran, shibing, yuni, shuimo

    /// 存的字認不得（舊版、資料壞掉）就用茄紫
    init(stored: String?) {
        self = stored.flatMap(ThemeID.init(rawValue:)) ?? .qiezi
    }
}

/// 主題「能不能用」的規則。純函式，不碰 StoreKit、不碰儲存。照蒜日子的 ThemeAccess。
enum ThemeRule {
    /// 不用買就能用的那套
    static let free = ThemeID.qiezi

    /// 這套能不能正式選進設定：免費的、或確定買了完整版
    static func canApply(_ id: ThemeID, status: FullStatus) -> Bool {
        id == free || status == .owned
    }

    /// 畫面實際用哪一套。
    /// - 試看中：用試看的那套。試看只放在記憶體，離開主題頁就清掉。
    /// - 選的是要買的那幾套、但確定沒買（沒買過、退款）：用茄紫。選的留著，買回來自己回來。
    /// - 這次打開還不知道買了沒：先照選的畫。選得進去就是當時買了，不先閃一下茄紫再換回來。
    static func shown(selected: ThemeID, previewing: ThemeID?, status: FullStatus) -> ThemeID {
        if let previewing {
            return previewing
        }
        return selected == free || status != .notOwned ? selected : free
    }
}
