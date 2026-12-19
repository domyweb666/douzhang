import SwiftUI
import UIKit

/// 暫時的實驗：同一版 app 用環境變數換鍵盤避讓的寫法，量到的數字印在畫面上。只在雲端蓋掉 KeyboardRoom.swift
enum KeyboardProbe {
    static let kind = ProcessInfo.processInfo.environment["KB_KIND"] ?? "now"
}

/// 掛在左右滑三頁的最外層
struct KeyboardProbePager: ViewModifier {
    func body(content: Content) -> some View {
        content.ignoresSafeArea(
            .keyboard,
            edges: ["pager", "pagerSafe"].contains(KeyboardProbe.kind) ? .bottom : []
        )
    }
}

struct KeyboardRoom: ViewModifier {
    var active: Bool
    @State private var keyboardTop: CGFloat?
    @State private var bottom = CGFloat.zero

    private var room: CGFloat {
        guard active, let keyboardTop else { return .zero }
        return max(.zero, bottom - keyboardTop)
    }

    func body(content: Content) -> some View {
        content
            .padding(.bottom, KeyboardProbe.kind == "pagerSafe" ? .zero : room)
            .safeAreaPadding(.bottom, KeyboardProbe.kind == "pagerSafe" ? room : .zero)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.frame(in: .global).maxY
            } action: { edge in
                bottom = edge
            }
            .ignoresSafeArea(.keyboard, edges: KeyboardProbe.kind == "inner" ? .bottom : [])
            .overlay(alignment: .topTrailing) {
                Text("KB \(KeyboardProbe.kind) on=\(active) bottom=\(bottom) top=\(keyboardTop ?? -1) room=\(room)")
                    .font(.caption2)
                    .foregroundStyle(.red)
                    .allowsHitTesting(false)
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
