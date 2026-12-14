import Foundation

/// 設定頁「成就」下面那張主題卡的字（12-13 晚上，交件 M）。主題名沿用 WordsTheme.swift 的 themeName。
extension Words {
    /// 卡最下面那句灰字。12-15 起番茄五色不跟主題換，前面那排番茄色小圓拿掉、後半句也拿掉
    static let themeCardLine = "點一下就換"
    /// 卡上面「主題　藕紫 ›」那一列，點了開主題頁（每套的說明、試看、購買）
    static let themeCardMoreHint = "打開主題頁，看每一套的說明"

    static func themeCardHeadA11y(_ name: String) -> String {
        "\(theme)，現在是\(name)"
    }

    /// 一個圓片：主題名，要買的加「要完整版」；選中由讀屏自己念「已選取」
    static func themeChipA11y(_ name: String, locked: Bool) -> String {
        locked ? "\(name)，要完整版" : name
    }
}
