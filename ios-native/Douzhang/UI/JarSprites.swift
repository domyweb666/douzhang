import SwiftUI
import UIKit

/// 每種顏色（五色各三階，同色分深淺）的番茄先畫成一張圖：一週一百顆時，每格每顆都畫十幾筆太重，先畫好每格只剩位移、旋轉、縮放。
/// 畫成最大那顆的大小，畫面上只縮不放，縮小比放大清楚。
/// 螢幕倍率變了、換了深淺模式（深一階兩個模式不一樣）就整批重畫；平常每格直接拿。
/// 畫圖的那一下不在畫面裡、拿不到深淺模式，所以用那個模式的色碼畫，不用跟著深淺換的顏色。
@MainActor
final class JarSprites {
    private struct Made: Equatable {
        var scale: CGFloat
        var tints: TomatoTints
        var dark: Bool
    }

    /// 同一色同一階畫出來一樣（舊的紅、橘都是娛樂那色），共用一張
    private struct Key: Hashable {
        var tone: TomatoTone
        var step: Int
    }

    private static let size = JarTuning.standard.radius * JarTuning.standard.sizeMax * 2
    private var images: [Key: Image] = [:]
    private var made: Made?

    /// 畫不出來（沒有圖）回 nil，呼叫端照原本一筆一筆畫。
    func image(_ tint: TagTint, tints: TomatoTints, dark: Bool, scale: CGFloat) -> Image? {
        let now = Made(scale: scale, tints: tints, dark: dark)
        if now != made {
            images = [:]
            made = now
        }
        let key = Key(tone: tint.color.tone, step: tint.step % TagTint.steps)
        if let done = images[key] {
            return done
        }
        let tomato = TomatoView(fill: tints.rgb(tint, dark: dark).color, size: JarSprites.size)
        let renderer = ImageRenderer(content: tomato)
        renderer.scale = scale
        guard let picture = renderer.uiImage else { return nil }
        let done = Image(uiImage: picture).interpolation(.high)
        images[key] = done
        return done
    }
}
