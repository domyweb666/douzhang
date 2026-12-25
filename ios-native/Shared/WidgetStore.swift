import Foundation

/// 中的那張小工具上面的部落小圖有哪幾張：平常、專注中（天色亮、村民舉手）。
enum WidgetScene: String, CaseIterable {
    case idle
    case focus
}

/// app 寫、小工具讀的那個資料夾（App Group）。裡面只有這幾個檔：那一包 JSON 與四張部落小圖。
/// 只留在這支手機；裡面有標籤名與「在做什麼」那一行（使用者打的字），不上傳、不進匯出檔。
enum WidgetStore {
    /// 要跟 project.yml 兩個 target 的 entitlements 同一個
    static let group = "group.org.domyweb.douzhang"
    /// 桌面那兩張、鎖定畫面那三種各一個 kind
    static let homeKind = "TribeToday"
    static let lockKind = "TribeLock"
    private static let packName = "widget-pack.json"

    /// 沒有群組權限（還沒簽進去）時是 nil：app 不寫，小工具畫沒有資料的樣子
    static var folder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    }

    /// 讀不到、讀不懂都回 nil。
    static func load(from folder: URL?) -> WidgetPack? {
        guard let folder,
              let data = try? Data(contentsOf: folder.appendingPathComponent(packName))
        else { return nil }
        return try? JSONDecoder().decode(WidgetPack.self, from: data)
    }

    static func save(_ pack: WidgetPack, in folder: URL) throws {
        let data = try JSONEncoder().encode(pack)
        try data.write(to: folder.appendingPathComponent(packName), options: .atomic)
    }

    /// 部落小圖放哪：檔名由這裡自己組，不收外面的字。
    static func sceneURL(_ scene: WidgetScene, dark: Bool, in folder: URL) -> URL {
        let look = dark ? "dark" : "light"
        return folder.appendingPathComponent("widget-scene-\(scene.rawValue)-\(look).png")
    }
}
