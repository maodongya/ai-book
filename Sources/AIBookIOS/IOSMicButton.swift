import SwiftUI

/// 按住麦克风说口令。命令栏形态不拉高顶栏，听写提示走整行文案。
enum IOSMicPresentation {
    case commandBar
    case readingChrome
}

struct IOSMicButton: View {
    @ObservedObject var voice: IOSVoiceController
    var presentation: IOSMicPresentation = .readingChrome

    var body: some View {
        switch presentation {
        case .commandBar:
            micIcon
        case .readingChrome:
            VStack(alignment: .trailing, spacing: 4) {
                readingChromeMic
                if voice.holding || !voice.heard.isEmpty {
                    Text(voice.holding ? BookL10n.string("operation.listening") : voice.heard)
                        .font(.caption)
                        .foregroundStyle(IOSPaper.ink)
                        .lineLimit(2)
                }
            }
        }
    }

    private var micIcon: some View {
        Image(systemName: voice.holding ? "mic.fill" : "mic")
            .font(.title3)
            .foregroundStyle(IOSPaper.ink)
            .frame(width: IOSLayout.topChromeHitSize, height: IOSLayout.topChromeHitSize)
            .contentShape(Rectangle())
            .gesture(holdToTalkGesture)
            .accessibilityLabel(BookL10n.string("operation.mic.help"))
    }

    /// 阅读顶栏：与 `IOSQuickActionButton` 同系 bordered 胶囊。
    private var readingChromeMic: some View {
        Button(action: {}) {
            Image(systemName: voice.holding ? "mic.fill" : "mic")
                .font(.subheadline)
                .foregroundStyle(IOSPaper.ink)
                .frame(minWidth: 44, minHeight: 20)
        }
        .buttonStyle(.bordered)
        .tint(IOSPaper.ink)
        .simultaneousGesture(holdToTalkGesture)
        .accessibilityLabel(BookL10n.string("operation.mic.help"))
    }

    private var holdToTalkGesture: some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { _ in
                if !voice.holding { voice.beginHold() }
            }
            .onEnded { _ in voice.endHold() }
    }
}