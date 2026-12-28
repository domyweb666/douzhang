import SwiftUI

/// 置中的小字（鈴響後很久才回來那一行；進度環下面的小字）。
struct HomeCaption: View {
    var text: String

    var body: some View {
        Text(text)
            .font(Tokens.Fonts.sub)
            .foregroundStyle(Tokens.Colors.textSecondary)
            .multilineTextAlignment(.center)
            .padding(.top, Tokens.Space.xs)
    }
}

/// 待機天空那一塊（介面改版 DD2）：最上面讓出牌子那一排（時代、科技樹由 HomeTribe 疊上去），
/// 物資條、「在做什麼」那一句、點陣的大時間（點了改長度）、這一趟換什麼那一行、
/// 下一樣還差幾份那一顆（HomeGoalSlot）。
/// 背景音、開始、標籤在土層（HomeIdleDeck）；後面是部落的場景，上下怎麼分在 HomePage。
/// 部落關掉就沒有物資條、換什麼那一行與下一樣那一顆。
/// 剛作廢並選了原因回來時，換什麼那一行先換成那句事實（這週同一個原因第幾趟），不接建議。
/// 空白處的點擊要落到後面的地塊，所以這裡的容器不加 contentShape、不加底色。
struct HomeIdle: View {
    @Environment(AppModel.self) private var model
    var type: TagType
    var onDoing: () -> Void
    var onTime: () -> Void

    var body: some View {
        VStack(spacing: .zero) {
            HomePlateRoom()
            HomeStockSlot()
            // 很久才回來收：收下直接到這一頁，字一樣淡入（HomeTurn）
            HomeDoingButton(doing: model.state.doing, action: onDoing)
                .padding(.top, Tokens.PixelHome.labelGap)
                .turns(.words)
            timeButton
                .padding(.top, Tokens.PixelHome.clockGap)
                .turns(.words)
            HomeIdleLines(type: type, len: model.idleLen(type), line: model.idleLine)
                .modifier(IdleMark(path: \.lines))
                .frame(minHeight: Tokens.Shape.tapMin)
                .padding(.top, Tokens.PixelHome.clockGap)
                .turns(.words)
            HomeGoalSlot(type: type, len: model.idleLen(type))
                .turns(.words)
        }
        .background { IdleLineReset() }
    }

    /// 大時間是點陣數字，不跟系統字級放大。右邊的上下箭頭同樣在左邊補一樣寬的空。
    private var timeButton: some View {
        let len = model.idleLen(type)
        let side = Tokens.PixelHome.glyphSmall
        return Button(action: onTime) {
            HStack(spacing: Tokens.Layout.group) {
                PixelDigits(
                    text: TimeText.mmss(len * Params.msPerMinute),
                    cell: Tokens.Pixel.digitBig
                )
                HomeTimeArrows()
                    .modifier(IdleMark(path: \.arrows))
            }
            .padding(.leading, side + Tokens.Layout.group)
            .frame(minHeight: Tokens.Shape.tapMin)
            .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.lengthA11y)
        .accessibilityValue(Words.typeLen(len))
        .accessibilityHint(Words.dialHint)
        .accessibilityAddTraits(.isButton)
    }
}

/// 大時間右邊那兩個箭頭：點了改長度。
struct HomeTimeArrows: View {
    var body: some View {
        VStack(spacing: Tokens.PixelHome.arrowGap) {
            PixelGlyphView(kind: .upward, size: Tokens.PixelHome.glyphSmall)
            PixelGlyphView(kind: .downward, size: Tokens.PixelHome.glyphSmall)
        }
        .foregroundStyle(Tokens.Pixel.inkSub)
    }
}

/// 大時間下面：這一趟換什麼；大時間改過的話多一行講明只這一趟、標籤平常多長。
/// 作廢後那一行（line）出現時先蓋掉換什麼那一行，位子不變，大時間不會跳。
struct HomeIdleLines: View {
    var type: TagType
    var len: Double
    var line: String?

    var body: some View {
        VStack(spacing: Tokens.Layout.tight) {
            if let line {
                HomeNote(text: line)
            } else {
                HomeYieldLine(type: type, len: len)
                    .modifier(HomeEraCovered())
            }
            if len != type.len {
                HomeNote(text: Words.onceLenNote(type.len))
            }
        }
    }
}

/// 滑到別頁就收掉作廢後那一行，回來不會還在。看不見、點不到；自己一個 View，
/// 因為左右滑到一半 page 就會換，讀它的只有這一小塊，待機那頁才不用在滑的時候整塊重算。
struct IdleLineReset: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Color.clear
            .frame(width: .zero, height: .zero)
            .allowsHitTesting(false)
            .onChange(of: model.page) { _, page in
                if page != .home {
                    model.idleLine = nil
                }
            }
    }
}
