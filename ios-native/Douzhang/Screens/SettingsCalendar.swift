import SwiftUI
import UIKit

/// 設定頁「資料」區的「寫進行事曆」：買了是開關，下面一句講明；沒買點了進付費頁。
/// 說明是常駐的（準則 3-4 的例外）：寫進去的 app 刪不掉，要在打開之前就看得到。
struct SettingsCalendar: View {
    var isOwned: Bool
    var onLocked: () -> Void

    @Environment(AppModel.self) private var model

    var body: some View {
        if isOwned {
            opened.task { await model.calendar.look() }
        } else {
            SettingsRow(
                icon: "calendar",
                label: Words.calendarRow,
                value: Words.fullRow,
                action: onLocked
            )
        }
    }

    private var opened: some View {
        let shot = LaunchOptions.drawsCalendarProblem
        let problem = shot ? CalendarProblem.noAccess : model.calendar.problem
        return VStack(alignment: .leading, spacing: .zero) {
            SettingsToggle(
                icon: "calendar",
                label: Words.calendarRow,
                isOn: shot || model.calendar.isOn
            ) { isOn in
                Task { await model.calendar.turn(isOn) }
            }
            PixelSettingsNote(text: Words.calendarNote)
                .padding(.bottom, Tokens.Layout.item)
            if let problem {
                Button(action: fix) {
                    PixelSettingsNote(text: Words.calendarLine(problem), danger: true)
                        .frame(
                            maxWidth: .infinity,
                            minHeight: Tokens.Shape.tapMin,
                            alignment: .leading
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(FadeStyle())
            }
        }
    }

    private func fix() {
        Task {
            if await model.calendar.needsSettings() {
                SystemSettings.openApp()
            }
        }
    }
}

extension SystemSettings {
    /// 系統設定裡這個 app 的那一頁（行事曆的權限在那裡）。
    static func openApp() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
