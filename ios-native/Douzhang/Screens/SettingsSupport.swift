import SwiftUI
import VeggieKit

/// 設定頁的「支援」那一區：支援對話、意見回饋、評分（有 Apple ID 才出現）、分享給朋友。
/// 支援對話放第一列，點了推進「我的回報」清單（SettingsScreen 的 navigationDestination）；
/// 多米回了還沒讀時，右邊灰字寫幾則新回覆。寄信的意見回饋留著，排在它下面。
/// 意見回饋只開寫信畫面，寄不寄由使用者自己按；信末只帶版本、iOS、機型、語言，不帶任何紀錄。
struct SettingsSupport: View {
    @Environment(\.openURL) private var openURL
    @Environment(PagerMotion.self) private var pager
    /// 多米回了幾則還沒讀，所有回報加起來（App 回到前景時問官網、清單頁撈到時加總，SupportChatUnread 存的）
    @AppStorage(SupportChatSetup.unreadKey) private var supportUnread = 0
    @State private var writingMail = false
    @State private var mailFailed = false

    private let config = VeggieConfig.douzhang

    var body: some View {
        SettingsSection(
            title: VeggieText.support,
            footer: mailFailed ? Words.noMailApp : nil
        ) {
            if SupportChatSetup.config != nil {
                SettingsRow(
                    icon: "bubble.left",
                    label: SupportChatText.title,
                    value: supportUnread > 0 ? SupportChatText.unreadBadge(supportUnread) : nil
                ) {
                    pager.supportOpen = true
                }
                SettingsDivider()
            }
            if let address = config.supportEmail {
                feedbackRow(address)
                SettingsDivider()
            }
            if let url = config.writeReviewURL {
                Link(destination: url) {
                    VeggieRow(icon: "star", title: VeggieText.rate, accessory: .external)
                }
                .buttonStyle(FadeStyle())
                SettingsDivider()
            }
            ShareLink(item: config.shareText) {
                VeggieRow(
                    icon: "square.and.arrow.up",
                    title: VeggieText.share,
                    accessory: .external
                )
            }
            .buttonStyle(FadeStyle())
        }
    }

    private func feedbackRow(_ address: String) -> some View {
        SettingsRow(icon: "envelope", label: VeggieText.feedback) { writeMail(to: address) }
            .sheet(isPresented: $writingMail) {
                FeedbackMailView(recipient: address, feedback: Feedback(config: config)) {
                    writingMail = false
                }
                .ignoresSafeArea()
            }
    }

    /// 手機設了郵件帳號就開系統寫信畫面；沒有就交給別的寄信 app，連那也沒有才說寄不出去。
    private func writeMail(to address: String) {
        mailFailed = false
        if Feedback.canUseMailSheet {
            writingMail = true
            return
        }
        guard let url = Feedback(config: config).mailtoURL(to: address) else {
            mailFailed = true
            return
        }
        openURL(url) { accepted in
            mailFailed = !accepted
        }
    }
}
