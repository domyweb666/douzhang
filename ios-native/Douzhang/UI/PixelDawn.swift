private typealias Art = Tokens.TribeArt

/// 計時中的天色：太陽升到哪、天空亮到幾成。純算，進度是外面給的 0...1。
enum PixelDawn {
    /// 色碼 0xRRGGBB 裡紅、綠、藍各往右移幾位；一個分量最大多少
    private static let shifts = [16, 8, 0]
    private static let most = 0xFF

    /// 夾在 0...1；NaN 當 1
    static func clamp(_ dawn: Double?) -> Double {
        guard let dawn, !dawn.isNaN else { return 1 }
        return min(1, max(0, dawn))
    }

    /// 太陽比地平線高幾格（負的＝還在地平線下）：0 是整顆剛好在下面，1 是平常的位置
    static func sunLift(_ dawn: Double, sunHeight: Int) -> Int {
        // 圖最高就 spriteSide 格：夾住之後下面的 Int 轉換一定在範圍裡
        let tall = min(max(0, sunHeight), Art.spriteSide)
        let low = -Double(tall)
        let lift = low + (Double(Art.sunLift) - low) * clamp(dawn)
        return Int(lift.rounded())
    }

    /// 兩個顏色中間（0 是 from、1 是 into），每個分量 0...255
    static func mix(_ from: Int, _ into: Int, share: Double) -> Int {
        let part = clamp(share)
        var mixed = 0
        for shift in shifts {
            let start = (from >> shift) & most
            let goal = (into >> shift) & most
            // 兩個分量都在 0...255，乘出來的差也在這個範圍裡
            let step = Int((Double(goal - start) * part).rounded())
            mixed |= (start + step) << shift
        }
        return mixed
    }

    /// 同一件事，收畫圖用的顏色
    static func tone(_ from: RGB, _ into: RGB, share: Double) -> RGB {
        RGB(hex: UInt32(clamping: mix(code(from), code(into), share: share)))
    }

    /// 畫圖用的顏色 → 0xRRGGBB
    static func code(_ tint: RGB) -> Int {
        let parts = [tint.red, tint.green, tint.blue]
        var packed = 0
        for (shift, value) in zip(shifts, parts) {
            let whole = value.isFinite ? min(1, max(0, value)) : 0
            packed |= Int((whole * Double(most)).rounded()) << shift
        }
        return packed
    }
}
