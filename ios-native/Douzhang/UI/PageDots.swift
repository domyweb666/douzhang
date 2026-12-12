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

/// 底部三個小圓點（12-13 多米選比較稿 B 版）：現在那頁深色，其他淡。
/// 每顆點得到的範圍是手指那麼大，點了換到那頁（輕震由 PagerView 跟著換頁發，跟滑過去一樣）。
/// 番茄架、設定會捲到圓點底下，那兩頁圓點後面墊一塊畫布色；主畫面底下是番茄堆，不墊。
/// 讀屏整排是一個元素：念「第 2 頁，共 3 頁，種番茄」，上下滑換頁（跟系統的頁面圓點一樣）。
/// 只在這裡讀 model.page：換頁時只重算這一排，三頁不跟著重算。
struct PageDotsBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let current = model.page ?? .home
        HStack(spacing: .zero) {
            ForEach(Page.allCases, id: \.self) { page in
                dot(page, isOn: page == current)
            }
        }
        .frame(height: Tokens.PageDots.bar)
        .background {
            Capsule()
                .fill(Tokens.Colors.background.opacity(Tokens.PageDots.backdrop))
                .opacity(current == .home ? .zero : 1)
        }
        .animation(Tokens.Motion.change, value: current)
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
    }

    private func dot(_ page: Page, isOn: Bool) -> some View {
        Button {
            go(page)
        } label: {
            Circle()
                .fill(isOn ? Tokens.Colors.textPrimary : Tokens.Colors.textTertiary)
                .frame(width: Tokens.PageDots.dot, height: Tokens.PageDots.dot)
                .frame(width: Tokens.PageDots.hit, height: Tokens.PageDots.hit)
                .contentShape(Rectangle())
        }
        .buttonStyle(FadeStyle())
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
