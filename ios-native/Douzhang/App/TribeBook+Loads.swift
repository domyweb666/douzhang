import Foundation

/// 收下那一趟的包先裝什麼：記憶體當場換好（接著就要重算部落），檔在背景寫，收下那一下才不掉格。
extension TribeBook {
    /// 寫成之前被關掉：那一趟照標籤帶，份數不少。原檔還沒整理好的那幾種照舊當場寫。
    func keep(loads next: [GroveLoad], tripKey: String) {
        guard !next.isEmpty || loads[tripKey] != nil else { return }
        loads[tripKey] = next.isEmpty ? nil : next
        guard let writer, !isUnread, !isOld else {
            save()
            return
        }
        // 存成了才傳（cloudSheet）
        isSaved = false
        writer.write(saved) { [weak self] error in self?.wrote(error) }
    }

    /// 等背景那一份寫完：進背景之前。沒有在寫就什麼都不做。
    func flush() {
        switch writer?.flush() {
        case .success?: wrote(nil)
        case let .failure(error)?: wrote(error)
        case nil: break
        }
    }

    private func wrote(_ error: Error?) {
        isSaved = error == nil
        if let error {
            TribeBook.note("tribe book not saved", error)
        }
        onChange?()
    }
}
