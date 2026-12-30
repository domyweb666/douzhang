extension LaunchOptions {
    /// 截圖走查打開地圖空殼時的樣子。只開畫面
    struct MapShot {
        let load: MapLoad
        let isWide: Bool
        let isFar: Bool
    }

    /// "map-shell-window"、"-wide"、"-far"、"-usual"：首頁的窗、整頁、縮到看得到整張、平常的量
    static var mapShell: MapShot? {
        switch value("DOUZHANG_PAGE") {
        case "map-shell-window": MapShot(load: .full, isWide: false, isFar: false)
        case "map-shell-wide": MapShot(load: .full, isWide: true, isFar: false)
        case "map-shell-far": MapShot(load: .full, isWide: true, isFar: true)
        case "map-shell-usual": MapShot(load: .usual, isWide: true, isFar: false)
        default: nil
        }
    }
}
