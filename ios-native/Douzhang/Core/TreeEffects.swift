import Foundation

/// 以前點過的祭典與「合」開著哪些畫面。只看 TreeLog 裡有沒有那一顆：
/// 房子後來拆了、標籤刪掉了都照算（付過了不沒收）。以前的技術多給的物資在 GroveHaul。
struct TreeEffects: Equatable {
    /// 值是點過那顆祭典的標籤編號，照字排
    private(set) var shows: [TreeShow: [String]] = [:]

    init(_ log: TreeLog) {
        for text in log.nodes.keys {
            switch TreeKey(text) {
            case let .node(node)?:
                if let show = TreeTable.show(node) {
                    shows[show, default: []].append(node.typeId)
                }
            case let .join(kind)?:
                // 「合」不屬於哪一條線：只要有這個鍵，畫面就開
                if let show = TreeTable.show(kind) {
                    shows[show, default: []] += []
                }
            case nil:
                continue
            }
        }
        shows = shows.mapValues { ids in ids.sorted { SyncJoin.precedes($0, $1) } }
    }
}
