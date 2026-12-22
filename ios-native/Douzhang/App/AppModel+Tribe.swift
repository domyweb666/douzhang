import Foundation

/// 部落的擺法跟著備份與同步走的接點。小本子是 DouzhangApp 的，開 app 時接上來一次；
/// 沒接（測試、畫面還沒出來就被叫醒）就是 nil，備份與同步照舊只有番茄。
extension AppModel {
    var tribe: TribeBook? {
        cloud.tribe
    }

    /// 接上小本子：之後匯出、自動備份、同步都帶著擺法；它每次存檔就讓同步看一次要不要傳。
    func attach(_ book: TribeBook) {
        cloud.tribe = book
        book.onChange = { [weak self] in self?.cloud.saved() }
    }

    /// 要匯出、要自動備份的字加上部落那一欄。沒接小本子、地上是空的、原文讀不懂：原文照舊。
    func withTribe(_ text: String) -> String {
        guard let tribe else { return text }
        return BackupTribe.spliced(text, plots: tribe.plots)
    }
}
