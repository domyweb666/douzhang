import os
import UIKit

/// 地圖空殼的卡格計：手指放上去到停下來算一次，量完把結果交出去。不指定格率，量到的就是平常看到的。
/// 量的是 app 這邊有沒有趕上；晶片畫不完那種卡頓不在裡面，要靠眼睛看。
@MainActor
final class MapShellMeter: NSObject {
    private static let log = Logger(subsystem: "org.domyweb.douzhang", category: "map-shell")
    /// 不到這麼多格的不算（碰一下就放開）
    private static let least = 10

    var onDone: ((MapReading) -> Void)?

    private var link: CADisplayLink?
    private var tally = FrameTally()
    private var firstAt = 0.0
    private var lastAt = 0.0
    private var lastTarget = 0.0

    func start() {
        guard link == nil else { return }
        tally = FrameTally()
        firstAt = 0
        lastAt = 0
        let next = CADisplayLink(target: self, selector: #selector(count))
        next.add(to: .main, forMode: .common)
        link = next
    }

    func stop() {
        guard let running = link else { return }
        running.invalidate()
        link = nil
        let seconds = lastAt - firstAt
        guard tally.frames >= Self.least, seconds > 0 else { return }
        let reading = MapReading(
            frames: tally.frames,
            perSecond: Int((Double(tally.frames) / seconds).rounded()),
            longestMs: Int((tally.longest * Params.msPerSecond).rounded()),
            dropped: tally.dropped
        )
        Self.log.notice("""
        拖 \(reading.frames) 格，每秒 \(reading.perSecond)，\
        最長 \(reading.longestMs) 毫秒，掉 \(reading.dropped) 格
        """)
        onDone?(reading)
    }

    @objc private func count(_ running: CADisplayLink) {
        if lastAt > 0 {
            tally.add(gap: running.timestamp - lastAt, expected: lastTarget - lastAt)
        } else {
            firstAt = running.timestamp
        }
        lastAt = running.timestamp
        lastTarget = running.targetTimestamp
    }
}
