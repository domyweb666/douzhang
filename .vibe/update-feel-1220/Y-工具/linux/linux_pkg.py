"""把 ios-native 裡不碰 Apple 框架的檔挑出來，組成一個 Linux 編得動的 Swift 套件，跑得到的測試一起帶。

macOS 機器排不到的時候用：規則、存檔、文字這三層照樣能編、能測。畫面與像素圖編不了，還是要 macOS。
用法：python linux_pkg.py <ios-native> <輸出資料夾>
"""

import re
import sys
from pathlib import Path

ROOT, OUT = Path(sys.argv[1]), Path(sys.argv[2])
FREE = {"Foundation", "Observation", "os", "XCTest"}
IMPORT = re.compile(r"^(?:@\w+ )?import (\w+)", re.M)
DEFINE = re.compile(
    r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:(?:final|public|indirect) )*"
    r"(?:class|struct|enum|protocol|actor|typealias) (\w+)",
    re.M,
)
# 用到 WordsFull（StoreKit）、連線、換頁的，不帶
DROP = {"FullOffer", "UpdateLookup", "RhythmDotsTests", "WordsOldThemeTests"}
# 住在碰得到 Apple 框架的檔裡、但自己很乾淨的型別：只抄那一段出來
LIFT = {
    "RackMode": "Douzhang/Screens/RackScreen.swift",
    "Page": "Douzhang/App/AppModel.swift",
    "TomatoTone": "Douzhang/Design/TomatoTints.swift",
    "TomatoColor": "Douzhang/Design/TomatoTints.swift",
    "November": "DouzhangTests/RackCalendarTests.swift",
}
# 只算數字的像素圖那幾個檔（村民怎麼走、收下時跪拜、蓋房子）：准用下面 PIXEL_LIFT 與代號檔裡的東西
PIXEL = {
    "TokensTribeArt", "TokensKneel", "TokensKneelMore", "PixelFolk", "PixelStroll", "PixelDash", "PixelDrop",
    "PixelKneel", "PixelKneelGait", "TokensKneelGlow", "PixelDust", "PixelKneelPlay", "PixelKneelPlayTests", "PixelTurn", "PixelLayers", "PixelVisit", "TokensBuild", "PixelBuildPlay", "PixelBuildPlayTests", "PixelBegan", "PixelBeganTests", "PixelArtRite", "PixelArtRiteFolk",
    "PixelArtRiteFolkMore", "PixelArtRiteGoods", "PixelFolkTests", "PixelKneelTests", "PixelDropTests",
    "PixelToken", "PixelTokenTests", "PixelRiteBeat", "PixelRiteBeatTests", "PixelTurnTests", "PixelStrollTests", "PixelLayersTests", "PixelArtRiteTests", "PixelRiteCueTests",
    "TokensSunup", "PixelSunup", "PixelWatch", "PixelSunupTests", "PixelWatchTests",
}
# II 下地窖
PIXEL |= {"TokensStrata", "StrataGlide", "StrataGlideTests"}
# 動畫第 3 批：雲與樹
PIXEL |= {"TokensBreeze", "PixelBreeze", "PixelBreezeTests"}
# II 換時代
PIXEL |= {p.stem for p in (ROOT / "Douzhang/UI").glob("PixelArt*.swift")}
PIXEL |= {"PixelFieldLayout", "PixelRoam", "TokensTribeField"}
PIXEL |= {p.stem for d in ("Douzhang/UI", "DouzhangTests") for p in (ROOT / d).glob("PixelEra*.swift")}
PIXEL |= {p.stem for p in (ROOT / "Douzhang/Design").glob("TokensEra*.swift")}
# KK 開包
PIXEL |= {p.stem for d in ("Douzhang/UI", "Douzhang/Design", "DouzhangTests") for p in (ROOT / d).glob("*Sack*.swift")}
PIXEL_LIFT = {
    "PixelRun": "Douzhang/UI/PixelSprite.swift",
    "PixelSprite": "Douzhang/UI/PixelSprite.swift",
    "PixelWorship": "Douzhang/UI/PixelField.swift",
}
PIXEL_LIFT["PixelSpot"] = "Douzhang/UI/PixelSprite.swift"
SHIM_PIXEL = '''/// 代號的外殼在 Tokens.swift（要 SwiftUI）；顏色只留色碼
enum Tokens {}
struct TintPair: Equatable {
    let light: UInt32
    let dark: UInt32
    init(_ light: UInt32, _ dark: UInt32) {
        self.light = light
        self.dark = dark
    }
}
'''
SHIM_OS = '''/// Linux 沒有 os.Logger：收下、不做事
public struct OSLogPrivacy: Sendable {
    public static let `public` = OSLogPrivacy()
    public static let `private` = OSLogPrivacy()
}
public struct OSLogMessage: ExpressibleByStringInterpolation {
    public struct StringInterpolation: StringInterpolationProtocol {
        public init(literalCapacity: Int, interpolationCount: Int) {}
        public mutating func appendLiteral(_ literal: String) {}
        public mutating func appendInterpolation<T>(_ value: T, privacy: OSLogPrivacy = .public) {}
    }
    public init(stringLiteral value: String) {}
    public init(stringInterpolation: StringInterpolation) {}
}
public struct Logger: Sendable {
    public init(subsystem: String, category: String) {}
    public func debug(_ message: OSLogMessage) {}
    public func info(_ message: OSLogMessage) {}
    public func notice(_ message: OSLogMessage) {}
    public func warning(_ message: OSLogMessage) {}
    public func error(_ message: OSLogMessage) {}
    public func fault(_ message: OSLogMessage) {}
}
'''
SHIM_URL = '''/// Linux 的 Foundation 沒有這幾個捷徑
extension URL {
    static var applicationSupportDirectory: URL { temporaryDirectory.appendingPathComponent("support") }
    static var documentsDirectory: URL { temporaryDirectory.appendingPathComponent("documents") }
    static var temporaryDirectory: URL { URL(fileURLWithPath: NSTemporaryDirectory()) }
    func startAccessingSecurityScopedResource() -> Bool { true }
    func stopAccessingSecurityScopedResource() {}
}
/// Linux 沒有 CoreFoundation 的型別編號：布林解出來是 Bool，或包著 Bool 的 NSNumber
func CFBooleanGetTypeID() -> Int { 1 }
func CFGetTypeID(_ value: Any) -> Int {
    if type(of: value) == Bool.self { return 1 }
    guard let number = value as? NSNumber else { return 0 }
    return String(cString: number.objCType) == "c" || String(cString: number.objCType) == "B" ? 1 : 0
}
'''
PACKAGE = '''// swift-tools-version: 6.0
import PackageDescription
let package = Package(
    name: "Douzhang",
    targets: [
        .target(name: "os"),
        .target(name: "Douzhang", dependencies: ["os"]),
        .testTarget(name: "DouzhangTests", dependencies: ["Douzhang"]),
    ],
    swiftLanguageModes: [.v5]
)
'''


