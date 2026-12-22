import SwiftUI

/// 計時中的旗子與外圈的顏色（12-13 晚上多米選的設計稿 M）：固定綠→黃→紅，跟標籤、主題、深淺模式都無關。
/// 顏色只講「走了幾成」，像紅綠燈：前一半綠、四分之三左右轉黃、最後八分之一才紅。
/// 深色模式同一組色碼（亮度本來就夠）。「再做一下」那段進度維持 1，一直是紅的（Grow.progress）。
/// 收下時收據上的旗子、計時中左上標籤膠囊裡的小旗還是標籤色（Tokens.Tomato.fill）。
extension Tokens.Tomato {
    /// 停點的色碼：綠、黃綠、黃、橘、紅。在哪一成換色是 Params.ripeStops，一一對齊。
    /// 12-15 換成色票鮮豔那組的綠、黃、橘、紅；黃綠是綠往黃走三分之一
    static let ripeStops = [
        RGB(hex: 0x83B95A),
        RGB(hex: 0xACBE49),
        RGB(hex: 0xFFC928),
        RGB(hex: 0xF28B45),
        RGB(hex: 0xF04438),
    ]

    /// 走了 progress 成時的色碼
    static func ripeningRGB(_ progress: Double) -> RGB {
        Grow.ripening(progress, at: Params.ripeStops, colors: ripeStops)
    }
}
