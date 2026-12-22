@testable import Douzhang
import XCTest

/// 玩法改成部落之後，畫面上不准再出現「番茄」，計數也不用「顆」（多米 12-23）。
/// Swift 沒辦法列出一個型別所有的 static 字，所以直接讀原始檔，把每一行引號裡的字挑出來看。
/// 模擬器跑測試時讀得到這台機器上的原始檔（#filePath）。
final class WordsOldThemeTests: XCTestCase {
    private struct Line {
        var file: String
        var number: Int
        var text: String
    }

    /// 等改名：app 名字還沒定，全專案只准這一行有舊名字。改名之後把這個例外刪掉
    private let nameLine = "static let appName = "

    private var root: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
    }

    /// 第一個引號到最後一個引號之間的字：字串裡還可能包著字串（三元運算），不逐個配對。
    /// 整行是註解的跳過，行尾的註解切掉
    private func quoted(_ line: String) -> String {
        let code = line.trimmingCharacters(in: .whitespaces)
        guard !code.hasPrefix("//") else { return "" }
        let body = code.components(separatedBy: " // ").first ?? code
        return body.components(separatedBy: "\"").dropFirst().dropLast().joined(separator: " ")
    }

    private func lines(_ folder: String) throws -> [Line] {
        let base = root.appendingPathComponent(folder)
        let names = FileManager.default.enumerator(atPath: base.path)?.allObjects ?? []
        var found: [Line] = []
        for case let name as String in names where name.hasSuffix(".swift") {
            let url = base.appendingPathComponent(name)
            let text = try String(contentsOf: url, encoding: .utf8)
            for (index, line) in text.components(separatedBy: "\n").enumerated() {
                let words = line.contains(nameLine) ? "" : quoted(line)
                guard !words.isEmpty else { continue }
                found.append(Line(file: name, number: index + 1, text: words))
            }
        }
        return found
    }

    func test畫面上的字沒有番茄() throws {
        for folder in ["Douzhang", "DouzhangLive", "Shared"] {
            let all = try lines(folder)
            XCTAssertFalse(all.isEmpty, "\(folder) 讀不到原始檔")
            for line in all {
                XCTAssertFalse(
                    line.text.contains("番茄"),
                    "\(line.file):\(line.number) \(line.text)"
                )
            }
        }
    }

    /// 出門那幾個檔的「幾顆扁石頭」是真的在數石頭，不算
    func test計數不用顆() throws {
        let words = try lines("Douzhang/Design").filter {
            $0.file.hasPrefix("Words") && !$0.file.hasPrefix("WordsTrip")
        }
        XCTAssertFalse(words.isEmpty)
        for line in words {
            XCTAssertFalse(line.text.contains("顆"), "\(line.file):\(line.number) \(line.text)")
        }
    }

    /// 用到 app 名字的幾句：拿掉名字之後也不准有
    func test帶名字的句子只有名字那幾個字() {
        let named = [
            Words.notificationOffLine,
            Words.importTooBig,
            Words.fullName,
            BackupFiles.backupName(Moment.local(2026, 12, 23, 9)),
        ]
        for line in named {
            XCTAssertTrue(line.contains(Words.appName), line)
            let rest = line.replacingOccurrences(of: Words.appName, with: "")
            XCTAssertFalse(rest.contains("番茄"), line)
        }
    }
}
