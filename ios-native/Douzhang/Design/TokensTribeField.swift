/// 部落場景的格子排五排、六排時要的尺寸（12-22 第三批）。色盤與其他尺寸在 TokensTribeArt.swift。
extension Tokens.TribeArt {
    /// 全部的排加起來最多幾格高：排數變多時一排跟著變矮（4 排 20、5 排 16、6 排 13），
    /// 地面要的高度不變。一排最高還是 plotTall
    static let plotsTall = 80
    /// 每個時代右下角那樣東西（麥田、大旗、鐵砧、噴泉）離右邊幾格；腳跟營火、村民踩同一排
    static let cornerInset = 3
}
