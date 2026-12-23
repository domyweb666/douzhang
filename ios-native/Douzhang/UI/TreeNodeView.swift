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
    /// 名字下面那行小字：幾份、會蓋了、蓋到幾成、蓋好了、學會了
    var under: String
    var state: TreeState
    /// 有值＝畫房子的像素圖；nil＝畫名字的第一個字
    var house: TreeHouse?
    /// 標籤色；「合」是 nil，用主題色
    var color: TomatoColor?
    /// 更後面的：圖換成「?」，名字照寫
    var isFar = false
    /// 金框而且付得起：外面那圈光慢慢脈動
    var canPay = false
    var isPicked = false
    var spoken: String
}

/// 樹上的一顆：方塊、名字、一行小字，整塊可以點（方塊 46 點，連字一起更大）。
/// 狀態不只靠顏色：蓋好與學會的有勾、更後面的是「?」、下面有小字。
struct TreeNodeView: View {
    var look: TreeNodeLook
    var action: () -> Void

    /// 還沒輪到的名字淡一階
    private var ink: Color {
        look.state == .locked ? Tokens.Colors.textSecondary : Tokens.Colors.textPrimary
    }

    var body: some View {
        Button(action: action) {
            VStack(spacing: Tokens.TreePage.labelGap) {
                TreeTile(look: look)
                Text(look.name)
                    .font(Tokens.Fonts.tab.weight(.bold))
                    .foregroundStyle(ink)
                Text(look.under)
                    .font(Tokens.Fonts.tab)
                    .monospacedDigit()
                    .foregroundStyle(Tokens.Colors.textSecondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(Tokens.TreePage.nameShrink)
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(look.spoken)
        .accessibilityAddTraits(look.isPicked ? .isSelected : [])
    }
}

/// 節點的方塊：底色與框照狀態，裡面是圖或字，右下的勾、選著的那一圈、付得起的那圈光。
struct TreeTile: View {
    var look: TreeNodeLook

    private var isLit: Bool {
        look.state == .built || look.state == .done
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Tokens.TreePage.nodeRadius)
        art
            .frame(width: Tokens.TreePage.node, height: Tokens.TreePage.node)
            .background(fill, in: shape)
            .overlay { shape.strokeBorder(edge, lineWidth: Tokens.TreePage.nodeEdge) }
            .overlay(alignment: .bottomTrailing) {
                if isLit {
                    TreeCheck()
                        .offset(x: Tokens.TreePage.checkShift, y: Tokens.TreePage.checkShift)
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
            PixelIcon(
                god: house.god,
                tier: house.tier,
                color: house.color,
                built: look.state != .locked,
                size: Tokens.TreePage.nodeIcon
            )
        } else {
            glyph(String(look.name.prefix(1)))
        }
    }

    private func glyph(_ text: String) -> some View {
        Text(text)
            .font(Tokens.Fonts.title3.weight(.heavy))
            .foregroundStyle(ink)
            .lineLimit(1)
            .minimumScaleFactor(Tokens.TreePage.nameShrink)
    }

    /// 選著的那一圈畫在方塊外面，中間空一點。
    private var ring: some View {
        let gap = Tokens.TreePage.pickGap + Tokens.TreePage.pickRing
        return RoundedRectangle(cornerRadius: Tokens.TreePage.nodeRadius + gap)
            .strokeBorder(Tokens.Colors.accent, lineWidth: Tokens.TreePage.pickRing)
            .padding(-gap)
    }

    /// 標籤色；「合」用主題色。
    private var tint: Color {
        look.color.map { Tokens.Tomato.fill($0) } ?? Tokens.Colors.accent
    }

    private var fill: Color {
        switch look.state {
        case .locked: Tokens.TreePage.dim
        case .open: Tokens.TreePage.goldSoft
        case .learned, .site: Tokens.Colors.card
        case .built: tint.opacity(Tokens.TreePage.builtFill)
        case .done: tint
        }
    }

    private var edge: Color {
        switch look.state {
        case .locked: Tokens.TreePage.dimEdge
        case .open: Tokens.TreePage.gold
        case .learned, .site: Tokens.Colors.accent
        case .built, .done: Tokens.Colors.textPrimary
        }
    }

    /// 方塊裡那個字的顏色。學會的是標籤色底，照底色挑白字或深字。
    private var ink: Color {
        switch look.state {
        case .locked: Tokens.TreePage.dimInk
        case .open: Tokens.TreePage.goldInk
        case .done: onTint
        default: Tokens.Colors.textPrimary
        }
    }

    private var onTint: Color {
        look.color.map { Tokens.Tomato.tints.onBody(TagTint(color: $0)) } ?? Tokens.Colors.onAccent
    }
}

/// 蓋好、學會的那個勾。
struct TreeCheck: View {
    var body: some View {
        Image(systemName: "checkmark")
            .resizable()
            .scaledToFit()
            .fontWeight(.bold)
            .foregroundStyle(Tokens.Colors.background)
            .padding(Tokens.TreePage.checkPad)
            .frame(width: Tokens.TreePage.check, height: Tokens.TreePage.check)
            .background(Tokens.Colors.textPrimary, in: Circle())
    }
}

/// 付得起的那圈光：墊在方塊後面慢慢放大縮小。減少動態時只有淡淡一圈、不動。
struct TreeHalo: View {
    var isOn: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if isOn {
            let glow = RoundedRectangle(cornerRadius: Tokens.TreePage.nodeRadius)
                .fill(Tokens.TreePage.gold.opacity(Tokens.TreePage.haloFade))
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
