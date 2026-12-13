import SwiftUI
import UIKit

/// 每種顏色的番茄先畫成一張圖：一週一百顆時，每格每顆都畫十幾筆太重，先畫好每格只剩位移、旋轉、縮放。
/// 畫成最大那顆的大小，畫面上只縮不放，縮小比放大清楚。
/// 螢幕倍率變了、換了主題、換了深淺模式（四色跟著換）就整批重畫；平常每格直接拿。
/// 畫圖的那一下不在畫面裡、拿不到深淺模式，所以用那個模式的色碼畫，不用跟著深淺換的顏色。
@MainActor
final class JarSprites {
    private struct Made: Equatable {
        var scale: CGFloat
        var tints: TomatoTints
        var dark: Bool
    }

    private static let size = JarTuning.standard.radius * JarTuning.standard.sizeMax * 2
    private var images: [TomatoTone: Image] = [:]
    private var made: Made?

    /// 畫不出來（沒有圖）回 nil，呼叫端照原本一筆一筆畫。
    func image(_ color: TomatoColor, tints: TomatoTints, dark: Bool, scale: CGFloat) -> Image? {
        let now = Made(scale: scale, tints: tints, dark: dark)
        if now != made {
            images = [:]
            made = now
        }
        let tone = color.tone
        if let done = images[tone] {
            return done
        }
        let tomato = TomatoView(fill: tints.rgb(color, dark: dark).color, size: JarSprites.size)
        let renderer = ImageRenderer(content: tomato)
        renderer.scale = scale
        guard let picture = renderer.uiImage else { return nil }
        let done = Image(uiImage: picture).interpolation(.high)
        images[tone] = done
        return done
    }
}
