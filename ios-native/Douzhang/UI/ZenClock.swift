import SwiftUI

/// 聚焦模式的大時鐘：分、火炬、秒。聚焦模式與付費頁的預覽用同一份排版。
/// 數字是點陣數字（PixelDigits），跟首頁的大時間同一套字形。
/// 兩個數字各佔火炬旁邊一樣寬的一塊、靠著火炬排，換秒時火炬不會左右動。
/// 數字多高照整個畫面的寬；放不下（安全區、分鐘有三位）就縮到剛好。
struct ZenClock<Torch: View>: View {
    var parts: (minutes: String, seconds: String)
    /// 整個畫面多寬
    var screen: CGFloat
    /// 扣掉左右安全區剩多寬
    var width: CGFloat
    var gap = Tokens.Layout.section
    /// 走完時大小的那支火炬
    @ViewBuilder var torch: (CGFloat) -> Torch

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let side = min(Tokens.ZenLayout.tomatoMax, screen * Tokens.ZenLayout.tomato)
        let room = max(0, (width - side) / 2 - gap)
        let cell = cell(room: room)
        HStack(spacing: gap) {
            number(parts.minutes, cell: cell)
                .frame(width: room, alignment: .trailing)
            torch(side)
            number(parts.seconds, cell: cell)
                .frame(width: room, alignment: .leading)
        }
    }

    /// 一格幾點：照畫面寬算出想要的高，位數多的那一邊放不下就縮。
    /// 往下對到整數個螢幕像素（PixelDigits 是四捨五入，會多出半個像素一格，這裡先讓出來）。
    private func cell(room: CGFloat) -> CGFloat {
        let longer = parts.minutes.count >= parts.seconds.count ? parts.minutes : parts.seconds
        let art = PixelDigitMath.sprite(longer)
        guard art.width > 0, art.height > 0, displayScale > 0 else { return 0 }
        let wanted = min(
            screen * Tokens.ZenLayout.digitTall / CGFloat(art.height),
            room / CGFloat(art.width)
        )
        return max(1, (wanted * displayScale).rounded(.down)) / displayScale
    }

    private func number(_ text: String, cell: CGFloat) -> some View {
        PixelDigits(text: text, cell: cell, color: Tokens.Zen.digit)
    }
}
