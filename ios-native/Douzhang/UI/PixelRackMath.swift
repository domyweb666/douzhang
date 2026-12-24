import CoreGraphics
import Foundation

/// 一句話裡的一段：數字，或數字以外的字。
struct PixelRackPiece: Equatable {
    var text: String
    var isDigits: Bool
}

/// 紀錄頁把現成的字拆給點陣數字畫，都是純函式（PixelRackTests 逐條查）。
enum PixelRackText {
    /// 「2 小時 25 分」拆成 2、小時、25、分：數字那幾段畫成點陣數字，其他照舊用系統字。
    /// 空白丟掉，可是空白兩邊不會黏成同一段。字本身不動（還是 Words 給的那一句），讀屏照念原句。
    static func pieces(_ text: String) -> [PixelRackPiece] {
        var found: [PixelRackPiece] = []
        var isFresh = true
        for char in text {
            guard !char.isWhitespace else {
                isFresh = true
                continue
            }
            let isDigit = char.isASCII && char.isNumber
            if !isFresh, let last = found.last, last.isDigits == isDigit {
                found[found.count - 1].text.append(char)
            } else {
                found.append(PixelRackPiece(text: String(char), isDigits: isDigit))
            }
            isFresh = false
        }
        return found
    }

    /// 月曆格子上的日期拆成前面小的那一段與日：「12/1」是「12/」與「1」，「22」只有日。
    /// 斜線是半形的（點陣數字只有半形斜線的字形）。
    static func cell(_ label: String) -> (lead: String, day: String) {
        guard let slash = label.lastIndex(of: "/") else { return ("", label) }
        let next = label.index(after: slash)
        return (String(label[..<next]), String(label[next...]))
    }
}

/// 長條圖的一段：id 是第幾個標籤（由下往上數，對到 StatsDay.parts 的順序）。
struct PixelRackSlab: Equatable, Identifiable {
    var id: Int
    var tall: CGFloat
}

/// 分析的長條換成整數點的像素畫法。數值與比例尺的算法不變，只是邊對到整數點。
enum PixelRackBars {
    /// 一天那根長條每一段多高（點），由上往下排。full 是最高那天的高度、tallest 是最高那天的分鐘數。
    /// 邊界在累計上取整數：整根的高度就是「這天的分鐘占最高那天幾成」取整數，每一段不會各自多算或少算。
    static func slabs(_ minutes: [Double], tallest: Double, full: CGFloat) -> [PixelRackSlab] {
        guard tallest.isFinite, tallest > 0 else { return [] }
        var edge: CGFloat = 0
        var sum = 0.0
        var found: [PixelRackSlab] = []
        for (index, part) in minutes.enumerated() {
            sum += part.isFinite ? max(0, part) : 0
            let next = (CGFloat(min(1, sum / tallest)) * full).rounded()
            found.append(PixelRackSlab(id: index, tall: max(0, next - edge)))
            edge = max(edge, next)
        }
        return found.reversed()
    }

    /// 占比那一條填多寬：占幾成乘上整條的寬，取整數點；壞掉的數字當 0。
    static func share(_ share: Double, width: CGFloat) -> CGFloat {
        guard share.isFinite, width.isFinite, width > 0 else { return 0 }
        return (CGFloat(min(1, max(0, share))) * width).rounded()
    }
}
