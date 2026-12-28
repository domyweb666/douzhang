/// 待機的天空與樹（動畫第 3 批）：雲多久飄一格、樹梢多久晃一次。距離是場景的格，時間是秒。
/// 都還沒在真機上調過；要慢、要小，看著大時間的時候不能覺得旁邊有東西在動。
extension Tokens {
    enum Breeze {
        // MARK: 雲

        /// 幾秒飄一格
        static let cloudBeat = 3.0
        /// 首頁大時間左邊那一朵：在原本的位置左右來回，最多往左、往右幾格。
        /// 往右只有一點點，不能飄到數字後面；往左飄出去一半再回來
        static let cloudLeft = 12
        static let cloudRight = 2

        // MARK: 樹梢

        /// 每幾秒抽一次籤：幾成的機會沒有樹動，不然挑一棵晃一次。一次最多一棵
        static let treeSlot = 6.0
        static let treeQuiet = 0.35
        /// 抽到之後最晚等幾秒才開始晃：每次間隔才不會一樣
        static let treeWait = 4.0
        /// 晃一次的樣子，一拍一個：上面那一截往右、往左幾格；一拍幾秒
        static let treeLeans = [1, 0, -1, 0, 1]
        static let treeBeat = 0.32
        /// 樹梢是整棵的上面幾成
        static let treeTop = 0.2

        /// 時刻剛好落在兩拍中間那條線上時，浮點數會差一點點
        static let slack = 0.001
    }
}
