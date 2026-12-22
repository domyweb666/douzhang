import Foundation

/// 部落的擺法跟著同步走的那一小段：這台的寫成 `<這台的編號>/tribe.json`，
/// 別台的在 pull 合完番茄之後交給小本子（TribeBook.take）。
extension CloudLink {
    /// 這台的擺法要寫的檔：0 或 1 個。沒接小本子、上次沒存進去（nil）、沒動過部落（空的）都不寫。
    func landParcels(_ sheet: TribeSheet?, device: String) -> [Parcel] {
        guard let sheet, !sheet.isEmpty, let text = TribeWire.text(sheet) else { return [] }
        let data = Data(text.utf8)
        let path = "\(device)/\(TribeWire.fileName)"
        return [Parcel(path: path, data: data, sha: CloudHash.hex(data))]
    }
}

extension SyncFiles.Remote {
    /// 那一台這一趟只讀到擺法或出門紀錄，番茄與標籤的檔一個都沒讀到（還沒下載好、讀不懂）。
    /// 這種不交給番茄的合併：原本這時候等於沒有那一台，多一份空的會讓本機的紀錄被重排一次。
    var isLandOnly: Bool {
        (land != nil || trips != nil) && days.isEmpty && types.isEmpty && removed.isEmpty
    }
}
