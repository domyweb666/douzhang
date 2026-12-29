import SwiftUI

/// 設定 → 使用說明（12-28，照豆鍵那一頁）：一段一個面板，一句一列。只有字，沒有按鈕。
struct SettingsGuidePage: View {
    @Environment(TribeBook.self) private var tribe: TribeBook?

    var body: some View {
        SettingsTextPage(title: WordsGuidePage.title) {
            ForEach(WordsGuidePage.parts(withTribe: tribe?.isOn == true)) { part in
                SettingsTextBlock(title: part.title, lines: part.lines)
            }
        }
    }
}

/// 設定 → 新功能：寫過的版本一版一個面板，新的在上。字跟更新後跳出來的那一頁是同一份（WhatsNewNotes）。
struct SettingsNewsPage: View {
    var body: some View {
        SettingsTextPage(title: WordsGuidePage.news) {
            ForEach(WhatsNewNotes.history(), id: \.version) { page in
                SettingsTextBlock(title: page.version, lines: page.lines)
            }
        }
    }
}

/// 推進來只給人讀的一頁：底色、標題、返回鍵跟專注節奏那一頁（SettingsRhythmPage）一樣。
private struct SettingsTextPage<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Layout.section) { content }
                .padding(.top, Tokens.Layout.section)
                .padding(.bottom, Tokens.Layout.bottomClear)
        }
        .scrollIndicators(.hidden)
        .background(Tokens.Pixel.parch.ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Tokens.Pixel.parch, for: .navigationBar)
        .tint(Tokens.Pixel.ink)
    }
}

/// 一段：標題，下面一個面板，一句一列、中間隔一條線。
private struct SettingsTextBlock: View {
    var title: String
    var lines: [String]

    var body: some View {
        SettingsSection(title: title) {
            ForEach(Array(lines.enumerated()), id: \.offset) { item in
                if item.offset > 0 {
                    SettingsDivider()
                }
                Text(item.element)
                    .font(Tokens.Fonts.body)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, Tokens.Space.m)
            }
        }
    }
}
