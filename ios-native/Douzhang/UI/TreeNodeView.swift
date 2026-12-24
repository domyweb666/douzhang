import SwiftUI

/// 方塊裡要畫的那一棟房子（現有的像素圖）。
struct TreeHouse: Equatable {
    var god: TribeGod
    /// 1 起，那條線的第幾棟
    var tier: Int
    var color: TomatoColor
}

/// 樹上一顆要畫成什麼樣。技術、祭典、「合」的圖這一批先用名字的第一個字（規格代決 10）。
struct TreeNodeLook: Equatable {
    var name: String
    /// 小字：幾份、會蓋了、蓋到幾成、蓋好了、學會了。技術與祭典寫在名字下面，「合」寫在牌子下面；
    /// 房子的格子裡不寫（改用圖分：剪影、金框、整張圖、長到一半、打勾），讀屏與說明卡照樣有
    var under: String
    var state: TreeState
    /// 有值＝畫房子的像素圖；nil＝畫名字的第一個字
    var house: TreeHouse?
    /// 工地蓋到幾成（0 到 1）：房子的圖由下往上長到這裡；不是工地是 nil
    var share: Double?
    /// 標籤色；「合」是 nil，用主題色
    var color: TomatoColor?
    /// 更後面的：圖換成「?」，名字照寫
    var isFar = false
    /// 金框而且付得起：外面那圈光慢慢脈動
    var canPay = false
    var isPicked = false
    var spoken: String
}

/// 一顆擺在哪：名字與小字在方塊左邊（技術）、右邊（祭典）；
/// 名字的牌子疊在方塊下緣（房子）、離方塊一點（「合」中間那顆）。
enum TreeNodePlace {
    case left, right, under, apart
}

/// 樹上的一顆：像素框的方塊加名字，整塊可以點（方塊含線 51 點，連字一起更大）。
/// 狀態不只靠顏色：蓋好與學會的有勾、可以學的多一圈金框、還沒輪到的房子是剪影、更後面的是「?」、
/// 在蓋的房子長到一半；技術、祭典、「合」另外有小字。
struct TreeNodeView: View {
    var look: TreeNodeLook
    var place = TreeNodePlace.under
    var action: () -> Void

    /// 更後面的名字淡一階
    private var ink: Color {
        look.isFar ? Tokens.Pixel.dimLabel : Tokens.Pixel.ink
    }

    var body: some View {
        Button(action: action) { face }
            .buttonStyle(FadeStyle())
            .accessibilityLabel(look.spoken)
            .accessibilityAddTraits(look.isPicked ? .isSelected : [])
    }

