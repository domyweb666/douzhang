import Foundation

/// 出門紀錄的小本子跟殼的接點：備份與同步帶著它走。
extension AppModel {
    var trips: TripBook? {
        cloud.trips
    }

    /// 接上小本子：之後匯出、自動備份、同步都帶著出門紀錄；它每次存檔就讓同步看一次要不要傳。
    func attach(_ book: TripBook) {
        cloud.trips = book
        book.onChange = { [weak self] in self?.cloud.saved() }
    }
}
