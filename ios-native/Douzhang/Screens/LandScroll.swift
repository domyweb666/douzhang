import Observation
import SwiftUI
import UIKit

/// 拖得動的整張地圖。用 UIScrollView 包：慣性、回彈、點跟拖分開都是系統的，
/// SwiftUI 的拖曳加點擊會搶（茄記要拖 45 點才會動）。
/// 內容更新只換裡面那張圖，不碰捲動位置；打開時把選的那格、亮著的那格或上次走到的地方擺在中間。
struct LandScroll: UIViewRepresentable {
    var shot: TripSnapshot
    /// 外圍多畫幾格雲（LandFrame.rim）
    var rim: Int
    var onTap: (LandSpot) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onTap: onTap)
    }

    func makeUIView(context: Context) -> LandScrollView {
        let host = UIHostingController(rootView: picture(context))
        // 地圖鋪到安全區外面：裡面那一層不自己讓位，不然捲到邊會跳
        host.safeAreaRegions = []
        host.view.backgroundColor = .clear
        host.view.accessibilityElementsHidden = true
        let scroll = LandScrollView()
        scroll.addSubview(host.view)
        scroll.content = host.view
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.showsVerticalScrollIndicator = false
        scroll.showsHorizontalScrollIndicator = false
        scroll.alwaysBounceVertical = true
        scroll.alwaysBounceHorizontal = true
        scroll.delegate = context.coordinator
        let tap = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.tapped(_:))
        )
        host.view.addGestureRecognizer(tap)
        context.coordinator.host = host
        place(scroll, context: context)
        return scroll
    }

    func updateUIView(_ scroll: LandScrollView, context: Context) {
        context.coordinator.onTap = onTap
        context.coordinator.host?.rootView = picture(context)
        place(scroll, context: context)
    }

    /// 大小沒變就什麼都不動：重設 contentSize 會把正在滑的停住。
    /// 開新格、換目標都不會改大小，只有畫面自己變大變小才會。
    private func place(_ scroll: LandScrollView, context: Context) {
        let area = LandFrame.whole(shot.map, rim: rim)
        let cell = Tokens.Land.cell
        context.coordinator.top = area.top
        let size = CGSize(width: CGFloat(area.columns) * cell, height: CGFloat(area.rows) * cell)
        if scroll.contentSize != size {
            scroll.content?.frame = CGRect(origin: .zero, size: size)
            scroll.contentSize = size
            scroll.recenter()
        }
        let middle = LandScroll.focus(shot)
        scroll.focus = CGPoint(
            x: (CGFloat(middle.x - area.top.x) + 0.5) * cell,
            y: (CGFloat(middle.y - area.top.y) + 0.5) * cell
        )
    }

    /// 打開時看哪裡：選的那格，再來亮著的，都沒有就是上次走到的地方。
    static func focus(_ shot: TripSnapshot) -> LandSpot {
        shot.target ?? LandSpoken.lit(shot).first ?? shot.stand
    }

    private func picture(_ context: Context) -> LandWholePicture {
        LandWholePicture(
            shot: shot,
            rim: rim,
            motion: context.coordinator.motion,
            scenePhase: context.environment.scenePhase
        )
    }

    @MainActor
    final class Coordinator: NSObject, UIScrollViewDelegate {
        let motion = LandMotion()
        var onTap: (LandSpot) -> Void
        var host: UIHostingController<LandWholePicture>?
        var top = LandSpot.home

        init(onTap: @escaping (LandSpot) -> Void) {
            self.onTap = onTap
        }

        @objc
        func tapped(_ tap: UITapGestureRecognizer) {
            onTap(LandFrame.spot(at: tap.location(in: host?.view), top: top))
        }

        /// 停了沒是自己看的，不靠「滑完了」的通知：滑到一半被手指按住，那個通知不一定會來。
        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            guard !motion.isMoving else { return }
            motion.isMoving = true
            Task { [weak scrollView, motion] in
                while let scroll = scrollView, scroll.isTracking || scroll.isDecelerating {
                    try? await Task.sleep(for: .seconds(Tokens.LandPage.settleBeat))
                }
                motion.isMoving = false
            }
        }
    }
}

/// 正在拖或滑行。只有 LandWholePicture 讀它：開始拖時只換會動的那一層，捲動區不更新。
@MainActor
@Observable
final class LandMotion {
    var isMoving = false
}

/// 第一次排好版時把 focus 擺到中間，之後就不再動捲動位置（畫面大小變了才再擺一次）。
final class LandScrollView: UIScrollView {
    var content: UIView?
    var focus = CGPoint.zero
    private var isPlaced = false

    func recenter() {
        isPlaced = false
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !isPlaced, bounds.width > 0, bounds.height > 0, contentSize.width > 0 else { return }
        isPlaced = true
        contentOffset = CGPoint(
            x: LandScrollView.offset(focus.x, room: bounds.width, content: contentSize.width),
            y: LandScrollView.offset(focus.y, room: bounds.height, content: contentSize.height)
        )
    }

    /// focus 擺中間，但不捲出內容外面。
    static func offset(_ focus: CGFloat, room: CGFloat, content: CGFloat) -> CGFloat {
        min(max(0, focus - room / 2), max(0, content - room))
    }
}

/// 捲動區裡的那張圖。自成一個 hosting controller，拿不到外面的 scenePhase：
/// 不傳進去它會以為 app 一直在背景，動靜就不動了。
struct LandWholePicture: View {
    var shot: TripSnapshot
    var rim: Int
    var motion: LandMotion
    var scenePhase: ScenePhase

    var body: some View {
        let area = LandFrame.whole(shot.map, rim: rim)
        LandCanvas(
            scene: LandScene(shot),
            top: area.top,
            columns: area.columns,
            rows: area.rows,
            paused: motion.isMoving
        )
        .environment(\.scenePhase, scenePhase)
    }
}
