import Foundation

/// App Store 上查到的最新一版。
struct UpdateFound: Equatable {
    var version: String
    var storeURL: URL
}

/// 問 Apple 的 iTunes Lookup：只帶 bundleId 與國家，不帶任何使用者資料。
/// 沒網路、逾時、回應看不懂、還沒上架，一律回 nil，呼叫端什麼都不顯示、也不重試。
enum UpdateLookup {
    /// 逾時秒數：啟動後在背景查，查不到就算了
    static let timeout: TimeInterval = 10

    private struct Reply: Decodable {
        var resultCount: Int
        var results: [Item]
    }

    private struct Item: Decodable {
        var version: String?
        var trackViewUrl: String?
        var trackId: Int?
    }

    static func url(bundleId: String, country: String) -> URL? {
        var parts = URLComponents(string: "https://itunes.apple.com/lookup")
        parts?.queryItems = [
            URLQueryItem(name: "bundleId", value: bundleId),
            URLQueryItem(name: "country", value: country),
        ]
        return parts?.url
    }

    /// 看懂回應：用第一筆的 version 當最新版本、trackViewUrl 當 App Store 頁面；
    /// 沒有 trackViewUrl 就用 trackId 組一個。resultCount 是 0（還沒上架、這一區沒有）回 nil。
    static func parse(_ data: Data, country: String) -> UpdateFound? {
        guard let reply = try? JSONDecoder().decode(Reply.self, from: data),
              reply.resultCount > 0,
              let item = reply.results.first,
              let version = item.version, VersionCompare.parts(version) != nil
        else { return nil }
        if let text = item.trackViewUrl, let link = URL(string: text) {
            return UpdateFound(version: version, storeURL: link)
        }
        guard let trackId = item.trackId,
              let link = URL(string: "https://apps.apple.com/\(country)/app/id\(trackId)")
        else { return nil }
        return UpdateFound(version: version, storeURL: link)
    }

    /// 真的連出去查一次。不用快取：要的是 App Store 現在的版本。
    static func fetch(bundleId: String, country: String) async -> UpdateFound? {
        guard let link = url(bundleId: bundleId, country: country) else { return nil }
        var request = URLRequest(url: link)
        request.timeoutInterval = timeout
        request.cachePolicy = .reloadIgnoringLocalCacheData
        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse, http.statusCode == 200
        else { return nil }
        return parse(data, country: country)
    }

    /// 測試開關「模擬有新版本」查不到真的頁面時，開這一區 App Store 搜尋這個 app 名字的結果。
    static func searchURL(appName: String, country: String) -> URL? {
        var parts = URLComponents(string: "https://apps.apple.com/\(country)/search")
        parts?.queryItems = [URLQueryItem(name: "term", value: appName)]
        return parts?.url
    }
}
