import Foundation

/// 顏色的三個分量（各 0–1）。這裡只做混色；色碼在設計代號那邊。
struct RGB: Equatable {
    var red: Double
    var green: Double
    var blue: Double
}

/// 計時中長大的番茄：這顆走了幾成、畫多大、多久重算一次、什麼顏色。純函式，只看這顆與時鐘。
enum Grow {
    private static func clamp(_ value: Double) -> Double {
        min(1, max(0, value))
    }

    /// 這顆走了幾成（0–1）。再做一下的那段番茄已經熟了，維持 1，不倒回去變青。
    static func progress(_ current: Current?, now: Millis) -> Double {
        guard case let .focus(run)? = current else { return 0 }
        if run.flowed {
            return 1
        }
        let span = run.endAt - run.startedAt
        return span > 0 ? clamp((now - run.startedAt) / span) : 1
    }

    /// 畫多大：全熟大小的幾成。跟著進度等速長。
    static func scale(_ progress: Double) -> Double {
        Params.growMinScale + (1 - Params.growMinScale) * clamp(progress)
    }

    /// 大小多久重算一次（秒）：照總長分成 growSteps 步。長的顆少算省電，短的顆每一格都算。
    static func redraw(_ run: FocusRun) -> Double {
        let span = (run.endAt - run.startedAt) / Params.msPerSecond
        return max(Params.growFastest, span / Params.growSteps)
    }

    /// 兩個顏色之間線性混：progress 0 是 unripe、1 是 ripe（同色分深淺、番茄堆的亮光也用）。
    static func ripeColor(_ progress: Double, unripe: RGB, ripe: RGB) -> RGB {
        let mix = clamp(progress)
        return RGB(
            red: unripe.red + (ripe.red - unripe.red) * mix,
            green: unripe.green + (ripe.green - unripe.green) * mix,
            blue: unripe.blue + (ripe.blue - unripe.blue) * mix
        )
    }
}
