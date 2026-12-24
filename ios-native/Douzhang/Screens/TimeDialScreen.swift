import SwiftUI

/// 待機點大時間開的整頁：滑刻度尺改下一顆多長。只算下一顆，標籤原本的長度不動（要改在標籤那裡改）；
/// 多米 12-10：「換時間不該改掉原有的預設時間，因為一個可能是例外」。按「完成」才算，按「取消」什麼都不變。
/// 介面改版 DD8：大旗子換成標籤色的色塊（跟首頁土層上標籤鈕同一個記號），大數字換成點陣數字。
struct TimeDialScreen: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    var type: TagType

    @State private var minutes: Int

    init(type: TagType, len: Double) {
        self.type = type
        _minutes = State(initialValue: Int(SettingsLogic.nearestLen(len)))
    }

    var body: some View {
        VStack(spacing: .zero) {
            TextButton(label: Words.cancel, tone: .secondary, flush: true) { dismiss() }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Tokens.Layout.screenMargin)
                .padding(.top, Tokens.Layout.item)
            Spacer(minLength: .zero)
            PixelSwatch(
                color: Tokens.Tomato.fill(model.state.tint(of: type)),
                size: Tokens.PixelPatch.dialSwatch,
                edge: Tokens.Pixel.unit
            )
            Text(type.name)
                .font(Tokens.Fonts.title3)
                .foregroundStyle(Tokens.Pixel.ink)
                .lineLimit(1)
                .padding(.horizontal, Tokens.Layout.screenMargin)
                .padding(.top, Tokens.Layout.item)
            number
                .padding(.top, Tokens.Layout.section)
            MinuteRuler(minutes: $minutes)
                .padding(.top, Tokens.Layout.item)
            DialPointer()
                .fill(Tokens.Pixel.main)
                .frame(width: Tokens.Dial.pointerWidth, height: Tokens.Dial.pointerHeight)
                .padding(.top, Tokens.Layout.item)
                .accessibilityHidden(true)
            Spacer(minLength: .zero)
            BigButton(label: Words.dialDone, action: done)
                .frame(width: Tokens.Dial.doneWidth)
                .padding(.bottom, Tokens.Layout.section)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Tokens.Pixel.parch.ignoresSafeArea())
    }

    /// 選中的幾分鐘。滑的時候要跟手，數字直接換、不滾動；讀屏由刻度尺念。
    /// 介面改版 DD8：換成點陣數字（跟首頁的大時間一樣一格 6 點，每個數字一樣寬，不跟系統字級放大）。
    /// 點陣數字沒有字的基線，當成底邊：跟「分」的基線對齊。
    private var number: some View {
        HStack(alignment: .firstTextBaseline, spacing: Tokens.Layout.tight) {
            PixelDigits(
                text: String(minutes),
                cell: Tokens.Pixel.digitBig,
                color: Tokens.Pixel.main
            )
            Text(Words.minuteUnit)
                .font(Tokens.Fonts.title3)
                .foregroundStyle(Tokens.Pixel.inkSub)
        }
        .accessibilityHidden(true)
    }

    private func done() {
        model.setOnceLen(type, len: Double(minutes))
        dismiss()
    }
}

/// 刻度尺正下方指著選中那格的三角形。
struct DialPointer: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
