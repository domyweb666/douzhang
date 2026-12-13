import SwiftUI

/// 計時中的番茄與外圈的顏色（12-13 晚上多米選的設計稿 M）：固定綠→黃→紅，跟標籤、主題、深淺模式都無關。
/// 顏色只講「熟了幾成」，像紅綠燈：前一半綠、四分之三左右轉黃、最後八分之一才紅。
/// 深色模式同一組色碼（亮度本來就夠）。「再做一下」那段進度維持 1，一直是紅的（Grow.progress）。
/// 收下掉進番茄堆的番茄、計時中左上標籤膠囊裡的小番茄還是標籤色（Tokens.Tomato.fill）。
extension Tokens.Tomato {
    /// 停點的色碼：綠、黃綠、黃、橘、紅。在哪一成換色是 Params.ripeStops，一一對齊
    static let ripeStops = [
        RGB(hex: 0x5DB04A),
        RGB(hex: 0x8FBF3A),
        RGB(hex: 0xF2C12E),
        RGB(hex: 0xF2862C),
        RGB(hex: 0xE5452E),
    ]

    /// 走了 progress 成時的色碼
    static func ripeningRGB(_ progress: Double) -> RGB {
        Grow.ripening(progress, at: Params.ripeStops, colors: ripeStops)
    }

    /// 走了 progress 成時的顏色：計時中長大的番茄、外圈走過的那段、付費頁的示意
    static func ripening(_ progress: Double) -> Color {
        ripeningRGB(progress).color
    }
}
