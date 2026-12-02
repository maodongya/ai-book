import SwiftUI

/// 与 Mac `LearningPaneFocus` 一致：双栏、仅原文、仅助手（讲解/翻译）。
enum IOSLearningPaneFocus: String, Equatable {
    case both
    case leading
    case trailing
}

enum IOSLearningPaneSide {
    case leading
    case trailing
}

/// 页标题旁的「只看这边 / 恢复双栏」，对齐 Mac 圆钮图标。
struct IOSLearningPaneFocusButton: View {
    @ObservedObject var shell: IOSShellModel
    let side: IOSLearningPaneSide

    private var isFocused: Bool {
        switch side {
        case .leading: return shell.learningPaneFocus == .leading
        case .trailing: return shell.learningPaneFocus == .trailing
        }
    }

    var body: some View {
        Button {
            shell.toggleLearningPaneFocus(for: side)
        } label: {
            Image(systemName: isFocused ? "rectangle.split.2x1" : "arrow.up.left.and.arrow.down.right")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(IOSPaper.inkMuted)
                .frame(width: IOSLayout.topChromeHitSize, height: IOSLayout.topChromeHitSize)
                .background(Circle().fill(IOSPaper.panel.opacity(0.85)))
                .overlay(Circle().strokeBorder(IOSPaper.panelBorder, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            isFocused
                ? BookL10n.string("help.restoreSpreadFromFocus")
                : side == .leading
                    ? BookL10n.string("help.leftFullscreen")
                    : BookL10n.string("help.rightFullscreen")
        )
    }
}