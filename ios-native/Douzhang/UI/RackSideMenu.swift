import SwiftUI

/// 左上選單：從左邊滑出的側邊欄（照蒜日子 CalendarScreen 的 sideMenu，比較稿 X 版）。
/// 上面番茄帳，再來月、週、3 天、天，分隔線下面「分析」。目前那一種整列標起來。
/// 只能按左上圓鈕打開，不從螢幕左緣拖出來：三頁本來就左右滑換頁，會打架。
/// 收起來：點暗幕、選一列、把側邊欄往左拉。拉的手勢掛在整片上，打開時左右滑不會換頁。
struct RackSideMenu: View {
    @Binding var isOpen: Bool
    var mode: RackMode
    var view: RackView
    var onPick: (RackMode, RackView) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 側邊欄被手指往左拉了多遠（負的）。放手或手勢被取消就自己回到 0
    @GestureState(resetTransaction: Transaction(animation: Tokens.Motion.transition))
    private var drag: CGFloat = 0

    /// 照比較稿的順序：月在最上面
    private let views: [RackView] = [.month, .week, .three, .day]

    var body: some View {
        ZStack(alignment: .leading) {
            if isOpen {
                Tokens.Colors.shadow.opacity(Tokens.RackMenu.scrim)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { isOpen = false }
                    .accessibilityLabel(Words.rackMenuClose)
                    .accessibilityAddTraits(.isButton)
                    .transition(.opacity)
                panel
                    .offset(x: drag)
                    // 開了「減少動態效果」就不滑，只淡入淡出
                    .transition(reduceMotion ? .opacity : .move(edge: .leading))
                    .zIndex(1)
            }
        }
        // 打開時整片吃掉左右拖：不換頁；往左拉夠遠就收起來
        .gesture(swipe, including: isOpen ? .all : .subviews)
        .animation(Tokens.Motion.transition, value: isOpen)
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: Tokens.RackMenu.dragStart)
            .updating($drag) { value, offset, _ in
                offset = min(0, value.translation.width)
            }
            .onEnded { value in
                let across = value.translation.width
                let isSideways = abs(across) > abs(value.translation.height)
                if isSideways, min(across, value.predictedEndTranslation.width)
                    < -Tokens.RackMenu.swipeClose
                {
                    isOpen = false
                }
            }
    }

    private var panel: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
                HStack(spacing: Tokens.Layout.group) {
                    TomatoView(color: .red, size: Tokens.RackMenu.logo)
                        .accessibilityHidden(true)
                    Text(Words.appName)
                        .font(Tokens.Fonts.section)
                        .foregroundStyle(Tokens.Colors.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
                .padding(Tokens.Layout.cardPad)
                ForEach(views, id: \.self) { item in
                    row(Self.label(item), isCurrent: mode == .calendar && view == item) {
                        RackViewIcon(view: item)
                    } action: {
                        onPick(.calendar, item)
                    }
                }
                Tokens.Colors.separator
                    .frame(height: Tokens.Shape.hairline)
                    .padding(.horizontal, Tokens.Layout.cardPad)
                    .padding(.vertical, Tokens.Layout.item)
                row(Words.rackModeStats, isCurrent: mode == .stats) {
                    RackStatsIcon()
                } action: {
                    onPick(.stats, view)
                }
            }
            .padding(.trailing, Tokens.Layout.group)
            .padding(.bottom, Tokens.Space.section)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: Tokens.RackMenu.width)
        .frame(maxHeight: .infinity)
        .background(Tokens.Colors.card.ignoresSafeArea())
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape) { isOpen = false }
    }

    static func label(_ view: RackView) -> String {
        switch view {
        case .month: Words.viewMonth
        case .week: Words.viewWeek
        case .three: Words.viewThree
        case .day: Words.viewDay
        }
    }

    /// 一列：圖示在左、名稱在右。目前那一種整列淡底，左邊貼齊螢幕、右邊是圓的。
    private func row<Icon: View>(
        _ title: String,
        isCurrent: Bool,
        @ViewBuilder icon: () -> Icon,
        action: @escaping () -> Void
    ) -> some View {
        let half = Tokens.RackMenu.row / 2
        return Button(action: action) {
            HStack(spacing: Tokens.Layout.cardPad) {
                icon().frame(width: Tokens.RackMenu.iconColumn)
                Text(title).font(Tokens.Fonts.bodyStrong)
                Spacer(minLength: .zero)
            }
            .foregroundStyle(isCurrent ? Tokens.Colors.accentText : Tokens.Colors.textPrimary)
            .padding(.horizontal, Tokens.Layout.cardPad)
            .frame(minHeight: Tokens.RackMenu.row)
            .background(
                UnevenRoundedRectangle(bottomTrailingRadius: half, topTrailingRadius: half)
                    .fill(isCurrent ? Tokens.Colors.soft : .clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(title)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }
}

/// 四種檢視的小圖示（照蒜日子 viewKindIcon）：月三欄兩列、週四欄、3 天三欄、天一整格。
struct RackViewIcon: View {
    var view: RackView

    private var grid: (columns: Int, rows: Int) {
        switch view {
        case .month: (3, 2)
        case .week: (4, 1)
        case .three: (3, 1)
        case .day: (1, 1)
        }
    }

    var body: some View {
        let line = Tokens.RackMenu.iconLine
        let grid = grid
        RoundedRectangle(cornerRadius: Tokens.RackMenu.iconRadius)
            .strokeBorder(lineWidth: line)
            .overlay {
                GeometryReader { proxy in
                    Path { path in
                        for column in 1 ..< grid.columns {
                            let x = proxy.size.width * CGFloat(column) / CGFloat(grid.columns)
                            path.move(to: CGPoint(x: x, y: 0))
                            path.addLine(to: CGPoint(x: x, y: proxy.size.height))
                        }
                        for row in 1 ..< grid.rows {
                            let y = proxy.size.height * CGFloat(row) / CGFloat(grid.rows)
                            path.move(to: CGPoint(x: 0, y: y))
                            path.addLine(to: CGPoint(x: proxy.size.width, y: y))
                        }
                    }
                    .stroke(lineWidth: line)
                }
            }
            .frame(width: Tokens.RackMenu.iconWidth, height: Tokens.RackMenu.iconHeight)
            .accessibilityHidden(true)
    }
}

/// 分析的小圖示：三根長短不一的直條，跟檢視圖示一樣大。
struct RackStatsIcon: View {
    var body: some View {
        Image(systemName: "chart.bar")
            .font(Tokens.Fonts.bodyStrong)
            .frame(width: Tokens.RackMenu.iconWidth, height: Tokens.RackMenu.iconHeight)
            .accessibilityHidden(true)
    }
}
