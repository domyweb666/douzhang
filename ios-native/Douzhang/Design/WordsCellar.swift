import Foundation

/// 地窖外框（介面以玩法重排 GG1）的字：幾個地方的名字與讀屏念的。
/// 「日記」用原本的 WordsTribeUI.diary。先進 .uiux/05-設計代號/詞彙表-暫定.md 才寫在這裡。
enum WordsCellar {
    /// 整層的名字：讀屏進來時念一次
    static let cellar = "地窖"
    /// 讀屏念土層左邊那顆「地窖」鈕：先說裡面有什麼
    static let cellarA11y = "地窖，倉庫、日記與設定"
    /// 左上那塊牌子上的字：點了回主畫面
    static let ground = "地面"
    /// 讀屏念那塊牌子
    static let groundA11y = "回地面"
    /// 兩顆分頁的第一顆（第二顆是 WordsTribeUI.diary）
    static let store = "倉庫"
    /// 12-28 多米：從「行囊」改回「設定」，程式裡的名字（pack、PackRoute）沒跟著改。
    /// 右上圖示牌子的讀屏名字、那一頁的大標題、從那一頁推進去之後返回鍵上的字
    static let pack = "設定"
}
