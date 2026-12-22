import Foundation

/// iCloud 同步的接頭：CloudLink 只認得 CloudHost 這三樣，什麼時候拉、什麼時候傳由它決定。
extension AppModel: CloudHost {
    /// 讀不懂的本機檔、沒存進去的狀態都不准合、不准傳（準則 5-19）。
    var cloudState: AppState? {
        loaded && !unreadable && !saveFailed ? state : nil
    }

    /// 換上跟別台合好的整份。不 settle、不震：進行中那顆與偏好是原樣，合併不碰。
    /// 當場寫完：合完接著就傳（CloudLink.take 看 cloudState），存不進去要在那之前就知道。
    func takeCloud(_ merged: AppState) {
        commit(merged)
        flushSaves()
    }

    func backUpForCloud() -> Bool {
        backUpSaved()
    }
}

extension CloudLink {
    /// app 用的那一個。開發版截圖走查不接真的 iCloud（正式 build 一律是真的）。
    static var standard: CloudLink {
        let drive: CloudDrive = LaunchOptions.dataFolder == nil ? ICloudDrive() : NoCloudDrive()
        return CloudLink(drive: drive, ledgerFile: .standard)
    }
}

/// 不接 iCloud：怎麼叫都是沒登入。
private struct NoCloudDrive: CloudDrive {
    func identity() async throws -> String? {
        nil
    }

    func files() async throws -> [CloudFile] {
        throw CloudError.off
    }

    func download(_: String) async {}

    func read(_: String, for _: String) async throws -> Data {
        throw CloudError.off
    }

    func write(_: String, _: Data, for _: String) async throws {
        throw CloudError.off
    }

    func erase(for _: String) async throws {
        throw CloudError.off
    }

    @MainActor
    func watch(_: @escaping @MainActor (CloudNotice) -> Void) {}

    @MainActor
    func unwatch() {}
}
