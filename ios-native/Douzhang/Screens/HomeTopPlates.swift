import SwiftUI

/// 首頁最上面那一排牌子（待機與休息；HomeTribe 疊在 HomePlateRoom 讓出的那一格上）：
/// 左邊時代（點了進地窖的日記），右邊背景音（只有圖示，待機才有）與科技樹。
/// 部落關掉、還沒算好時沒有時代與科技樹：待機右上只剩背景音那一顆，休息這一排是空的。
/// 三顆放不下（窄手機、字放大）時時代牌子的字先縮，右邊兩顆不縮；不換行、不互相蓋住。
/// 中間的空白不加底色、不加 contentShape：點擊要落到後面的地塊。
struct HomeTopPlates: View {
    var desk: TribeDesk
    /// 部落與樹進得去（部落開著，待機或休息）
    var showsTribe: Bool
    /// 開背景音半頁（半頁由 HomeScreen 拿著）
    var onSound: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        let shot = showsTribe ? desk.snapshot : nil
        HomeTopPlateRow(
            era: shot == nil ? nil : desk.plateEra,
            spoken: shot?.era,
            epoch: desk.epoch.play,
            ready: shot?.grove.ready ?? 0,
            showsSound: model.phase == .idle,
            onSound: onSound,
            onTree: { desk.openTree() }
        )
        .modifier(IdleMark(path: \.plates))
        .modifier(HomePlateSpot())
    }
}

/// 那一排牌子本身。按開始之後照原位疊一份淡掉的也是它（HomeIdleGhost）。era 是 nil＝沒有時代與科技樹。
struct HomeTopPlateRow: View {
    var era: TribeEra?
    /// 讀屏念哪個時代；換時代還在演時牌子寫的是舊的。nil 就念牌子上的
    var spoken: TribeEra?
    /// 正在演的換時代：換字的那一刻牌子跳一下
    var epoch: PixelEraPlay?
    var ready: Int
    var showsSound: Bool
    var onSound: () -> Void = {}
    var onTree: () -> Void = {}

    var body: some View {
        HStack(alignment: .top, spacing: .zero) {
            if let era {
                HomeEraPlate(era: era, spoken: spoken ?? era)
                    .modifier(EraPlateHop(play: epoch))
                    .turns(.words)
                    .layoutPriority(1)
            }
            Spacer(minLength: Tokens.Cellar.homePlateGap)
            // 右邊兩顆照自己的大小排、一樣高；剩下的寬才給時代牌子
            HStack(spacing: Tokens.Cellar.homePlateGap) {
                if showsSound {
                    HomeSoundPlate(action: onSound)
                        .turns(.words)
                }
                if era != nil {
                    HomeTreePlate(ready: ready, action: onTree)
                        .turns(.words)
                }
            }
            .fixedSize()
            .layoutPriority(2)
        }
    }
}

/// 左上的時代牌子：點了進地窖的日記（GG1 以前是開日記半頁）。放不下時字先縮。
struct HomeEraPlate: View {
    var era: TribeEra
    var spoken: TribeEra
    @Environment(AppModel.self) private var model

    var body: some View {
        PixelPlate(action: { model.page = .diary }, label: {
            Text(WordsTribe.eraName(era))
                .minimumScaleFactor(Tokens.Cellar.homeEraShrink)
            PixelGlyphView(kind: .forward, size: Tokens.PixelHome.glyphSmall)
        })
        .accessibilityLabel(WordsTribeUI.eraChipSpoken(spoken))
    }
}

/// 右上的背景音牌子（GG1 從土層搬上來）：只有音符、沒有字，三顆才排得下。點了開背景音半頁。
/// 讀屏照原本土層那顆：念「背景音」與現在選的是哪一種。
/// 音符撐滿這一排的高：旁邊的科技樹牌子跟著字級長高時，這一顆一樣高（外面那一排是 fixedSize）。
struct HomeSoundPlate: View {
    var action: () -> Void
    @Environment(AppModel.self) private var model

    var body: some View {
        PixelPlate(action: action, label: {
            PixelGlyphView(kind: .note, size: Tokens.PixelHome.glyphSmall)
                .frame(maxHeight: .infinity)
        })
        .accessibilityLabel(Words.ambienceTitle)
        .accessibilityValue(Words.ambienceKind(model.state.settings.ambience))
    }
}

/// 右上的「科技樹」牌子：蓋得起幾樣後面帶一個點陣數字，沒有就不寫。不是紅色、不閃、不震。
struct HomeTreePlate: View {
    var ready: Int
    var action: () -> Void

    var body: some View {
        PixelPlate(action: action, label: {
            PixelGlyphView(kind: .tree, size: Tokens.PixelHome.glyphSmall)
            Text(WordsTree.title)
            if ready >= 1 {
                HomeTreeCount(ready: ready)
            }
        })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(WordsPixelHome.treeSpoken(ready: ready))
        .accessibilityAddTraits(.isButton)
    }
}
