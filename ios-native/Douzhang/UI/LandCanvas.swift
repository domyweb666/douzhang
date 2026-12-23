import SwiftUI

private typealias Land = Tokens.Land

/// 迷霧地圖：從 top 那格開始畫 columns × rows 格，大小就是格數 × Tokens.Land.cell。
/// 兩張小圖疊起來：地面與霧（內容變了才重畫）、會動的（每秒八格）。放大交給系統，
/// 外面整塊搬動、包在捲動區裡拖，都不會重畫。讀屏略過、不收點擊，由外面處理。
struct LandCanvas: View, Equatable {
    var scene: LandScene
    var top: LandSpot
    var columns: Int
    var rows: Int
    /// 看不到、正在拖的時候停住會動的那一層
    var paused = false

    var body: some View {
        let window = LandWindow(top: top, columns: columns, rows: rows)
        ZStack {
            LandGround(plate: LandPlate(scene, window: window))
            LandLive(scene: scene, window: window, paused: paused)
        }
        .frame(
            width: CGFloat(window.columns) * Land.cell,
            height: CGFloat(window.rows) * Land.cell
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// 不會動的那一層：地面、霧、站在上面的東西。
private struct LandGround: View {
    var plate: LandPlate

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        LandPicture(image: LandPlates.shared.image(plate, dark: colorScheme == .dark))
    }
}

/// 會動的那一層。時刻在這裡面讀，每一格畫面只重算這一層。
private struct LandLive: View {
    var scene: LandScene
    var window: LandWindow
    var paused: Bool

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        let painter = LandLivePainter(scene: scene, window: window, dark: colorScheme == .dark)
        let still = reduceMotion
        let rests = paused || still || scenePhase == .background
        TimelineView(.animation(minimumInterval: Land.beat, paused: rests)) { timeline in
            // 減少動態固定畫第一格
            let frame = still ? 0 : LandClock.frame(timeline.date)
            LandPicture(image: painter.image(frame: frame))
        }
    }
}

/// 小圖放大到整塊：一個像素對到整數個螢幕像素，不補間才不會糊。
private struct LandPicture: View {
    var image: CGImage?

    var body: some View {
        if let image {
            Image(decorative: image, scale: 1)
                .resizable()
                .interpolation(.none)
                .antialiased(false)
        }
    }
}

enum LandClock {
    /// 現在是第幾格畫面，0 到 frameLap - 1。時鐘壞掉也不會是負的
    static func frame(_ date: Date) -> Int {
        let lap = Double(Land.frameLap) * Land.beat
        let past = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: lap)
        return TribeRule.whole((past < 0 ? past + lap : past) / Land.beat) % Land.frameLap
    }
}

/// 畫好的地面。首頁、整張、見聞卡來回切不用重畫；只留最近用過的幾張。
@MainActor
final class LandPlates {
    static let shared = LandPlates()

    private struct Kept {
        var plate: LandPlate
        var dark: Bool
        var image: CGImage
    }

    /// 最近用過的排最後
    private var kept: [Kept] = []

    var count: Int {
        kept.count
    }

    func image(_ plate: LandPlate, dark: Bool) -> CGImage? {
        if let index = kept.firstIndex(where: { $0.dark == dark && $0.plate == plate }) {
            let found = kept.remove(at: index)
            kept.append(found)
            return found.image
        }
        guard let image = LandPlates.paper(plate, dark: dark).image() else { return nil }
        kept.append(Kept(plate: plate, dark: dark, image: image))
        if kept.count > Land.plateMost {
            kept.removeFirst()
        }
        return image
    }

    /// 先畫完所有的地面與霧，再放東西：東西比一格高，才不會被隔壁蓋掉
    nonisolated static func paper(_ plate: LandPlate, dark: Bool) -> LandPaper {
        var brush = LandBrush(
            paper: plate.window.paper,
            inks: .scene(dark: dark),
            noise: LandNoise(seed: plate.seed)
        )
        let cells = Array(zip(plate.window.spots, plate.looks))
        for (spot, look) in cells {
            brush.tile(look, spot: spot, at: plate.window.origin(spot))
        }
        for (spot, look) in cells {
            guard case let .open(yard) = look else { continue }
            brush.thing(yard.thing, at: plate.window.origin(spot))
        }
        return brush.paper
    }
}
