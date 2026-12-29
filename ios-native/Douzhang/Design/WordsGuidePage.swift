import Foundation

/// 設定裡「使用說明」「新功能」兩頁的字（詞彙表 2026-12-28）。
/// 按鈕與頁面的名字從原本的字拿，改名時這裡跟著變。份數照 TribeRule。
enum WordsGuidePage {
    static let title = "使用說明"
    static let news = "新功能"

    /// 一段：標題與幾句話，一句一列
    struct Part: Identifiable {
        var title: String
        var lines: [String]

        var id: String {
            title
        }
    }

    /// 部落關掉的人不列跟部落有關的那幾段
    static func parts(withTribe: Bool) -> [Part] {
        withTribe ? [focus, build, tree, cellar, backup] : [focus, cellarPlain, backup]
    }

    private static let focus = Part(title: "專注一趟", lines: [
        "在主畫面按「\(Words.start)」。要換標籤，點右下角的標籤鈕；要改多長，點上面的大時間。",
        "時間到了會響，回來收下，這趟就記進日記。",
        "中途做不下去就按「\(Words.endShort)」，可以作廢，順手記一下是被什麼打斷的。",
    ])

    private static let build = Part(title: "蓋部落", lines: [
        "收下一趟，村民會搬物資回來。專注越久，搬回來的越多。",
        "點一塊空地，挑一樣東西蓋。小東西一個 \(TribeRule.smallCost) 份。",
        "房子要兩種物資，都夠了才蓋得起來。",
        "蓋錯地方沒關係，點那棟房子，可以搬到別塊地。",
    ])

    private static let tree = Part(title: WordsTree.title, lines: [
        "按鈕在主畫面右上角。點一樣，看得到要哪兩種物資、還差多少。",
        "想先蓋哪一樣，就按「\(WordsGrove.ask(.pin))」，村民會先帶它缺的。",
        "一排蓋好 \(GroveTable.openAt) 樣，下一排就開。",
    ])

    private static let cellar = Part(title: WordsCellar.cellar, lines: [
        "按鈕在主畫面左下角，點了往下走。",
        "「\(WordsCellar.store)」看物資剩多少、時間花在哪。「\(WordsTribeUI.diary)」看哪一天做了什麼、蓋了什麼。",
    ])

    private static let cellarPlain = Part(title: WordsCellar.cellar, lines: [
        "按鈕在主畫面左下角，點了往下走。",
        "「\(WordsCellar.store)」看時間花在哪。「\(WordsTribeUI.diary)」看哪一天做了什麼。",
    ])

    private static let backup = Part(title: "換手機", lines: [
        "紀錄存在這支手機裡。換手機前先在設定的「資料」匯出一份，到新手機再匯入。",
        "買了完整版，可以打開「\(Words.cloudRow)」，同一個 Apple 帳號的手機會一起更新。",
    ])
}
