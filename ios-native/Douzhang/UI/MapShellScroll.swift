import SwiftUI
import UIKit

private typealias Look = Tokens.MapShell

/// 拖、兩指縮放、放開滑一段、拉過頭彈回來，都用系統的捲動區。停下來時對齊像素。
@MainActor
final class MapShellScroll: UIScrollView, UIScrollViewDelegate {
    let canvas = MapShellCanvas()
    let meter = MapShellMeter()

    private var lastSize = CGSize.zero
    private var pixels: Double {
        max(1, Double(traitCollection.displayScale))
    }

    init() {
        super.init(frame: .zero)
        delegate = self
        showsVerticalScrollIndicator = false
        showsHorizontalScrollIndicator = false
        contentInsetAdjustmentBehavior = .never
        alwaysBounceVertical = true
        alwaysBounceHorizontal = true
        scrollsToTop = false
        // 手指一碰就要亮，不等系統判斷是不是要捲
        delaysContentTouches = false
        addSubview(canvas)
        contentSize = canvas.bounds.size
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    override func touchesShouldCancel(in _: UIView) -> Bool {
        true
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != lastSize, bounds.width > 0, bounds.height > 0 else { return }
        let old = lastSize
        lastSize = bounds.size
        limit()
        if old == .zero {
            goHome(animated: false)
            return
        }
        // 窗子變大變小：原本在正中間的還在正中間
        contentOffset.x -= (bounds.width - old.width) / 2
        contentOffset.y -= (bounds.height - old.height) / 2
    }

    // MARK: 縮放

    /// 最小、最大與能拖出去多遠。整張比畫面小的那個方向放在正中間
    private func limit() {
        let stops = MapShellZoom.stops(displayScale: pixels)
        minimumZoomScale = stops.first ?? 1
        maximumZoomScale = stops.last ?? 1
        let wide = CGFloat(MapShell.wide) * zoomScale
        let tall = CGFloat(MapShell.tall) * zoomScale
        // 橫的：整張放得下就剛好置中，放大才慢慢讓它拖得出邊
        let side = wide <= bounds.width
            ? (bounds.width - wide) / 2
            : min(Look.slack, wide - bounds.width)
        let edge = max(Look.slack, (bounds.height - tall) / 2)
        contentInset = UIEdgeInsets(top: edge, left: side, bottom: edge, right: side)
    }

    func step(up isUp: Bool, animated: Bool) {
        let next = MapShellZoom.next(zoomScale, up: isUp, displayScale: pixels)
        setZoomScale(next, animated: animated)
        if !animated {
            settle()
        }
    }

    func goHome(animated: Bool) {
        let usual = CGFloat(MapShellZoom.usual)
        let size = CGSize(width: bounds.width / usual, height: bounds.height / usual)
        let home = MapShell.homeSpot
        let origin = CGPoint(
            x: CGFloat(home.x) - size.width / 2,
            y: CGFloat(home.y) - size.height / 2
        )
        zoom(to: CGRect(origin: origin, size: size), animated: animated)
        if !animated {
            settle()
        }
    }

    /// 停在最近的那一格，再把位置對到整數個螢幕像素
    private func settle() {
        let stop = MapShellZoom.nearest(zoomScale, displayScale: pixels)
        if abs(stop - zoomScale) > 0.001 {
            setZoomScale(stop, animated: !UIAccessibility.isReduceMotionEnabled)
            return
        }
        contentOffset = CGPoint(
            x: (contentOffset.x * pixels).rounded() / pixels,
            y: (contentOffset.y * pixels).rounded() / pixels
        )
    }

    // MARK: UIScrollViewDelegate

    func viewForZooming(in _: UIScrollView) -> UIView? {
        canvas
    }

    func scrollViewDidZoom(_: UIScrollView) {
        limit()
    }

    func scrollViewWillBeginDragging(_: UIScrollView) {
        meter.start()
    }

    func scrollViewDidEndDragging(_: UIScrollView, willDecelerate: Bool) {
        if !willDecelerate, !isZooming {
            meter.stop()
        }
    }

    func scrollViewDidEndDecelerating(_: UIScrollView) {
        meter.stop()
    }

    func scrollViewWillBeginZooming(_: UIScrollView, with _: UIView?) {
        meter.start()
    }

    func scrollViewDidEndZooming(_: UIScrollView, with _: UIView?, atScale _: CGFloat) {
        settle()
        if !isDragging, !isDecelerating {
            meter.stop()
        }
    }
}

/// 頁面上的鈕按了要叫地圖做事、地圖量完要告訴頁面，都經過這裡。
@MainActor
@Observable
final class MapShellDesk {
    private(set) var latest: MapReading?
    private(set) var worst: MapReading?
    /// 上一次開地重畫花了幾個 0.1 毫秒
    private(set) var paintTenths: Int?
    @ObservationIgnored private weak var scroll: MapShellScroll?

    fileprivate func attach(_ scroll: MapShellScroll) {
        self.scroll = scroll
        scroll.meter.onDone = { [weak self] reading in
            self?.note(reading)
        }
        scroll.canvas.onOpen = { [weak self] seconds in
            self?.paintTenths = Int((seconds * Params.msPerSecond * 10).rounded())
        }
    }

    private func note(_ reading: MapReading) {
        latest = reading
        if worst.map({ reading.isWorse(than: $0) }) ?? true {
            worst = reading
        }
    }

    /// 換一種量：之前的數字不算了
    func forget() {
        latest = nil
        worst = nil
        paintTenths = nil
    }

    func zoom(up isUp: Bool, animated: Bool) {
        scroll?.step(up: isUp, animated: animated)
    }

    func goHome(animated: Bool) {
        scroll?.goHome(animated: animated)
    }
}

struct MapShellView: UIViewRepresentable {
    var desk: MapShellDesk
    var load: MapLoad
    /// 截圖走查：一打開縮到看得到整張
    var opensFar = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// 現在畫的是哪一種，沒變就不重畫；村民的鐘也在這裡
    @MainActor
    final class Keeper {
        var shown: (load: MapLoad, isDark: Bool)?
        var clock: Timer?
    }

    func makeCoordinator() -> Keeper {
        Keeper()
    }

    func makeUIView(context: Context) -> MapShellScroll {
        let view = MapShellScroll()
        desk.attach(view)
        // 村民自己走自己的，拖的時候也不停
        guard !reduceMotion else { return view }
        let began = CACurrentMediaTime()
        let clock = Timer(timeInterval: Look.folkTick, repeats: true) { [weak view] _ in
            MainActor.assumeIsolated {
                view?.canvas.walk(at: CACurrentMediaTime() - began)
            }
        }
        RunLoop.main.add(clock, forMode: .common)
        context.coordinator.clock = clock
        return view
    }

    func updateUIView(_ view: MapShellScroll, context: Context) {
        let isDark = colorScheme == .dark
        view.backgroundColor = Look.outside.rgb(dark: isDark).uiColor
        if let shown = context.coordinator.shown, shown == (load, isDark) {
            return
        }
        let isFirst = context.coordinator.shown == nil
        context.coordinator.shown = (load, isDark)
        view.canvas.show(load, isDark: isDark)
        if isFirst, opensFar {
            DispatchQueue.main.async {
                view.setZoomScale(view.minimumZoomScale, animated: false)
            }
        }
    }

    static func dismantleUIView(_ view: MapShellScroll, coordinator: Keeper) {
        coordinator.clock?.invalidate()
        view.meter.stop()
    }
}