    @ViewBuilder private var face: some View {
        switch place {
        case .left:
            HStack(alignment: .top, spacing: Tokens.PixelTree.labelGap) {
                words(.trailing)
                TreeTile(look: look)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .contentShape(Rectangle())
        case .right:
            HStack(alignment: .top, spacing: Tokens.PixelTree.labelGap) {
                TreeTile(look: look)
                words(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        case .under, .apart:
            // 牌子比方塊寬：這一顆在排版裡只算方塊那麼寬，牌子往兩邊凸出去
            VStack(spacing: gap) {
                TreeTile(look: look)
                PixelTreePlate(name: look.name, isDim: look.isFar)
            }
            .frame(width: Tokens.PixelTree.tileOuter)
            .contentShape(Rectangle())
        }
    }

    /// 方塊到牌子：疊上去是負的
    private var gap: CGFloat {
        place == .apart ? Tokens.PixelTree.plateDrop : -Tokens.PixelTree.plateLap
    }

    /// 方塊旁邊的名字與小字。比方塊矮就對著方塊的正中間，字放大比方塊高就往下長。
    private func words(_ edge: HorizontalAlignment) -> some View {
        VStack(alignment: edge, spacing: .zero) {
            Text(look.name)
                .font(Tokens.PixelTree.nameFont)
                .foregroundStyle(ink)
            Text(look.under)
                .font(Tokens.PixelTree.underFont)
                .monospacedDigit()
                .foregroundStyle(Tokens.Pixel.inkSub)
        }
        .lineLimit(1)
        .minimumScaleFactor(Tokens.TreePage.nameShrink)
        .frame(minHeight: Tokens.PixelTree.tileOuter)
    }
}

/// 節點的方塊：像素框，底色照狀態，裡面是圖或字；可以學的多一圈金框，蓋好學會的右下有勾，
/// 選著的外面多一圈，付得起的後面有一圈光。
struct TreeTile: View {
    var look: TreeNodeLook

    private var isLit: Bool {
        look.state == .built || look.state == .done
    }

    var body: some View {
        art
            .frame(width: Tokens.PixelTree.tile, height: Tokens.PixelTree.tile)
            .background(wash)
            .overlay {
                if look.state == .open {
                    Rectangle().strokeBorder(Tokens.Pixel.gold, lineWidth: Tokens.Pixel.unit)
                }
            }
            .pixelFrame(fill: fill)
            .overlay(alignment: .bottomTrailing) {
                if isLit {
                    PixelTreeCheck()
                        .offset(x: Tokens.PixelTree.markOut, y: Tokens.PixelTree.markOut)
                }
            }
            .overlay {
                if look.isPicked {
                    ring
                }
            }
            .background { TreeHalo(isOn: look.state == .open && look.canPay) }
            .accessibilityHidden(true)
    }

    @ViewBuilder private var art: some View {
        if look.isFar {
            glyph(WordsTree.unknown)
        } else if let house = look.house {
            picture(house)
        } else {
            glyph(String(look.name.prefix(1)))
        }
    }

    /// 房子的圖：在蓋的由下往上長到幾成，還沒輪到的是淡灰剪影，其他整張畫。
    @ViewBuilder
    private func picture(_ house: TreeHouse) -> some View {
        if look.state == .site, let share = look.share {
            PixelRise(
                god: house.god,
                tier: house.tier,
                color: house.color,
                share: share,
                size: Tokens.PixelTree.tile
            )
        } else {
            PixelIcon(
                god: house.god,
                tier: house.tier,
                color: house.color,
                built: look.state != .locked,
                size: Tokens.PixelTree.tile
            )
        }
    }

    private func glyph(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Pixel.fontBig)
            .foregroundStyle(look.state == .locked ? Tokens.Pixel.dimGlyph : Tokens.Pixel.ink)
            .lineLimit(1)
            .minimumScaleFactor(Tokens.TreePage.nameShrink)
    }

    /// 選著的那一圈畫在方塊外面，中間空一格。
    private var ring: some View {
        Rectangle()
            .strokeBorder(Tokens.Pixel.pick, lineWidth: Tokens.Pixel.unit)
            .padding(-Tokens.PixelTree.ringOut)
    }

    /// 標籤色；「合」用主題色。
    private var tint: Color {
        look.color.map { Tokens.Tomato.fill($0) } ?? Tokens.Pixel.main
    }

    /// 蓋好、學會的：亮階的紙上蓋一層淡淡的標籤色（整塊標籤色會吃掉同一個顏色的小圖）。
    private var wash: Color {
        isLit ? tint.opacity(Tokens.PixelTree.doneWash) : .clear
    }

    private var fill: Color {
        switch look.state {
        case .locked: Tokens.PixelTree.tileDim
        case .open: Tokens.Pixel.goldSoft
        case .learned, .site, .built, .done: Tokens.Pixel.parchHi
        }
    }
}

/// 付得起的那圈光：墊在方塊後面慢慢放大縮小。減少動態時只有淡淡一圈、不動。
struct TreeHalo: View {
    var isOn: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if isOn {
            let glow = Rectangle()
                .fill(Tokens.Pixel.gold.opacity(Tokens.TreePage.haloFade))
            if reduceMotion {
                glow.scaleEffect(Tokens.TreePage.haloRest)
            } else {
                glow.phaseAnimator([false, true]) { view, wide in
                    view.scaleEffect(wide ? Tokens.TreePage.haloWide : Tokens.TreePage.haloRest)
                } animation: { _ in
                    Tokens.TreePage.pulse
                }
            }
        }
    }
}
