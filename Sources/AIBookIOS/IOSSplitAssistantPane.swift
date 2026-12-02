import SwiftUI

/// iPad 宽屏右半：讲解与翻译分段切换，左半原文不动。
struct IOSSplitAssistantPane<Translation: View, Explanation: View>: View {
    @ObservedObject var shell: IOSShellModel
    /// 右全屏顶栏：恢复双栏 + 全屏钮，对齐 Mac `learningPaneFullscreenHeader`。
    var showsFocusChrome = false
    let translation: () -> Translation
    let explanation: () -> Explanation

    var body: some View {
        VStack(spacing: 0) {
            if showsFocusChrome {
                assistantFocusChrome
            } else {
                splitPaneHeader
            }
            Group {
                if shell.page == .translation {
                    translation()
                } else {
                    explanation()
                }
            }
        }
    }

    /// 并排顶行：讲解/翻译分段 + 右全屏，避免子页再叠一层大标题。
    private var splitPaneHeader: some View {
        HStack(alignment: .center, spacing: 12) {
            Picker("", selection: Binding(
                get: { shell.page == .translation ? IOSPage.translation : IOSPage.explanation },
                set: { shell.select($0) }
            )) {
                Text(BookL10n.string("target.explanation")).tag(IOSPage.explanation)
                Text(BookL10n.string("target.translation")).tag(IOSPage.translation)
            }
            .pickerStyle(.segmented)
            .iosSegmentedControlTint()
            IOSLearningPaneFocusButton(shell: shell, side: .trailing)
        }
        .padding(.horizontal, IOSLayout.chromeHorizontalPadding)
        .padding(.top, IOSLayout.pageTitleTopPadding)
        .padding(.bottom, IOSLayout.statusBannerTopPadding)
        .background(IOSPaper.panel.opacity(0.35))
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(IOSPaper.panelBorder.opacity(0.65))
                .frame(height: 1)
        }
    }

    private var assistantFocusChrome: some View {
        HStack(spacing: 10) {
            Button(BookL10n.string("layout.spread")) {
                shell.setLearningPaneFocus(.both)
            }
            .buttonStyle(.bordered)
            .tint(IOSPaper.buttonFill)
            Spacer(minLength: 8)
            IOSLearningPaneFocusButton(shell: shell, side: .trailing)
        }
        .padding(.horizontal, IOSLayout.chromeHorizontalPadding)
        .padding(.top, IOSLayout.pageTitleTopPadding)
        .padding(.bottom, 4)
    }
}