def load(folder):
    return {p: p.read_text(encoding="utf-8") for p in sorted((ROOT / folder).rglob("*.swift"))}


def names(text):
    code = re.sub(r'"[^"\n]*"', "", re.sub(r"//.*", "", text))
    return set(re.findall(r"\b[A-Z]\w+", code))


def lift(name, text):
    """從 enum 或 extension 那一行抄到對應的右大括號（頂格的那個）。"""
    found = re.search(rf"^(?:enum|extension|struct) {name}\b.*?^\}}\n", text, re.M | re.S)
    assert found, f"找不到 {name}"
    return found.group(0)


def usable(files, known, outside):
    """留下只用到留得住的型別的檔，一輪一輪踢到不再變。"""
    where = {}
    for path, text in files.items():
        for name in DEFINE.findall(text):
            where.setdefault(name, set()).add(path)
    good = {p for p, text in files.items() if p.stem not in DROP
            and set(IMPORT.findall(text)) <= FREE | {"Douzhang"} | ({"CoreGraphics"} if p.stem in PIXEL else set())}
    why = {p: "import" for p in files if p not in good}
    while True:
        drop = {}
        for path in good:
            for name in names(files[path]):
                if name in known or (path.stem in PIXEL and name in {"Tokens", "TintPair", *PIXEL_LIFT}):
                    continue
                home = where.get(name)
                if (home and not home & good) or (not home and name in outside):
                    drop[path] = name
                    break
        if not drop:
            return good, why, where
        good -= set(drop)
        why.update(drop)


def put(folder, files, good, extra):
    base = OUT / folder
    base.mkdir(parents=True, exist_ok=True)
    for path in good:
        # Linux 的 tearDownWithError 不算在主執行緒上，碰不到 @MainActor 類別的欄位
        text = files[path].replace("private var folder: URL {", "private nonisolated var folder: URL {")
        text = text.replace("import CoreGraphics", "import Foundation")
        (base / path.name).write_text(text, encoding="utf-8")
    (base / "Lifted.swift").write_text(extra, encoding="utf-8")


app = {p: t for p, t in load("Douzhang").items() if "SupportChat" not in p.parts}
tests = load("DouzhangTests")
app_lift = {n: lift(n, (ROOT / f).read_text(encoding="utf-8")) for n, f in LIFT.items() if f.startswith("Douzhang/")}
test_lift = {n: lift(n, (ROOT / f).read_text(encoding="utf-8")) for n, f in LIFT.items() if "Tests/" in f}
pixel_lift = "".join(lift(n, (ROOT / f).read_text(encoding="utf-8")) for n, f in PIXEL_LIFT.items())
shared = {n for text in load("Shared").values() for n in DEFINE.findall(text)}
good, why, where = usable(app, set(app_lift), shared)
gone = shared | {n for n, homes in where.items() if not homes & good and n not in app_lift}
picked, skipped, _ = usable(tests, set(test_lift), gone)

put("Sources/Douzhang", app, good, "import Foundation\n" + "".join(app_lift.values()) + pixel_lift + SHIM_PIXEL + SHIM_URL)
put("Tests/DouzhangTests", tests, picked, "@testable import Douzhang\nimport Foundation\n" + "".join(test_lift.values()))
(OUT / "Sources/os").mkdir(parents=True, exist_ok=True)
(OUT / "Sources/os/Logger.swift").write_text(SHIM_OS, encoding="utf-8")
(OUT / "Package.swift").write_text(PACKAGE, encoding="utf-8")

print(f"程式 {len(good)}／{len(app)} 個檔，測試 {len(picked)}／{len(tests)} 個檔")
for title, found in (("程式沒帶", why), ("測試沒帶", skipped)):
    print(f"--- {title}（後面是第一個擋住的名字）")
    print("、".join(f"{p.stem}:{n}" for p, n in sorted(found.items())))
