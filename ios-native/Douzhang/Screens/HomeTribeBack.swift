import SwiftUI

/// 待機與休息那頁後面的部落：往外撐掉頁面的內距，上到狀態列後面、下到土層的上緣。
/// 地平線照天空那一塊的框算（HomeSkyline；skyline 換成這一層自己的座標）。部落關掉就只鋪紙。
/// 左右滑到一半就先停掉走動（PagerMotion.rest 是空的），停回主畫面再走，滑的時候才不搶畫格。
struct HomeTribeBack: View {
    var skyline: Anchor<CGRect>?
    /// 整頁部落或樹頁蓋在上面：這一個停著，也不開半頁、不收選地模式的點擊
    var covered: Bool
    /// 休息那頁才給：場景只看、不開半頁（蓋東西照舊在整頁部落），點它就開整頁部落。
    /// 讀屏略過這一層，走天空上那一行的按鈕（HomeRest）
    var onOpen: (() -> Void)?
    @Environment(AppModel.self) private var model
    @Environment(TribeBook.self) private var book: TribeBook?
    @Environment(TribeDesk.self) private var desk: TribeDesk?
    @Environment(PagerMotion.self) private var pager: PagerMotion?
    @Environment(\.displayScale) private var displayScale

    private var away: Bool {
        guard let pager else { return model.page != .home }
        return pager.rest != .home
    }

    var body: some View {
        if let book, book.isOn {
            if let skyline, let onOpen {
                yard(skyline)
                    .contentShape(Rectangle())
                    .onTapGesture(perform: onOpen)
                    .accessibilityHidden(true)
            } else if let skyline {
                yard(skyline)
            }
        } else {
            HomePlainBack()
        }
    }

    private func yard(_ skyline: Anchor<CGRect>) -> some View {
        GeometryReader { proxy in
            TribeYard(
                horizonY: horizon(sky: proxy[skyline], size: proxy.size),
                paused: away || covered,
                presents: !covered,
                locked: onOpen != nil,
                clockFoot: HomeSkyline.clockFoot(sky: proxy[skyline])
            )
        }
        .padding(.horizontal, -Tokens.Layout.screenMargin)
        .ignoresSafeArea(edges: .top)
    }

    private func horizon(sky: CGRect, size: CGSize) -> CGFloat {
        HomeSkyline.horizon(
            sky: sky,
            height: size.height,
            ground: PixelFieldLayout.naturalGround(width: size.width, displayScale: displayScale),
            rise: PixelArtScenery.decor(desk?.snapshot?.era ?? .stone).rise
        )
    }
}
