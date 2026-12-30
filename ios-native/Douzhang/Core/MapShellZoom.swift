import Foundation

/// 縮放停在哪幾格：一個像素對到整數個螢幕像素，停下來才不會糊。
enum MapShellZoom {
    /// 平常一個像素幾點
    static let usual = 2.0
    static let most = 4.0

    /// 由小到大。最小那格是一個像素兩個螢幕像素，三倍螢幕剛好看得到整張
    static func stops(displayScale: Double) -> [Double] {
        [2 / max(1, displayScale), 1, 2, 3, 4].reduce(into: []) { found, stop in
            if found.last.map({ $0 < stop }) ?? true {
                found.append(stop)
            }
        }
    }

    /// 放手時離哪一格最近（照倍數比，不是照差多少）
    static func nearest(_ zoom: Double, displayScale: Double) -> Double {
        let safe = max(zoom, .leastNonzeroMagnitude)
        return stops(displayScale: displayScale)
            .min { abs(log($0 / safe)) < abs(log($1 / safe)) } ?? usual
    }

    /// 按放大、縮小：下一格；到底了就停在最後那格
    static func next(_ zoom: Double, up isUp: Bool, displayScale: Double) -> Double {
        let all = stops(displayScale: displayScale)
        let slack = 0.01
        let found = isUp ? all.first { $0 > zoom + slack } : all.last { $0 < zoom - slack }
        return found ?? nearest(zoom, displayScale: displayScale)
    }
}
