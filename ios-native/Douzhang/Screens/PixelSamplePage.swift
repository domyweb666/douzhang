import SwiftUI

/// 設定頁裡的入口：只有開發版與 TestFlight 版看得到（跟更新提示的測試鈕同一個判斷），
/// App Store 下載的正式版整區不畫。點了從下面開一張樣本頁。
struct PixelSampleEntry: View {
    @State private var open = false
    @State private var opensSack = false
    @State private var opensMap = false

    var body: some View {
        if UpdateNoticeConfig.showsTestTools {
            SettingsSection {
                SettingsRow(icon: "square.grid.3x3", label: WordsPixelSample.title) {
                    open = true
                }
                SettingsRow(icon: "shippingbox", label: WordsPixelSample.sack) {
                    opensSack = true
                }
                SettingsRow(icon: "map", label: WordsMapShell.title) {
                    opensMap = true
                }
            }
            .fullScreenCover(isPresented: $opensMap) {
                MapShellPage { opensMap = false }
            }
            .fullScreenCover(isPresented: $opensSack) {
                SackSamplePage { opensSack = false }
            }
            .sheet(isPresented: $open) {
                PixelSamplePage { open = false }
            }
            .task { await openForShot() }
        }
    }

    /// 開發版截圖走查：排版好了再開，跟點那一列同一條路。
    private func openForShot() async {
        if LaunchOptions.mapShell != nil {
            try? await Task.sleep(for: .milliseconds(Params.tickMs))
            opensMap = true
            return
        }
        let isSack = SackSampleShot.now != nil
        guard isSack || LaunchOptions.opensPixelSample || PixelSamplePage.opensAtEnd else {
            return
        }
        try? await Task.sleep(for: .milliseconds(Params.tickMs))
        guard !isSack else {
            opensSack = true
            return
        }
        open = true
    }
}

/// 像素樣本頁（DD1）：框、面板、按鈕、開關、色塊、物資條、點陣數字、土層操作列排在一頁，
/// 最下面是鎖定畫面的卡片（PixelSampleLive）、桌面與鎖定畫面的小工具（PixelSampleWidgets），
/// 後面每一片套用之前先在這裡對樣子。右上的開關把這一頁換成另一種外觀，淺色深色都看得到。
/// 上面的鈕都不做事，只看樣子與按下去的回饋。
struct PixelSamplePage: View {
    var onClose: () -> Void

    @Environment(\.colorScheme) private var system
    @State private var flipped = false

    /// 這一頁現在畫深色嗎：照系統的外觀，按過開關就反過來
    private var isDark: Bool {
        (system == .dark) != flipped
    }

    var body: some View {
        VStack(spacing: .zero) {
            ScrollView {
                VStack(alignment: .leading, spacing: Tokens.Layout.section) {
                    head
                    PixelSampleFrames()
                    PixelSampleButtons()
                    PixelSampleSmalls()
                    PixelSampleStrip()
                    PixelSampleDigits()
                    PixelSampleBlock(title: WordsPixelSample.decks) {
                        PixelSampleFocusDeck()
                    }
                    PixelSampleLive()
                    // 截圖走查看鎖定畫面那張卡時不畫小工具：那張卡才在最下面
                    if !LaunchOptions.opensLiveSample {
                        PixelSampleWidgets()
                    }
                }
                .padding(.horizontal, Tokens.Layout.screenMargin)
                .padding(.vertical, Tokens.Layout.section)
                // 按鈕在捲動區裡：手指一碰就要沉下去，不等 0.15 秒
                .background(PromptTouches())
            }
            .scrollIndicators(.hidden)
            // 截圖走查看小工具、鎖定畫面的卡片那兩區：在最下面，一打開就停在底
            .defaultScrollAnchor(Self.opensAtEnd ? .bottom : .top)
            PixelSampleIdleDeck()
        }
        .pixelSheet()
        .environment(\.colorScheme, isDark ? .dark : .light)
    }

    /// 截圖走查要看最下面那一區
    static var opensAtEnd: Bool {
        LaunchOptions.opensWidgetSample || LaunchOptions.opensLiveSample
    }

    private var head: some View {
        HStack(spacing: Tokens.Layout.item) {
            Text(WordsPixelSample.title)
                .font(Tokens.Fonts.section.weight(.heavy))
                .foregroundStyle(Tokens.Pixel.ink)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(WordsPixelSample.dark)
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .accessibilityHidden(true)
            PixelToggle(label: WordsPixelSample.dark, isOn: isDark) { _ in
                flipped.toggle()
            }
            Button(Words.close, action: onClose).buttonStyle(PixelTextStyle())
        }
    }
}

/// 樣本頁的一區：小標題，下面是那一類的樣子。
struct PixelSampleBlock<Content: View>: View {
    var title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.group) {
            Text(title)
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(Tokens.Pixel.inkSub)
                .accessibilityAddTraits(.isHeader)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// 待機時的土層：背景音、開始、標籤三顆，貼在這一頁最下面（位置跟首頁一樣）。
struct PixelSampleIdleDeck: View {
    var body: some View {
        SoilDeck {
            square {
                Text(WordsPixelSample.sound)
            }
            Button {} label: {
                Text(WordsPixelSample.start)
                    .frame(maxWidth: .infinity, minHeight: Tokens.Pixel.deckButton)
            }
            .buttonStyle(PixelButtonStyle())
            square {
                VStack(spacing: Tokens.Layout.tight) {
                    PixelSwatch(
                        color: Tokens.Tomato.fill(.red),
                        size: Tokens.Pixel.swatchBig,
                        edge: Tokens.Pixel.unit
                    )
                    Text(WordsPixelSample.tag)
                }
            }
        }
    }

    /// 旁邊那兩顆正方形的小鈕
    private func square(@ViewBuilder _ label: () -> some View) -> some View {
        let inside = label()
        return Button {} label: {
            inside
                .font(Tokens.Fonts.tab.weight(.bold))
                .frame(width: Tokens.Pixel.deckButton, height: Tokens.Pixel.deckButton)
        }
        .buttonStyle(PixelButtonStyle(look: .deck))
    }
}

/// 專注中的土層：三顆一樣寬，「結束」是紅字。
struct PixelSampleFocusDeck: View {
    var body: some View {
        SoilDeck {
            wide(WordsPixelSample.sound, ink: Tokens.Pixel.ink)
            wide(WordsPixelSample.jot, ink: Tokens.Pixel.ink)
            wide(WordsPixelSample.stop, ink: Tokens.Pixel.danger)
        }
    }

    private func wide(_ text: String, ink: Color) -> some View {
        Button {} label: {
            Text(text)
                .font(Tokens.Pixel.fontMid)
                .foregroundStyle(ink)
                .frame(maxWidth: .infinity, minHeight: Tokens.Pixel.deckButton)
        }
        .buttonStyle(PixelButtonStyle(look: .deck))
    }
}
