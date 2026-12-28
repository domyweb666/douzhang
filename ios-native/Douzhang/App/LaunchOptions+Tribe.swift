import Foundation

/// 部落的截圖走查：開包定格、雲與樹定格、祭典一種一種看（"tribe-" 開頭的頁名）。
extension LaunchOptions {
    /// "tribe-sack-A-end" → "A-end"：首頁真的那一趟開包定格在那一刻（字同 SackSampleShot）。
    /// 等級從紀錄算，跟寫的不一樣就不擺（make_state.py 的 sack-*）
    static var tribeSack: SackSampleShot? {
        let page = value("DOUZHANG_PAGE")
        let head = "tribe-sack-"
        return page.hasPrefix(head) ? SackSampleShot(String(page.dropFirst(head.count))) : nil
    }

    /// "tribe-air-30.4"：雲與樹定格在第 30.4 秒的樣子（PixelBreeze）。待機在首頁，休息在整頁部落。
    /// "tribe-sunup-fade" 的雲固定飄開幾格，看是不是從那裡淡掉
    static var tribeAir: Double? {
        if tribeSunup == .fade {
            return 24
        }
        let page = value("DOUZHANG_PAGE")
        let head = "tribe-air-"
        return page.hasPrefix(head) ? Double(page.dropFirst(head.count)) : nil
    }

    /// "tribe-show-glow"、"-lamps"、"-fire"、"-sky"：點過的祭典只畫這幾種，一種一種看得清楚
    static func shows(_ all: [TreeShow: [String]]) -> [TreeShow: [String]] {
        let picks: [TreeShow]
        switch value("DOUZHANG_PAGE") {
        case "tribe-show-glow": picks = [.glow]
        case "tribe-show-lamps": picks = [.lanterns]
        case "tribe-show-fire": picks = [.bonfire, .sparks, .fireflies]
        case "tribe-show-sky": picks = [.aurora, .rainbow, .kite, .stars]
        default: return all
        }
        return all.filter { picks.contains($0.key) }
    }
}
