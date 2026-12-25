import SwiftUI
import UIKit

/// 鍵盤出來時，把裡面整塊的底邊抬到鍵盤上緣。
/// 原本左右滑三頁是橫的 ScrollView，系統的鍵盤避讓傳不進裡面的 NavigationStack，
/// 支援對話最下面的輸入列會整條被鍵盤蓋住（2026-12-20 雲端截圖），所以自己讓。
/// 三頁在 GG1 拿掉了，這一套原樣搬過去（GG 規格風險 8），沒有改回系統的讓法。
/// 要跟 StrataView 的 ignoresSafeArea(.keyboard) 一起用：少了那行，這裡量到的底邊已經縮到鍵盤上緣，
/// 算出來要讓 0，裡面的 NavigationStack 卻又伸回鍵盤後面。
/// 半頁（sheet）不在那一層裡面，系統會讓，不用這個。
struct KeyboardRoom: ViewModifier {
    /// 只在推進支援對話時讓；設定自己開的半頁有鍵盤時，後面的設定頁不用動
    var active: Bool
    /// 鍵盤上緣在螢幕上的高度。還沒出來過是 nil；收起來時系統給的是螢幕最底下
    @State private var keyboardTop: CGFloat?
    /// 這一塊（還沒讓之前）的底邊在螢幕上的高度
    @State private var bottom = CGFloat.zero

    private var room: CGFloat {
        guard active, let keyboardTop else { return .zero }
        return max(.zero, bottom - keyboardTop)
    }

    func body(content: Content) -> some View {
        content
            .padding(.bottom, room)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.frame(in: .global).maxY
            } action: { edge in
                bottom = edge
            }
            .task { await watchKeyboard() }
    }

    private func watchKeyboard() async {
        let tops = NotificationCenter.default
            .notifications(named: UIResponder.keyboardWillChangeFrameNotification)
            .compactMap { note in
                (note.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect)?.minY
            }
        for await top in tops {
            withAnimation(Tokens.Motion.transition) { keyboardTop = top }
        }
    }
}
