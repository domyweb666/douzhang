import SwiftUI
import UniformTypeIdentifiers
import VeggieKit

/// 設定頁的「資料」那一區：iCloud 同步（買了才列）、匯出（右邊是上次自動備份那天）、匯出表格、匯入、
/// 寫進行事曆、最後一列清除。匯出表格與寫進行事曆沒買也列，右邊寫「完整版」，點了進付費頁；出錯原因（有才出）在卡片下。
struct SettingsData: View {
    @Environment(AppModel.self) private var model
    @Environment(Purchases.self) private var shop
    @Environment(PackRoute.self) private var route
    @State private var importing = false
    @State private var askingWipe = false

    static let paidAnchor = "settings-data-paid"

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            rows
            SettingsCloudLine()
            if let problem = model.backupProblem {
                PixelSettingsNote(text: problem.words, danger: true)
                    .padding(.horizontal, Tokens.Layout.cardPad)
            }
        }
        .sheet(item: $model.exportFile, onDismiss: model.exportFinished) { export in
            ShareSheet(url: export.url) { model.exportFinished() }
                .presentationDetents([.medium, .large])
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            model.importPicked(result)
        }
        .alert(
            Words.importConfirm,
            isPresented: importAsk,
            presenting: model.pendingImport
        ) { incoming in
            Button(Words.cancel, role: .cancel) { model.cancelImport() }
            // 要換上的那一份由框自己帶著：框收掉時 pendingImport 可能先被清成 nil
            Button(Words.importConfirmOk) { model.confirmImport(incoming) }
        } message: { incoming in
            Text(preview(incoming))
        }
        .modifier(WipeAsk(isAsking: $askingWipe))
    }

    private var rows: some View {
        SettingsSection(title: VeggieText.data) {
            if shop.allows(.cloud) || LaunchOptions.drawsOwned {
                SettingsCloud()
                SettingsDivider()
            }
            SettingsRow(
                icon: "square.and.arrow.up",
                label: VeggieText.exportData,
                value: lastBackup
            ) {
                model.exportBackup()
            }
            SettingsDivider()
            tableRow.id(Self.paidAnchor)
            SettingsDivider()
            SettingsRow(icon: "square.and.arrow.down", label: VeggieText.importData) {
                importing = true
            }
            SettingsDivider()
            SettingsCalendar(isOwned: owns(.calendar), onLocked: askFull)
            SettingsDivider()
            SettingsRow(
                icon: "xmark.circle",
                label: VeggieText.eraseAll,
                accessory: .none,
                danger: true
            ) {
                askingWipe = true
            }
        }
    }

    private var tableRow: some View {
        let isOwned = owns(.table)
        return SettingsRow(
            icon: "tablecells",
            label: Words.tableRow,
            value: isOwned ? nil : Words.fullRow
        ) {
            if isOwned {
                model.exportTable()
            } else {
                askFull()
            }
        }
    }

    private func owns(_ feature: FullFeature) -> Bool {
        shop.allows(feature) || LaunchOptions.drawsOwned
    }

    private func askFull() {
        route.fullAsked = true
    }

    /// 匯入的確認框：有等著換上的那一份才問。
    private var importAsk: Binding<Bool> {
        Binding(
            get: { model.pendingImport != nil },
            set: { isOn in
                if !isOn {
                    model.cancelImport()
                }
            }
        )
    }

    private func preview(_ incoming: AppState) -> String {
        let current = model.unreadable ? nil : BeanTally(model.state)
        let line = Words.importPreview(BeanTally(incoming), current: current)
        // 匯入檔帶了部落的擺法：多講一句，按了換掉連擺法一起換
        return model.tribe?.held == nil ? line : line + Words.importTribeToo
    }

    private var lastBackup: String? {
        model.lastBackup.map { Words.lastAutoBackup(Words.monthDay(Store.dayKey($0))) }
    }
}
