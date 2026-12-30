import UIKit

private typealias Shell = MapShell

/// 整張地圖：一點一個像素大的畫布，放大交給捲動區。圖層都是畫好的小圖，拖的時候只移動、不重畫。
/// 每一排的東西自己一層，人插在排與排中間，走到房子後面會被蓋住。
@MainActor
final class MapShellCanvas: UIView {
    var onOpen: ((_ seconds: Double) -> Void)?

    private(set) var land = MapShellLand(.usual)
    private var painter = MapShellPainter(isDark: false)
    private let base = CALayer()
    private let strips = (0 ..< Shell.rows).map { _ in CALayer() }
    private let pick = CALayer()
    private var crowd: [Walking] = []
    private var pressed: Int?
    private var pressedAt = CGPoint.zero

    private struct Walking {
        let walker: MapWalker
        let layer: CALayer
        let still: CGImage?
        let step: CGImage?
    }

    init() {
        super.init(frame: CGRect(x: 0, y: 0, width: Shell.wide, height: Shell.tall))
        isMultipleTouchEnabled = true
        base.frame = bounds
        layer.addSublayer(crisp(base))
        for (row, strip) in strips.enumerated() {
            let tall = Tokens.MapShell.stripTall
            strip.frame = CGRect(
                x: 0,
                y: (row + 1) * Shell.tileTall - tall,
                width: Shell.wide,
                height: tall
            )
            strip.zPosition = CGFloat((row + 1) * Shell.tileTall)
            layer.addSublayer(crisp(strip))
        }
        pick.borderWidth = Tokens.MapShell.pickLine
        pick.borderColor = Tokens.MapShell.edge.light.uiColor.cgColor
        pick.backgroundColor = Tokens.MapShell.edge.light.uiColor
            .withAlphaComponent(Tokens.MapShell.pickGlow).cgColor
        pick.zPosition = CGFloat(Shell.tall * 2)
        pick.isHidden = true
        layer.addSublayer(pick)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// 放大時一個像素還是一個方塊，不抹糊
    private func crisp(_ layer: CALayer) -> CALayer {
        layer.magnificationFilter = .nearest
        layer.minificationFilter = .nearest
        return layer
    }

    // MARK: 畫

    func show(_ load: MapLoad, isDark: Bool) {
        land = MapShellLand(load)
        painter = MapShellPainter(isDark: isDark)
        still {
            base.contents = painter.ground(land)
            for row in strips.indices {
                strips[row].contents = painter.strip(row, of: land)
            }
            for one in crowd {
                one.layer.removeFromSuperlayer()
            }
            crowd = MapWalker.crowd(load).map(join)
        }
        walk(at: 0)
    }

    private func join(_ walker: MapWalker) -> Walking {
        let one = Walking(
            walker: walker,
            layer: crisp(CALayer()),
            still: painter.folk(walker, step: false),
            step: painter.folk(walker, step: true)
        )
        layer.addSublayer(one.layer)
        return one
    }

    func walk(at time: Double) {
        still {
            for one in crowd {
                let pose = one.walker.pose(at: time)
                one.layer.frame = CGRect(
                    x: pose.x,
                    y: pose.foot - MapShellPainter.folkTall,
                    width: MapShellPainter.folkWide,
                    height: MapShellPainter.folkTall
                )
                one.layer.zPosition = CGFloat(pose.foot)
                one.layer.contents = pose.isStep ? one.step : one.still
            }
        }
    }

    /// 圖層自己不要補間
    private func still(_ change: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        change()
        CATransaction.commit()
    }

    // MARK: 點地：手指一碰就亮，拖起來系統會取消

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard event?.allTouches?.count == 1, let touch = touches.first else {
            press(nil)
            return
        }
        let spot = touch.location(in: self)
        pressedAt = touch.location(in: nil)
        press(MapShell.tile(x: spot.x, y: spot.y))
    }

    override func touchesMoved(_ touches: Set<UITouch>, with _: UIEvent?) {
        guard let now = touches.first?.location(in: nil) else { return }
        if hypot(now.x - pressedAt.x, now.y - pressedAt.y) > Tokens.MapShell.tapSlop {
            press(nil)
        }
    }

    override func touchesEnded(_: Set<UITouch>, with _: UIEvent?) {
        let index = pressed
        press(nil)
        if let index {
            open(index)
        }
    }

    override func touchesCancelled(_: Set<UITouch>, with _: UIEvent?) {
        press(nil)
    }

    private func press(_ index: Int?) {
        pressed = index
        still {
            pick.isHidden = index == nil
            guard let index else { return }
            pick.frame = CGRect(
                x: index % Shell.cols * Shell.tileWide,
                y: index / Shell.cols * Shell.tileTall,
                width: Shell.tileWide,
                height: Shell.tileTall
            )
        }
    }

    /// 只重畫地面與那一排，量一下花多久
    private func open(_ index: Int) {
        let began = CACurrentMediaTime()
        guard land.open(index) else { return }
        let row = index / Shell.cols
        still {
            base.contents = painter.ground(land)
            strips[row].contents = painter.strip(row, of: land)
        }
        onOpen?(CACurrentMediaTime() - began)
    }
}
