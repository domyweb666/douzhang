import SwiftUI
import UIKit
import VeggieKit

/// 設定頁的一區：標題、羊皮紙面板（裡面是一列列）。footer 只給出錯與結果用，不放常駐說明。
/// 介面改版 DD6：白色圓角卡換成像素框的面板（PixelPanel），標題換粗字。
struct SettingsSection<Content: View>: View {
    var title: String?
    var footer: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            if let title {
                Text(title)
                    .font(Tokens.PixelSettings.headFont)
                    .foregroundStyle(Tokens.Pixel.ink)
                    .accessibilityAddTraits(.isHeader)
            }
            PixelPanel { content }
            if let footer, !footer.isEmpty {
                PixelSettingsNote(text: footer)
                    .padding(.horizontal, Tokens.Layout.cardPad)
            }
        }
    }
}

/// 列與列之間的分隔線：2 點的暗階羊皮紙。
struct SettingsDivider: View {
    var body: some View {
        PixelDivider()
    }
}

/// 設定頁的一列（樣子是 PixelSettingsRow）：名字、右邊的值；可點的列尾有箭頭。
/// icon 是改版前列前面的系統圖示：像素介面的列前面沒有圖示，值留著、不畫。
/// danger＝紅字（只有清除所有資料）。
struct SettingsRow: View {
    var icon: String
    var label: String
    var value: String?
    var accessory = VeggieRow.Accessory.push
    var danger = false
    var action: (() -> Void)?

    var body: some View {
        if let action {
            Button(action: action) { row(accessory) }.buttonStyle(FadeStyle())
        } else {
            row(.none)
        }
    }

    private func row(_ tail: VeggieRow.Accessory) -> some View {
        PixelSettingsRow(label: label, value: value, tail: tail, danger: danger)
    }
}

/// 設定頁的一列開關：名字加像素開關。讀屏照舊念成一個開關（名字、開著還是關著、點兩下切換），
/// 所以左邊那行字不另外念。不能按的時候整列變淡。
struct SettingsToggle: View {
    var icon: String
    var label: String
    var isOn: Bool
    var onChange: (Bool) -> Void

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        HStack(spacing: Tokens.PixelSettings.rowGap) {
            Text(label)
                .font(Tokens.PixelSettings.rowFont)
                .foregroundStyle(Tokens.Pixel.ink)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityHidden(true)
            PixelToggle(label: label, isOn: isOn, onChange: onChange)
        }
        .padding(.vertical, Tokens.Layout.tight)
        .frame(minHeight: Tokens.PixelSettings.rowTall)
        .opacity(isEnabled ? 1 : Tokens.Opacity.pressed)
    }
}

/// 系統的分享選單（匯出備份用）。關掉時回報，呼叫端刪暫存檔。
struct ShareSheet: UIViewControllerRepresentable {
    var url: URL
    var onDone: () -> Void

    func makeUIViewController(context _: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in onDone() }
        return controller
    }

    func updateUIViewController(_: UIActivityViewController, context _: Context) {}
}
