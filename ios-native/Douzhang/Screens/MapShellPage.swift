import SwiftUI

/// 地圖空殼（12-31）：開放地圖動工前上真機量拖動用的一頁。只有開發版與 TestFlight 版進得來，
/// 不讀部落、不存檔。先是首頁那種下半頁的窗，右下放大變整頁。
struct MapShellPage: View {
    var onClose: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var desk = MapShellDesk()
    @State private var load = LaunchOptions.mapShell?.load ?? .full
    @State private var isWide = LaunchOptions.mapShell?.isWide ?? false

    var body: some View {
        GeometryReader { room in
            VStack(spacing: .zero) {
                if !isWide {
                    sky.frame(height: room.size.height * (1 - Tokens.MapShell.windowShare))
                }
                MapShellView(
                    desk: desk,
                    load: load,
                    opensFar: LaunchOptions.mapShell?.isFar ?? false
                )
                .accessibilityLabel(WordsMapShell.mapLabel)
            }
        }
        .ignoresSafeArea()
        .overlay(alignment: .top) { top }
        .overlay(alignment: .bottomTrailing) { corner }
    }

    private var sky: some View {
        Tokens.MapShell.sky.color
            .overlay {
                PixelDigits(text: WordsMapShell.clock, cell: Tokens.Pixel.digitBig)
            }
    }

    // MARK: 上面：關閉、兩種量、量到的數字

    private var top: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.item) {
            HStack(spacing: Tokens.Layout.item) {
                key(Words.close, action: onClose)
                Spacer(minLength: .zero)
                key(load == .full ? WordsMapShell.full : WordsMapShell.usual) {
                    load = load == .full ? .usual : .full
                    desk.forget()
                }
            }
            readings
        }
        .padding(.horizontal, Tokens.Layout.screenMargin)
    }

    private var readings: some View {
        VStack(alignment: .leading, spacing: Tokens.Layout.tight) {
            Text(desk.latest.map(WordsMapShell.reading) ?? WordsMapShell.hint)
            if let worst = desk.worst {
                Text(WordsMapShell.worst(worst))
            }
            if let tenths = desk.paintTenths {
                Text(WordsMapShell.painted(tenths))
            }
        }
        .font(Tokens.Fonts.caption)
        .foregroundStyle(Tokens.Pixel.ink)
        .padding(Tokens.Layout.item)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Tokens.Pixel.parchHi)
        // 蓋在地圖上，但不擋手指
        .allowsHitTesting(false)
    }

    // MARK: 右下：放大、縮小、回家、整頁

    private var corner: some View {
        VStack(alignment: .trailing, spacing: Tokens.Layout.item) {
            if isWide {
                mark("plus", WordsMapShell.zoomIn) { desk.zoom(up: true, animated: !reduceMotion) }
                mark("minus", WordsMapShell.zoomOut) {
                    desk.zoom(up: false, animated: !reduceMotion)
                }
                mark("house.fill", WordsMapShell.home) { desk.goHome(animated: !reduceMotion) }
            }
            key(isWide ? WordsMapShell.window : WordsMapShell.wide) {
                // 回首頁的窗一律回到家
                if isWide {
                    desk.goHome(animated: false)
                }
                isWide.toggle()
            }
        }
        .padding(Tokens.Layout.screenMargin)
    }

    private func key(_ text: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).padding(.horizontal, Tokens.Layout.group)
        }
        .buttonStyle(PixelButtonStyle(look: .deck, size: .mid))
    }

    private func mark(
        _ symbol: String,
        _ label: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol).frame(width: Tokens.MapShell.button)
        }
        .buttonStyle(PixelButtonStyle(look: .deck, size: .mid))
        .accessibilityLabel(label)
    }
}
