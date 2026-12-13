import SwiftUI

extension Page {
    /// 第幾頁（從 1 數）：讀屏念「第 2 頁，共 3 頁」用。
    var number: Int {
        (Page.allCases.firstIndex(of: self) ?? .zero) + 1
    }

    /// 從 page 往右 step 頁（負的往左），到頭就停在頭。還沒停好（nil）當作主畫面。
    static func neighbor(of page: Page?, step: Int) -> Page {
        let pages = Page.allCases
        let now = pages.firstIndex(of: page ?? .home) ?? pages.startIndex
        let next = min(max(now + step, pages.startIndex), pages.endIndex - 1)
        return pages[next]
    }
}

/// 最上面三個小圓點（12-13 多米選比較稿 B 版；同一天改小、搬到上面，像系統的頁面圓點）：
/// 一個小膠囊底包住三顆小點，現在那頁深色，其他淡。
/// 看得到的很小，點得到的範圍照舊是手指那麼大：三格並排、各 44 寬 44 高，點了換到那頁
/// （輕震由 PagerView 跟著換頁發，跟滑過去一樣）。
/// 番茄架左上選單打開時藏起來：選單蓋在上面，圓點不該浮在它上面。
/// 讀屏整排是一個元素：念「第 2 頁，共 3 頁，種番茄」，上下滑換頁（跟系統的頁面圓點一樣）。
/// 只在這裡讀 model.page 與選單開沒開：換頁時只重算這一排，三頁不跟著重算。
struct PageDotsBar: View {
    @Environment(AppModel.self) private var model
    var pager: PagerMotion

    var body: some View {
        let current = model.page ?? .home
        let hidden = pager.menuOpen
        ZStack {
            dots(current)
            HStack(spacing: .zero) {
                ForEach(Page.allCases, id: \.self) { page in
                    hitArea(page)
                }
            }
        }
        .frame(height: Tokens.PageDots.hit)
        .opacity(hidden ? 0 : 1)
        .allowsHitTesting(!hidden)
        .animation(Tokens.Motion.transition, value: hidden)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Words.pageDots(current.number, of: Page.allCases.count))
        .accessibilityValue(name(current))
        .accessibilityAdjustableAction { direction in
            if direction == .increment {
                go(Page.neighbor(of: current, step: 1))
            } else if direction == .decrement {
                go(Page.neighbor(of: current, step: -1))
            }
        }
        .accessibilityHidden(hidden)
    }

    /// 看得到的那塊：小膠囊底＋三顆小點
    private func dots(_ current: Page) -> some View {
        let size = Tokens.PageDots.dot
        return HStack(spacing: Tokens.PageDots.pitch - size) {
            ForEach(Page.allCases, id: \.self) { page in
                Circle()
                    .fill(page == current ? Tokens.Colors.textPrimary : Tokens.Colors.textTertiary)
                    .frame(width: size, height: size)
            }
        }
        .frame(width: Tokens.PageDots.capsuleWidth, height: Tokens.PageDots.capsuleHeight)
        .background {
            Capsule()
                .fill(Tokens.Colors.card.opacity(Tokens.PageDots.backdrop))
        }
        .animation(Tokens.Motion.change, value: current)
        .allowsHitTesting(false)
    }

    /// 點得到的那格：手指那麼大，看不到
    private func hitArea(_ page: Page) -> some View {
        Button {
            go(page)
        } label: {
            Color.clear
                .frame(width: Tokens.PageDots.hit, height: Tokens.PageDots.hit)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func name(_ page: Page) -> String {
        switch page {
        case .rack: Words.rack
        case .home: Words.home
        case .settings: Words.settings
        }
    }

    private func go(_ page: Page) {
        guard page != model.page else { return }
        withAnimation(Tokens.Motion.transition) { model.page = page }
    }
}
