import SwiftUI

/// 像素框的輪廓：長方形四個角各切掉 unit 見方，一共十二個頂點。沒有圓角。
/// 要沿著輪廓往內描一圈時用 strokeBorder。
struct PixelFrameShape: InsettableShape {
    var unit = Tokens.Pixel.unit
    var shrink: CGFloat = .zero

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let room = rect.insetBy(dx: shrink, dy: shrink)
        path.addLines(PixelFrameMath.corners(in: room, unit: unit))
        path.closeSubpath()
        return path
    }

    func inset(by amount: CGFloat) -> PixelFrameShape {
        var copy = self
        copy.shrink += amount
        return copy
    }
}

/// 像素框的一塊：線（十二邊形，加凸起那一條）、線裡面的底、上緣的亮線。
private struct PixelFramePiece: Shape {
    enum Kind {
        case edge, face, glint
    }

    var kind: Kind
    var unit: CGFloat
    var depth: CGFloat
    var sunk: Bool
    var scale: CGFloat

    func path(in rect: CGRect) -> Path {
        let room = PixelFrameMath.snapped(rect, scale: scale)
        let parts = PixelFrameMath.parts(in: room, unit: unit, depth: depth, sunk: sunk)
        switch kind {
        case .edge:
            var path = PixelFrameShape(unit: unit).path(in: parts.block)
            path.addRect(parts.foot)
            return path
        case .face:
            return Path(parts.face)
        case .glint:
            return Path(parts.glint)
        }
    }
}

/// 像素框：線色的輪廓，裡面一塊底色。照稿子的畫法是四邊各一條實心線、四個角各缺一格，
/// 所以先整塊填線色、再蓋上裡面那塊底（沿著輪廓描線的話，裡面的四個角會多出一格線色）。
/// depth 是下緣凸起的那一條；sunk 是按下去（凸起收掉、整顆往下移同樣的距離）；glint 是上緣的亮線。
/// 沒有圓角、沒有陰影、沒有模糊。平常用下面的 pixelFrame 套在內容後面，不直接擺。
struct PixelFrame: View {
    var fill: Color
    var unit = Tokens.Pixel.unit
    var depth: CGFloat = .zero
    var sunk = false
    var glint: Color?
    /// 線的顏色：平常都是線色，樹頁的金框、還沒開的淡框才給
    var edge = Tokens.Pixel.line

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        ZStack {
            piece(.edge).fill(edge)
            piece(.face).fill(fill)
            if let glint {
                piece(.glint).fill(glint)
            }
        }
    }

    private func piece(_ kind: PixelFramePiece.Kind) -> PixelFramePiece {
        PixelFramePiece(kind: kind, unit: unit, depth: depth, sunk: sunk, scale: displayScale)
    }
}

extension View {
    /// 套像素框當底：內容四邊各讓出一條線，下面再讓出凸起；按下去內容跟著整顆往下移。
    /// 其他畫面要框只准用這個（或 PixelPanel、PixelButtonStyle），不准自己畫。
    func pixelFrame(
        fill: Color,
        unit: CGFloat = Tokens.Pixel.unit,
        depth: CGFloat = .zero,
        sunk: Bool = false,
        glint: Color? = nil,
        edge: Color = Tokens.Pixel.line
    ) -> some View {
        let frame = PixelFrame(
            fill: fill,
            unit: unit,
            depth: depth,
            sunk: sunk,
            glint: glint,
            edge: edge
        )
        return padding(unit)
            .padding(.bottom, depth)
            .offset(y: sunk ? depth : .zero)
            .background(frame)
    }

    /// 半頁的外殼：中階羊皮紙，上緣一條線、再一條亮線；沒有圓角、沒有把手。
    /// 掛在 .sheet 裡最外面那一層；內容的留白各張半頁自己給。
    func pixelSheet() -> some View {
        let slab = PixelSlab(fill: Tokens.Pixel.parch, glint: Tokens.Pixel.parchHi)
        return background(slab.ignoresSafeArea(edges: .bottom))
            .presentationCornerRadius(.zero)
            .presentationDragIndicator(.hidden)
    }
}

/// 面板：亮階羊皮紙的像素框，取代白色圓角卡。裡面是一列列；
/// 左右留白由面板給、上下由內容自己留（跟 SettingsSection 的白卡一樣）。
struct PixelPanel<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: .zero) { content }
            .padding(.horizontal, Tokens.Layout.cardPad)
            .frame(maxWidth: .infinity)
            .pixelFrame(fill: Tokens.Pixel.parchHi)
    }
}

/// 面板裡列與列中間的分隔線。
struct PixelDivider: View {
    var body: some View {
        Tokens.Pixel.parchLo.frame(height: Tokens.Pixel.unitSmall)
    }
}

/// 貼著螢幕邊的一整條底（半頁、土層）：上緣一條線、再一條亮線，下面整塊底色。沒有圓角。
struct PixelSlab: View {
    var fill: Color
    var glint: Color

    var body: some View {
        VStack(spacing: .zero) {
            Tokens.Pixel.line.frame(height: Tokens.Pixel.unit)
            glint.frame(height: Tokens.Pixel.unit)
            fill
        }
    }
}

/// 土層操作列的底：貼著畫面最下面，土色一路鋪進底部安全區。
/// 內容從左到右排在線的下面，幾顆、多寬由呼叫的人決定（待機三顆、專注中三顆一樣寬、休息一顆）。
struct SoilDeck<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        let slab = PixelSlab(fill: Tokens.Pixel.soil, glint: Tokens.Pixel.soilHi)
        HStack(alignment: .top, spacing: Tokens.Pixel.deckGap) { content }
            .padding(.horizontal, Tokens.Pixel.deckSide)
            .padding(.top, Tokens.Pixel.deckTop)
            .frame(
                maxWidth: .infinity,
                minHeight: Tokens.Pixel.unit + Tokens.Pixel.deckTall - Tokens.Pixel.deckSafe,
                alignment: .top
            )
            .background(slab.ignoresSafeArea(edges: .bottom))
    }
}
