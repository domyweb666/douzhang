import Foundation

/// 完整版的兩樣：匯出表格、寫進行事曆。
extension AppModel {
    /// 匯出表格：在背景整理（一年份幾千筆），好了才開系統的分享選單。
    /// 分享完刪暫存檔跟備份同一條路（exportFinished）。
    func exportTable() {
        guard FullRule.allows(.table, status: fullStatus), !makingTable else { return }
        // 本機檔讀不懂時手上是空白的那份：不給一張空表讓人以為紀錄沒了
        backupProblem = unreadable ? .exportFailed : nil
        guard !unreadable else { return }
        makingTable = true
        let state = state
        let now = TimeText.nowMillis()
        let folder = FileManager.default.temporaryDirectory
        Task {
            let url = await Task.detached(priority: .userInitiated) {
                TableFile.write(state, now: now, into: folder)
            }.value
            makingTable = false
            share(table: url)
        }
    }

    /// 整理的途中離開了設定、清除了資料，或已經開著備份的分享選單：這一份不要了，刪掉。
    private func share(table url: URL?) {
        guard let url else {
            backupProblem = .exportFailed
            return
        }
        guard page == .pack, exportFile == nil else {
            try? FileManager.default.removeItem(at: url)
            return
        }
        exportFile = ExportFile(url: url)
    }

    /// 剛按了收下。只有這條路會寫行事曆：匯入的、別台同步來的都不經過這裡。
    func noteCalendar(_ run: FocusRun?) {
        guard let run, let entry = CalendarRule.entry(run, in: state) else { return }
        calendar.kept(entry)
    }
}
