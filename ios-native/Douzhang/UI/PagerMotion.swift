import Observation
import SwiftUI

/// 左右滑的三頁現在停在哪一頁：滑動一開始就是空的，停下來才有值。番茄堆照這個凍結與恢復。
/// 不看 model.page：它在手指還在動、過半的那一刻就換了，
/// 那時開關感測器、起停動畫會卡在手上（2026-11-24 錄影）。
@MainActor
@Observable
final class PagerMotion {
    private(set) var rest: Page? = .home
    /// 分頁列在螢幕上的框：番茄堆拿來擋番茄。12-13 分頁列拿掉後沒人送框（一直是 nil，等於不擋）；
    var tabBar: CGRect?
    /// 設定推進下一頁（番茄工作法）了：左右滑換頁先鎖住，左緣滑回只剩返回這一個意思，不跟換頁搶。
    /// 離開設定那頁（程式換頁）就收回來，設定的 NavigationStack 跟著退回第一層。
    var pushed = false
    /// 設定推進「支援對話」了：跟 pushed 一樣鎖住左右滑（對話頁最下面是輸入列，左緣滑是返回）。
    var supportOpen = false

    /// 設定推進了任何一頁：左右滑換頁與讀屏的換頁動作都鎖住
    var locked: Bool {
        pushed || supportOpen
    }

    @ObservationIgnored private var scrolling = false
    @ObservationIgnored private var settling: Task<Void, Never>?
    @ObservationIgnored private let meter = FrameMeter()

    /// 捲動真的開始、真的停下（iOS 18 起系統會講）。
    func scroll(isMoving: Bool, page: Page?) {
        guard isMoving != scrolling else { return }
        scrolling = isMoving
        if isMoving {
            begin()
        } else {
            finish(at: page)
        }
    }

    /// 換頁了。捲動中的由 scroll 收尾；沒有捲動通知的（iOS 17、不帶動畫直接跳頁）等一下當作停穩。
    func pageChanged(to page: Page?) {
        // 換到別頁了（只有程式換得動：推進去時左右滑鎖著）：設定退回第一層、左右滑解鎖
        if page != .settings, pushed {
            pushed = false
        }
        if page != .settings, supportOpen {
            supportOpen = false
        }
        if scrolling || rest == page {
            return
        }
        begin()
        settling = Task {
            try? await Task.sleep(for: .seconds(Tokens.Motion.pageSettle))
            if !Task.isCancelled {
                finish(at: page)
            }
        }
    }

    private func begin() {
        settling?.cancel()
        settling = nil
        if rest != nil {
            rest = nil
        }
        meter.start()
    }

    /// 還沒有值就當主畫面：三頁一開始停的那頁，番茄堆才不會一直凍著。
    private func finish(at page: Page?) {
        settling = nil
        meter.stop()
        rest = page ?? .home
    }
}

/// 掛在左右滑的 ScrollView 上：把捲動開始、停下、換頁告訴 PagerMotion。
/// 在這裡讀 model.page：換頁時只重算這一層，三頁不跟著重算。
struct PagerWatch: ViewModifier {
    @Environment(AppModel.self) private var model
    var pager: PagerMotion

    func body(content: Content) -> some View {
        watched(content)
            .onChange(of: model.page) { _, page in pager.pageChanged(to: page) }
            // 滑到一半整頁被換掉（響了）：不會再收到停下的通知，卡格計要在這裡停
            .onDisappear { pager.scroll(isMoving: false, page: model.page) }
    }

    @ViewBuilder
    private func watched(_ content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content.onScrollPhaseChange { _, phase in
                // 手指只是放著（tracking）還沒滑：不算，點番茄才不會被當成滑動
                let isMoving = phase != .idle && phase != .tracking
                pager.scroll(isMoving: isMoving, page: model.page)
            }
        } else {
            content
        }
    }
}

extension Page {
    /// 從 page 往右 step 頁（負的往左），到頭就停在頭。還沒停好（nil）當作主畫面。讀屏換頁用。
    static func neighbor(of page: Page?, step: Int) -> Page {
        let pages = Page.allCases
        let now = pages.firstIndex(of: page ?? .home) ?? pages.startIndex
        let next = min(max(now + step, pages.startIndex), pages.endIndex - 1)
        return pages[next]
    }
}
