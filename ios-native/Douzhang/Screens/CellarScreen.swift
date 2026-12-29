import SwiftUI
import UIKit

/// 地窖（介面以玩法重排 GG1，甲 地層）：疊在主畫面上面的那一層，這裡是它的外框。
/// 最上面一條草地（鋪進狀態列後面），底是土色；上面那一排左邊「地面」牌子回主畫面，
/// 中間「倉庫」「日記」兩顆分頁（只能點，不能左右滑），右邊行囊的圖示牌子。行囊那一頁沒有分頁。
/// 現在在哪一頁看 model.page（store、diary、pack）；進出的轉場在 StrataView：
/// 走的時候不鋪底，土從主畫面的土層接下去；停好才自己鋪一整片（StrataGlide.coversGround）。
/// 倉庫（CellarStore）、日記（CellarDiary）是土色底上一張張面板，各自管自己的捲動與左右留白。
/// 行囊還是原本的設定頁：它的字是寫在羊皮紙上的，所以墊一整片中階的紙（CellarOldPage）。
/// 讀屏：進來說一次換畫面了；兩指 Z 字回地面；下面的主畫面由 StrataView 藏起來。
struct CellarScreen: View {
    /// 紀錄與每一趟「換到」幾份的那份資料（StrataView 拿著，進出地窖不用重算）
    var seen: RackSeen
    @Environment(AppModel.self) private var model
    @Environment(\.strata) private var place
    /// 最後停在地窖的哪一頁：收起來往下滑的那一下 page 已經是 home，內容要停在離開前那一頁
    @State private var kept = Page.store
    /// 日記正在看哪個月（「整個月」）；nil 是平常那條繩。放在這裡是因為上面那一排要跟著收掉分頁
    @State private var month = LaunchOptions.diaryMonth

    private var shown: Page {
        model.page == .home ? kept : model.page
    }

    var body: some View {
        VStack(spacing: .zero) {
            CellarTurf()
            VStack(spacing: .zero) {
                CellarBar(page: shown, inMonth: month != nil) { model.page = $0 }
                    .modifier(StrataRoomFade())
                // 面板一路實實的，只跟著移。跟主畫面土層的鈕疊在同一個位置的那一列自己淡
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .overlay(alignment: .top) {
            StrataCrumbs()
                .padding(.top, Tokens.Cellar.turfLine)
        }
        .background {
            if place.glide.coversGround {
                Tokens.Pixel.soil.ignoresSafeArea()
            }
        }
        .accessibilityAction(.escape) { model.page = .home }
        .onChange(of: model.page, initial: true) { old, page in
            // 往上走到一半又下來：這一層還在，不會再 onAppear 一次
            if old == .home, page != .home {
                UIAccessibility.post(notification: .screenChanged, argument: WordsCellar.cellar)
            }
            if page != .home {
                kept = page
            }
            if page == .store || page == .pack {
                month = nil
            }
        }
        .onAppear {
            UIAccessibility.post(notification: .screenChanged, argument: WordsCellar.cellar)
        }
    }

    /// 三頁各自是不同的一塊：換分頁時那一頁自己記的東西（看週還是月、捲到哪）不留。
    @ViewBuilder private var content: some View {
        switch shown {
        case .home, .store:
            CellarStore(seen: seen)
        case .diary:
            CellarDiary(seen: seen, month: $month)
        case .pack:
            CellarOldPage { SettingsScreen() }
                .modifier(StrataLate(row: 1))
                .modifier(StrataPaperFade())
        }
    }
}

/// 還沒換成面板的舊頁面（現在只剩行囊）：照它原本的頁面內距，下面墊一整片中階的紙。
struct CellarOldPage<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(.horizontal, Tokens.Cellar.oldSide)
            // 讓出那片紙上緣的線與亮線
            .padding(.top, Tokens.Pixel.unit * 2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                PixelSlab(fill: Tokens.Pixel.parch, glint: Tokens.Pixel.parchHi)
                    .ignoresSafeArea(edges: .bottom)
                    .accessibilityHidden(true)
            }
    }
}

