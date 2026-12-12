import SwiftUI

/// 設定頁的「成就」：一列，右邊已解鎖幾個，點了開整頁的成就。
struct SettingsAchievements: View {
    @Environment(AppModel.self) private var model
    @State private var open = false

    var body: some View {
        let book = model.achievements
        SettingsSection(title: Words.achievements) {
            SettingsRow(
                icon: "trophy",
                label: Words.achievementsUnlocked,
                value: Words.achievementsCount(book.count, of: book.total)
            ) {
                open = true
            }
        }
        .sheet(isPresented: $open) {
            AchievementsPage(book: book)
        }
    }
}
