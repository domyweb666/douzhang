import SwiftUI
import UIKit
import WidgetKit

/// 小工具放進選單時的名字與說明。擴充編不進 Words，這幾句只有這裡用。
enum TribeWidgetWords {
    static let name = "專注部落"
    static let homeNote = "今天專注了多久；專注中看剩幾分。"
    static let lockNote = "鎖定畫面上看今天專注了多久、這一趟剩幾分。"
}

/// 時間軸上的一筆：那一刻、app 寫的那一包、部落的小圖（平常與專注中各一組）。
struct TribeEntry: TimelineEntry {
    let date: Date
    let pack: WidgetPack
    let scenes: [WidgetScene: WidgetSceneArt]

    var face: WidgetFace {
        pack.face(at: date)
    }

    var today: WidgetToday? {
        pack.shownToday(at: date)
    }

    /// 這一刻窗裡放哪一張：專注中是天色亮的那張
    var scene: WidgetSceneArt {
        scenes[face.isFocus ? .focus : .idle] ?? WidgetSceneArt()
    }
}

/// 讀 app 寫在 App Group 資料夾的那一包，照 WidgetPack.moments 排時間軸：
/// 還沒開始一筆（加半夜歸零那一筆）；專注中一分鐘一筆到到點，再一筆到了。
/// 排完就不再自己要（.never）：狀態變了 app 會叫系統重畫（App/WidgetShelf）。
/// 讀不到那一包（app 更新後還沒開過）就畫沒有資料的樣子。
struct TribeProvider: TimelineProvider {
    func placeholder(in _: Context) -> TribeEntry {
        TribeEntry(date: .now, pack: .blank, scenes: [:])
    }

    func getSnapshot(in context: Context, completion: @escaping (TribeEntry) -> Void) {
        completion(Self.entries(now: .now).first ?? placeholder(in: context))
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<TribeEntry>) -> Void) {
        completion(Timeline(entries: Self.entries(now: .now), policy: .never))
    }

    private static func entries(now: Date) -> [TribeEntry] {
        let folder = WidgetStore.folder
        let pack = WidgetStore.load(from: folder) ?? .blank
        let scenes = Self.scenes(in: folder)
        return pack.moments(from: now).map { TribeEntry(date: $0, pack: pack, scenes: scenes) }
    }

    private static func scenes(in folder: URL?) -> [WidgetScene: WidgetSceneArt] {
        guard let folder else { return [:] }
        var found: [WidgetScene: WidgetSceneArt] = [:]
        for scene in WidgetScene.allCases {
            found[scene] = WidgetSceneArt(
                light: image(WidgetStore.sceneURL(scene, dark: false, in: folder)),
                dark: image(WidgetStore.sceneURL(scene, dark: true, in: folder))
            )
        }
        return found
    }

    private static func image(_ url: URL) -> UIImage? {
        UIImage(contentsOfFile: url.path)
    }
}

/// 桌面的小工具：小的是營火（丙）、中的是部落的窗（乙）。待機模式是系統把小的放大、拿掉底色。
struct TribeToday: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetStore.homeKind, provider: TribeProvider()) { entry in
            TribeHomeView(entry: entry)
        }
        .configurationDisplayName(TribeWidgetWords.name)
        .description(TribeWidgetWords.homeNote)
        .supportedFamilies([.systemSmall, .systemMedium])
        // 中的那張的窗要貼到邊；小的自己留邊
        .contentMarginsDisabled()
    }
}

struct TribeHomeView: View {
    let entry: TribeEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .systemMedium {
            WidgetMediumView(
                pack: entry.pack,
                face: entry.face,
                today: entry.today,
                scene: entry.scene
            )
            .containerBackground(for: .widget) { entry.pack.inks.paper.color }
        } else {
            WidgetSmallView(pack: entry.pack, face: entry.face, today: entry.today)
                .containerBackground(for: .widget) { entry.pack.inks.soil.color }
        }
    }
}

/// 鎖定畫面的三種：圓的、長的、時間上面那一行。
struct TribeLock: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetStore.lockKind, provider: TribeProvider()) { entry in
            TribeLockView(entry: entry)
        }
        .configurationDisplayName(TribeWidgetWords.name)
        .description(TribeWidgetWords.lockNote)
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct TribeLockView: View {
    let entry: TribeEntry

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryCircular:
            WidgetCircleView(pack: entry.pack, face: entry.face, today: entry.today)
                .containerBackground(for: .widget) { AccessoryWidgetBackground() }
        case .accessoryRectangular:
            WidgetRectView(pack: entry.pack, face: entry.face, today: entry.today)
                .containerBackground(for: .widget) { Color.clear }
        default:
            WidgetInlineView(pack: entry.pack, face: entry.face, today: entry.today)
                .containerBackground(for: .widget) { Color.clear }
        }
    }
}
