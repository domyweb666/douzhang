import Foundation
import os
import WidgetKit

/// 桌面與鎖定畫面的小工具。該寫什麼由 WidgetPlan 算；這裡只管把那一包與部落的小圖寫進
/// App Group 的資料夾，再叫系統重畫。跟動態島那張卡一樣：狀態改了就對一次，內容沒變不寫。
/// 任何失敗都只是小工具沒更新，計時照常。沒有群組權限（資料夾是 nil）就什麼都不做。
@MainActor
final class WidgetShelf {
    private static let log = Logger(subsystem: "org.domyweb.douzhang", category: "widget")

    private let folder: URL?
    private let reload: () -> Void
    private var lastPack: WidgetPack?
    private var lastLook: WidgetSceneLook?
    private var painted = false

    init(
        folder: URL? = WidgetStore.folder,
        reload: @escaping () -> Void = { WidgetCenter.shared.reloadAllTimelines() }
    ) {
        self.folder = folder
        self.reload = reload
    }

    /// force：開機、回到前景時不管內容變了沒都寫一次（過了半夜今天要歸零）。
    func sync(_ state: AppState, now: Millis, force: Bool = false) {
        guard let folder else { return }
        let palette = PixelPalette.find(ThemeState.shared.palette.id)
        let pack = WidgetPlan.pack(state, now: now, palette: palette)
        if !force, pack == lastPack {
            return
        }
        do {
            try WidgetStore.save(pack, in: folder)
            lastPack = pack
            reload()
        } catch {
            // 只記哪一種錯：那一包裡有標籤名與在做什麼，不准進 log
            let kind = String(describing: type(of: error))
            Self.log.error("widget pack not saved: \(kind, privacy: .public)")
        }
    }

    /// 部落變了：重畫中的那張上面的小圖（平常、專注中 × 淺色、深色）。看起來一樣就不重畫。
    /// look 是 nil（部落關著）：把圖刪掉，小工具自己畫天、地、營火。
    func paint(_ look: WidgetSceneLook?) {
        guard let folder, !painted || look != lastLook else { return }
        painted = true
        lastLook = look
        for scene in WidgetScene.allCases {
            for dark in [false, true] {
                let url = WidgetStore.sceneURL(scene, dark: dark, in: folder)
                let data = look.flatMap { WidgetScenePaint.png($0, scene: scene, dark: dark) }
                Self.put(data, at: url)
            }
        }
        reload()
    }

    /// 有圖就寫、沒圖就刪。本來就沒有那個檔不算錯。
    private static func put(_ data: Data?, at url: URL) {
        do {
            if let data {
                try data.write(to: url, options: .atomic)
            } else if FileManager.default.fileExists(atPath: url.path) {
                try FileManager.default.removeItem(at: url)
            }
        } catch {
            let kind = String(describing: type(of: error))
            log.error("widget scene not saved: \(kind, privacy: .public)")
        }
    }
}
