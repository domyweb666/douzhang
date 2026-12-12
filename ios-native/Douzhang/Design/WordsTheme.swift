import Foundation

/// 主題的字：設定「一般」那一列、主題頁、八套的名字與一句說明。名字與說明後七套照蒜日子。
extension Words {
    static let theme = "主題"
    static let themeDone = "完成"
    static let themeTrying = "試看中"
    /// 試看中才出現在列表下面的一行（設定頁不放常駐說明，這是結果）
    static func themeTryingLine(_ back: String) -> String {
        "離開這一頁就換回「\(back)」。"
    }

    static let themePreviewA11y = "主題預覽：用範例畫的卡片、膠囊、按鈕與番茄，會跟著你點的主題換色"
    /// 預覽卡片上的範例：在做什麼、長度；兩顆膠囊用預設標籤的前兩個；按鈕用「開始」
    static let themePreviewDoing = "寫第三節"
    static let themePreviewLen = "25 分"

    static func themeRowA11y(_ name: String, note: String, locked: Bool, trying: Bool) -> String {
        var text = "\(name)，\(note)"
        if locked {
            text += "，要完整版"
        }
        if trying {
            text += "，\(themeTrying)"
        }
        return text
    }

    static func themeName(_ id: ThemeID) -> String {
        switch id {
        case .qiezi: "茄紫"
        case .sage: "鼠尾草"
        case .hongdou: "紅豆湯"
        case .qingci: "青瓷"
        case .lanran: "藍染"
        case .shibing: "柿餅"
        case .yuni: "芋泥"
        case .shuimo: "水墨"
        }
    }

    static func themeNote(_ id: ThemeID) -> String {
        switch id {
        case .qiezi: "暖白底，茄子紫"
        case .sage: "淺灰底，鼠尾草綠"
        case .hongdou: "米白底，豆沙紅"
        case .qingci: "冷白底，青綠"
        case .lanran: "灰藍底，靛藍"
        case .shibing: "米色底，柿子橘"
        case .yuni: "淡紫灰底，芋頭紫"
        case .shuimo: "宣紙底，黑字朱點"
        }
    }
}
