import Foundation
import VeggieKit

/// 備份三件事：匯出、匯入、清除。確認框由畫面用系統的 alert 問，這裡只做事。
extension AppModel {
    /// 要匯出的字。本機檔讀不懂時，匯出的是那份讀不懂的原文，不是空白。
    private func savedText() -> String? {
        if unreadable {
            flushSaves()
            return try? file.readRaw()
        }
        return try? StateEncoding.text(state)
    }

    /// 匯出：寫到暫存檔，畫面接著開系統的分享選單。
    func exportBackup() {
        backupProblem = nil
        let folder = FileManager.default.temporaryDirectory
        let now = TimeText.nowMillis()
        guard let text = savedText(),
              let url = BackupFiles.writeExport(withBooks(text), now: now, into: folder)
        else {
            backupProblem = .exportFailed
            return
        }
        exportFile = ExportFile(url: url)
    }

    /// 分享選單關掉之後：刪掉暫存檔。刪不掉也沒關係，系統清暫存時會清。
    func exportFinished() {
        if let done = exportFile {
            try? FileManager.default.removeItem(at: done.url)
        }
        exportFile = nil
    }

    /// 匯入：使用者在系統的檔案選取器選好了。取消不算錯。
    /// 讀得懂之後先把現在存著的原文自動備份一份，備份不成就不匯；都好了才問要不要換掉。
    func importPicked(_ result: Result<URL, Error>) {
        backupProblem = nil
        // 上一次選的檔帶的部落擺法與出門紀錄不留到這一次
        tribe?.dropHeld()
        trips?.dropHeld()
        guard case let .success(url) = result else { return }
        switch BackupFiles.readImport(url) {
        case let .failure(problem):
            backupProblem = problem
        case let .success(imported):
            if backUpCurrent() {
                pendingImport = imported
                // 檔裡帶的部落擺法先拿著，按了「換掉」才換；沒帶就是 nil，現有的擺法留著
                tribe?.hold(BackupFiles.readTribe(url))
                trips?.hold(BackupFiles.readTrips(url))
            }
        }
    }

    /// 匯入前的自動備份。備份不成就不匯，設定頁寫那一句。
    private func backUpCurrent() -> Bool {
        let isDone = backUpSaved()
        if !isDone {
            backupProblem = .backupFailed
        }
        return isDone
    }

    /// 把現在存著的原文自動備份一份（匯入前、第一次同步前）。什麼都還沒存過就沒有東西要備份。
    /// 讀不到現在的資料就不知道要備份什麼：算沒備份成。
    func backUpSaved() -> Bool {
        // 存檔在背景寫：還沒落地的不等，備份到的會是舊的那份
        flushSaves()
        let raw: String?
        do {
            raw = try file.readRaw()
        } catch {
            return false
        }
        guard let raw else { return true }
        let now = TimeText.nowMillis()
        guard backups.autoBackup(withBooks(raw), now: now) else { return false }
        lastBackup = now
        return true
    }

    /// 按了「換掉」才寫。
    func confirmImport(_ imported: AppState) {
        pendingImport = nil
        wiped = false
        replaceAll(Machine.settle(imported, now: TimeText.nowMillis(), zone: Store.zoneNow()))
        tribe?.adoptHeld(now: TimeText.nowMillis())
        // 出門紀錄是合進來，不是換掉
        trips?.adoptHeld(now: TimeText.nowMillis())
    }

    /// 拿著的部落擺法不在這裡丟：確認框收掉時系統會先叫到這裡、才輪到「換掉」那顆鈕，
    /// 在這裡丟的話按了換掉也換不到。下一次選檔（importPicked）才丟。
    func cancelImport() {
        pendingImport = nil
    }

    /// 清除所有資料：清乾淨，含自動備份；擋板解開，選過要擋的 app 也忘掉；
    /// 外觀立刻回跟隨系統、主題回藕紫，觸覺回饋回到預設的開。不動購買。
    /// 開著、或雲端可能有一份的，先關同步再清：不然下一次拉，資料又全部回來（準則 5-26）。
    /// erasingCloud 是當場問到的答案；雲端沒有這台的就不碰 iCloud。
    func wipeAll(erasingCloud: Bool = false) {
        if cloud.isOn || cloud.hasCopy {
            cloud.wipe(erasing: erasingCloud)
        }
        let removed = backups.removeAutoBackups()
        forgetShield()
        calendar.reset()
        lastBackup = backups.lastAutoBackupAt()
        backupProblem = removed ? nil : .backupsLeft
        wiped = true
        achievements.reset()
        pulses.removed += 1
        UserDefaults.standard.removeObject(forKey: Appearance.storageKey)
        Appearance.system.apply()
        ThemeState.shared.reset()
        // 這次震不震（拿掉、換回主畫面、出錯）照清除前的開關：晚一拍才讓開關回到預設的開
        Task {
            try? await Task.sleep(for: .milliseconds(Params.tickMs))
            UserDefaults.standard.removeObject(forKey: VeggieHaptics.storageKey)
        }
        replaceAll(Store.blank())
        page = .home
    }
}
