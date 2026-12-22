import Foundation

/// 出門紀錄跟著同步走的那一小段：這台的寫成 `<這台的編號>/trips.json`，
/// 別台的在 pull 合完番茄之後交給小本子（TripBook.take）。
extension CloudLink {
    /// 這台的出門紀錄要寫的檔：0 或 1 個。沒接小本子、上次沒存進去（nil）、還沒出過門（空的）都不寫。
    func tripParcels(_ sheet: TripSheet?, device: String) -> [Parcel] {
        guard let sheet, !sheet.isEmpty, let text = TripWire.text(sheet) else { return [] }
        let data = Data(text.utf8)
        let path = "\(device)/\(TripWire.fileName)"
        return [Parcel(path: path, data: data, sha: CloudHash.hex(data))]
    }

    /// 別台的擺法與出門紀錄各交給自己的小本子。
    func takeBooks(_ remotes: [SyncFiles.Remote]) {
        tribe?.take(remotes.compactMap(\.land))
        trips?.take(remotes.compactMap(\.trips))
    }
}
