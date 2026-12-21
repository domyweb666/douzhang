import SwiftUI

/// 場景上的一棟：哪位神的第幾棟（tier 1 到 3）、那條線的標籤色、蓋到幾成（1 是蓋好了）。
struct PixelBuilding: Equatable {
    var god: TribeGod
    var tier: Int
    var color: TomatoColor
    var share = 1.0
}

/// 村子頁最上面那幅像素場景（遊戲層「神之意志」，12-20 先用程式畫的圖替代）。
/// 照時代換天空與地面；建築照 buildings 的順序在地上排開，多了排兩排、再多就縮小；
/// 嘰喳鳥在左邊、敲門小鬼在右邊，學會儀式之後換成念頭樹洞、守門人。
/// 寬跟著容器、高是寬的固定比例。圓角與外框由呼叫端決定。
/// 對讀屏整幅是一張圖，念 caption；不給就自己組一句。
struct PixelScene: View {
    var era: TribeEra
    var buildings: [PixelBuilding]
    /// 還在出沒的精怪
    var spirits: [TribeSpiritKind]
    /// 已經學會儀式的
    var learned: [TribeSpiritKind]
    var caption: String?
    /// 村民點起火了：收下第一顆番茄之前，右下角是空的
    var hasFire = true

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.displayScale) private var displayScale
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        // 只有營火與還在出沒的精怪會動；減少動態、進背景、沒東西會動時整幅停著
        let paused = reduceMotion || scenePhase == .background || !moves
        let gap = Tokens.TribeArt.beat
        TimelineView(.animation(minimumInterval: gap, paused: paused)) { timeline in
            canvas(beat: paused ? 0 : step(at: timeline.date))
        }
        .aspectRatio(Tokens.TribeArt.sceneAspect, contentMode: .fit)
        .clipped()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(caption ?? spoken)
        .accessibilityAddTraits(.isImage)
    }

    private var moves: Bool {
        let wandering = spirits.contains { !learned.contains($0) }
        return wandering || hasFire && PixelArtScenery.decor(era).cornerAlt != nil
    }

    private var spoken: String {
        PixelWords.scene(
            era: era,
            buildings: buildings.filter { $0.share >= 1 }.count,
            spirits: spirits,
            learned: learned
        )
    }

    /// 現在是第幾拍（0 或 1）
    private func step(at date: Date) -> Int {
        Int(date.timeIntervalSinceReferenceDate / Tokens.TribeArt.beat) % 2
    }

    private func canvas(beat: Int) -> some View {
        let painter = PixelScenePainter(
            era: era,
            buildings: buildings,
            spirits: spirits,
            learned: learned,
            hasFire: hasFire,
            dark: colorScheme == .dark,
            displayScale: displayScale,
            beat: beat
        )
        return Canvas { context, size in
            painter.draw(&context, size: size)
        }
    }
}

/// 讀屏念場景的那句。只有像素圖自己用，所以放這裡，不放 Words。
enum PixelWords {
    static let eraNames: [TribeEra: String] = [
        .stone: "石器時代",
        .farming: "農耕時代",
        .bronze: "青銅時代",
    ]
    static let spiritNames: [TribeSpiritKind: String] = [
        .chatter: "嘰喳鳥",
        .knocker: "敲門小鬼",
    ]
    static let ritualNames: [TribeSpiritKind: String] = [
        .chatter: "念頭樹洞",
        .knocker: "守門人",
    ]
    static let tribe = "村子"
    static let comma = "，"

    /// 例如「石器時代的村子，3 棟建築，村子邊有嘰喳鳥」。沒有的東西不念，不說「0 棟」。
    static func scene(
        era: TribeEra,
        buildings: Int,
        spirits: [TribeSpiritKind],
        learned: [TribeSpiritKind]
    ) -> String {
        var parts = [eraNames[era].map { "\($0)的\(tribe)" } ?? tribe]
        if buildings > 0 {
            parts.append("\(buildings) 棟建築")
        }
        let rituals = learned.compactMap { ritualNames[$0] }
        if !rituals.isEmpty {
            parts.append("裡面有" + rituals.joined(separator: "、"))
        }
        let around = spirits.filter { !learned.contains($0) }.compactMap { spiritNames[$0] }
        if !around.isEmpty {
            parts.append("旁邊有" + around.joined(separator: "、"))
        }
        return parts.joined(separator: comma)
    }
}