/// 地窖最上面那條草地：顏色往上鋪進狀態列後面，下緣一條線、一條土的亮線。純裝飾，讀屏略過。
/// 顏色是部落現在那個時代的地面（主畫面的地面會淡成它）；部落關掉照舊是農耕的綠。
/// 走的時候草地不畫，最後一段才淡進來（StrataGlide.turfFade）；那兩條線跟主畫面土層的上緣剛好疊著。
struct CellarTurf: View {
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(\.strata) private var place

    var body: some View {
        // 還在淡的時候整層比停好時低，往上多鋪一段才蓋得到螢幕頂
        let over = max(place.deep, Tokens.Strata.turfReach)
        VStack(spacing: .zero) {
            Color.clear
                .frame(height: Tokens.Cellar.turfLine)
                .background(alignment: .bottom) {
                    StrataClock(glide: place.glide) { past in
                        grass
                            .frame(height: Tokens.Cellar.turfLine + CGFloat(over))
                            .opacity(place.glide.turfFade(at: past))
                    }
                }
                .anchorPreference(key: CellarTurfKey.self, value: .bounds) { $0 }
            Tokens.Pixel.line.frame(height: Tokens.Pixel.unit)
            Tokens.Pixel.soilHi.frame(height: Tokens.Pixel.unit)
        }
        .accessibilityHidden(true)
    }

    private var grass: Color {
        guard let book, book.isOn, let era = desk?.snapshot?.era else { return Tokens.Cellar.grass }
        return Tokens.TribeArt.look(era).ground.color
    }
}

/// 地窖上面那一排：左「地面」牌子、中間兩顆分頁、右行囊的圖示牌子。
/// 分頁選著的是主色底配上面的字色、字最粗；沒選的是中階的紙。行囊、日記的整個月中間沒有分頁
/// （照稿子 A-month：整個月用「回這一週」回去）。
/// 已經在那一頁再點一次不會有事（page 沒變）。
struct CellarBar: View {
    /// 現在在地窖的哪一頁
    var page: Page
    /// 正在看日記的整個月
    var inMonth = false
    var onPick: (Page) -> Void

    var body: some View {
        HStack(spacing: .zero) {
            PixelPlate(action: { onPick(.home) }, label: {
                PixelGlyphView(kind: .upward, size: Tokens.PixelHome.glyphSmall)
                Text(WordsCellar.ground)
            })
            .accessibilityLabel(WordsCellar.groundA11y)
            Spacer(minLength: Tokens.Cellar.barGap)
            if page != .pack, !inMonth {
                HStack(spacing: Tokens.Cellar.tabGap) {
                    tab(WordsCellar.store, .store)
                    tab(WordsTribeUI.diary, .diary)
                }
                Spacer(minLength: Tokens.Cellar.barGap)
            }
            packPlate
        }
        // 這一排不捲也不換行：字放到最大會比螢幕寬，到這一級為止
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .padding(.horizontal, Tokens.Cellar.side)
        .padding(.top, Tokens.Cellar.barTop)
        .padding(.bottom, Tokens.Cellar.bodyTop)
    }

    private func tab(_ label: String, _ target: Page) -> some View {
        let isOn = page == target
        return Button {
            onPick(target)
        } label: {
            Text(label)
                .font(isOn ? Tokens.Cellar.tabFontOn : Tokens.Cellar.tabFont)
                .foregroundStyle(isOn ? Tokens.Pixel.onMain : Tokens.Pixel.ink)
                .lineLimit(1)
                .padding(.horizontal, Tokens.Cellar.tabPad)
                .frame(minHeight: Tokens.Cellar.barTall)
                .pixelFrame(fill: isOn ? Tokens.Pixel.main : Tokens.Pixel.parch)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// 設定：只有齒輪的正方形牌子，讀屏念「設定」。
    private var packPlate: some View {
        Button {
            onPick(.pack)
        } label: {
            PixelGlyphView(kind: .gear, size: Tokens.Cellar.packGlyph)
                .foregroundStyle(Tokens.Pixel.ink)
                .frame(width: Tokens.Cellar.barTall, height: Tokens.Cellar.barTall)
                .pixelFrame(fill: Tokens.Pixel.parch)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityLabel(WordsCellar.pack)
        .accessibilityAddTraits(page == .pack ? .isSelected : [])
    }
}
