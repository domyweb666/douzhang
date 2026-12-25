import SwiftUI

/// 樣本頁「小工具」：桌面小的（營火）、中的（部落的窗）、鎖定畫面圓的與長的，照實際大小畫，
/// 還沒開始與專注中各一張。畫面跟擴充用的是同一份（Shared/Widget*.swift），資料是假的；
/// 中的那張的部落是照這支手機現在的部落畫的。小工具進不了截圖走查，雲端靠這一區看版面。
/// 上面的鈕不做事。
struct PixelSampleWidgets: View {
    @Environment(AppModel.self) private var model: AppModel?
    @Environment(TribeBook.self) private var book: TribeBook?
    @State private var scenes: [WidgetScene: WidgetSceneArt] = [:]

    private typealias Art = Tokens.WidgetArt

    private var idle: WidgetFace {
        .idle(starts: true)
    }

    private var focus: WidgetFace {
        .focus(left: Art.sampleLeft, part: Art.samplePart)
    }

    var body: some View {
        let pack = sample
        PixelSampleBlock(title: WordsPixelSample.widgets) {
            HStack(spacing: Tokens.Layout.group) {
                small(pack, idle)
                small(pack, focus)
            }
            medium(pack, idle)
            medium(pack, focus)
            HStack(spacing: Tokens.Layout.group) {
                circle(pack, idle)
                circle(pack, focus)
                rect(pack, idle)
            }
            rect(pack, focus)
        }
        .allowsHitTesting(false)
        .task(id: model?.loaded) { paint() }
    }

    /// 假資料：今天 1 小時 20 分、3 趟；專注中在做「寫作」。字與色碼照真的那一包抄。
    private var sample: WidgetPack {
        var pack = WidgetPlan.pack(Store.blank(), now: TimeText.nowMillis())
        pack.doing = WordsPixelSample.widgetDoing
        pack.today = WidgetPlan.today(
            minutes: Art.sampleMinutes,
            trips: Art.sampleTrips,
            until: .distantFuture
        )
        return pack
    }

    /// 專注中那幾張不寫今天多久，其他的寫。
    private func today(_ pack: WidgetPack, _ face: WidgetFace) -> WidgetToday? {
        face.isFocus ? nil : pack.today
    }

    private func small(_ pack: WidgetPack, _ face: WidgetFace) -> some View {
        WidgetSmallView(pack: pack, face: face, today: today(pack, face))
            .frame(width: WidgetTokens.sampleSmall, height: WidgetTokens.sampleSmall)
            .background(pack.inks.soil.color)
            .clipShape(corner)
    }

    private func medium(_ pack: WidgetPack, _ face: WidgetFace) -> some View {
        let art = scenes[face.isFocus ? .focus : .idle] ?? WidgetSceneArt()
        return WidgetMediumView(pack: pack, face: face, today: today(pack, face), scene: art)
            .frame(width: WidgetTokens.sampleMedium, height: WidgetTokens.sampleSmall)
            .background(pack.inks.paper.color)
            .clipShape(corner)
    }

    /// 鎖定畫面的：後面墊一塊深色當桌布，字與營火照深色外觀畫（系統在鎖定畫面給的是白的）。
    private func circle(_ pack: WidgetPack, _ face: WidgetFace) -> some View {
        WidgetCircleView(pack: pack, face: face, today: today(pack, face))
            .frame(width: WidgetTokens.sampleCircle, height: WidgetTokens.sampleCircle)
            .background(WidgetTokens.sampleLock, in: Circle())
            .environment(\.colorScheme, .dark)
    }

    private func rect(_ pack: WidgetPack, _ face: WidgetFace) -> some View {
        WidgetRectView(pack: pack, face: face, today: today(pack, face))
            .padding(.horizontal, Tokens.Layout.item)
            .frame(width: WidgetTokens.sampleRect, height: WidgetTokens.sampleCircle)
            .background(WidgetTokens.sampleLock, in: corner)
            .environment(\.colorScheme, .dark)
    }

    private var corner: RoundedRectangle {
        RoundedRectangle(cornerRadius: WidgetTokens.sampleCorner, style: .continuous)
    }

    /// 照現在的部落畫那四張小圖（跟寫給小工具的是同一個畫法）。部落關著就不畫，窗裡是天、地、營火。
    private func paint() {
        guard let model, model.loaded, let book, book.isOn else { return }
        let now = TimeText.nowMillis()
        let shot = Tribe.snapshot(model.state, plots: book.plots, tree: book.tree, now: now)
        let look = WidgetSceneLook(shot)
        for scene in WidgetScene.allCases {
            scenes[scene] = WidgetSceneArt(
                light: WidgetScenePaint.image(look, scene: scene, dark: false),
                dark: WidgetScenePaint.image(look, scene: scene, dark: true)
            )
        }
    }
}
