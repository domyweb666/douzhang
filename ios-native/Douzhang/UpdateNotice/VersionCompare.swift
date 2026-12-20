import Foundation

/// 版本號逐段比數字：用「.」切開，每段轉成整數，缺的段當 0。
/// 所以 1.10 大於 1.9、1.2 等於 1.2.0。有任何一段不是純數字就比不了（回 nil），呼叫端一律當作不提示。
enum VersionCompare {
    /// 切成一段一段的整數；空字串、有非數字的段（1.2b、1..2）都回 nil。
    static func parts(_ version: String) -> [Int]? {
        let pieces = version.split(separator: ".", omittingEmptySubsequences: false)
        guard !pieces.isEmpty else { return nil }
        var numbers: [Int] = []
        for piece in pieces {
            guard !piece.isEmpty, piece.allSatisfy(\.isASCII), piece.allSatisfy(\.isNumber),
                  let number = Int(piece)
            else { return nil }
            numbers.append(number)
        }
        return numbers
    }

    /// 左邊比右邊：比較小、一樣、比較大。任何一邊比不了就回 nil。
    static func order(_ left: String, _ right: String) -> ComparisonResult? {
        guard let leftParts = parts(left), let rightParts = parts(right) else { return nil }
        for index in 0 ..< max(leftParts.count, rightParts.count) {
            let leftPart = index < leftParts.count ? leftParts[index] : 0
            let rightPart = index < rightParts.count ? rightParts[index] : 0
            if leftPart != rightPart {
                return leftPart < rightPart ? .orderedAscending : .orderedDescending
            }
        }
        return .orderedSame
    }

    /// candidate 是不是比 current 新。比不了就不是。
    static func isNewer(_ candidate: String, than current: String) -> Bool {
        order(candidate, current) == .orderedDescending
    }

    /// 兩個版本號是不是同一版（1.2 與 1.2.0 算同一版）。比不了就不是。
    static func isSame(_ left: String, _ right: String) -> Bool {
        order(left, right) == .orderedSame
    }

    /// 比這一版高一版的版本號（最後一段加一）：測試開關「模擬有新版本」用。比不了就原樣加 .1。
    static func bumped(_ version: String) -> String {
        guard var numbers = parts(version), let last = numbers.last else { return version + ".1" }
        numbers[numbers.count - 1] = last + 1
        return numbers.map(String.init).joined(separator: ".")
    }
}
