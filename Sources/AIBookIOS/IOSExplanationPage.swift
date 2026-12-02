import SwiftUI

/// 讲解页。没有讲解时只留两枚按钮；有了之后上半是正文，下半是追问。
struct IOSExplanationPage: View {
    @ObservedObject var document: IOSDocument
    @ObservedObject var shell: IOSShellModel
    @ObservedObject var settings: IOSModelSettings
    @ObservedObject var service: IOSReadingService
    @ObservedObject var speaker: IOSSpeaker
    @ObservedObject private var styleManager = BookStyleManager.shared
    var showsPageMenu = false
    var inSplitColumn = false
    @State private var followUp = ""
    @State private var comparing = false

    private var compareData: (pairs: [(source: String, other: String)], usesAlignment: Bool) {
        IOSParagraphPairs.pairs(
            source: document.source,
            other: document.explanation,
            alignment: document.explanationAlignment
        )
    }

    var body: some View {
        let _ = styleManager.revision
        let typography = styleManager.tokens.typography
        VStack(spacing: 0) {
            IOSPageHeading(
                titleKey: "target.explanation",
                shell: inSplitColumn ? shell : nil,
                splitFocusSide: inSplitColumn ? .trailing : nil
            )
            if !service.status.isEmpty {
                Text(service.status) // 正在讲解或失败原因
                    .font(.footnote)
                    .foregroundStyle(IOSPaper.inkMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, IOSLayout.bodyHorizontalPadding(isSplitColumn: inSplitColumn))
                    .padding(.top, IOSLayout.statusBannerTopPadding)
            }
            if document.explanation.isEmpty {
                empty // 还没生成，不显示语言分段
            } else {
                languageBar(document.explanationLanguageIDs)
                compareButton("explanation.tableCompare") // 对照留在页顶，不占页底
                if comparing, document.explanationAlignment?.isStale == true {
                    Text(BookL10n.string("vm.align.stale"))
                        .font(.footnote)
                        .foregroundStyle(IOSPaper.inkMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, IOSLayout.bodyHorizontalPadding(isSplitColumn: inSplitColumn))
                }
                if comparing {
                    IOSCompareList(
                        pairs: compareData.pairs,
                        highlightedPairIndex: IOSParagraphPairs.highlightedPairIndex(
                            pairs: compareData.pairs,
                            source: document.source,
                            selection: document.selection,
                            characterAnchor: document.readingCharacterAnchor,
                            alignment: document.explanationAlignment
                        ),
                        otherColumnTitleKey: "target.explanation",
                        editableOther: true,
                        onSelectSource: { index in
                            document.selectSourcePair(at: index, in: compareData.pairs)
                            shell.select(.source)
                        },
                        onEditOther: { index, text in
                            document.updateCompanionPair(
                                at: index,
                                pairs: compareData.pairs,
                                newOther: text,
                                explanation: true
                            )
                        }
                    )
                } else {
                    IOSBodyScrollReader(
                        text: document.explanation,
                        typography: typography,
                        ink: IOSPaper.uiInk
                    )
                    .padding(.horizontal, IOSLayout.bodyHorizontalPadding(isSplitColumn: inSplitColumn))
                    .padding(.vertical, IOSLayout.bodyTextTopPadding)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(IOSPaper.page)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !document.explanation.isEmpty {
                followUpBar
                    .background(IOSPaper.panel)
                    .iosPanelChrome(edge: .top)
                    .iosKeyboardAdaptivePadding()
            }
        }
    }

    /// 已生成的语言。只有一种时不占地方。
    private func languageBar(_ ids: [String]) -> some View {
        Group {
            if ids.count > 1 {
                Picker("", selection: Binding(
                    get: { document.activeLanguageID },
                    set: { document.selectLanguage($0) } // 切换只改显示
                )) {
                    ForEach(ids, id: \.self) { id in
                        Text(IOSLanguageLabels.displayName(for: id)).tag(id)
                    }
                }
                .pickerStyle(.segmented)
                .iosSegmentedControlTint()
                .padding(.horizontal, IOSLayout.bodyHorizontalPadding(isSplitColumn: inSplitColumn))
                .padding(.top, IOSLayout.statusBannerTopPadding)
            }
        }
    }

    /// 对照开关。放在正文上方，页底只留追问输入。
    private func compareButton(_ key: String) -> some View {
        Button {
            comparing.toggle() // 上下叠放，不左右分栏
        } label: {
            Label(BookL10n.string(key), systemImage: comparing ? "rectangle.split.2x1.fill" : "rectangle.split.2x1")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(IOSPaper.buttonBorderedLabel)
        }
        .iosInkBorderedButtonStyle()
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, IOSLayout.bodyHorizontalPadding(isSplitColumn: inSplitColumn))
        .padding(.top, IOSLayout.statusBannerTopPadding)
    }

    /// 空状态。模型没配好时按钮改去设置，不先发一次失败请求。
    private var empty: some View {
        VStack(spacing: 16) {
            Spacer()
            IOSQuickActionButton.emptyState(
                titleKey: "action.explainSelection",
                disabled: settings.isReady && document.selection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ) {
                openOrExplain(selectionOnly: true) // 没有选区时按钮不可用
            }
            IOSQuickActionButton.emptyState(
                titleKey: "action.explainFull",
                disabled: settings.isReady && !document.hasSource
            ) {
                openOrExplain(selectionOnly: false)
            }
            if service.running {
                IOSQuickActionButton.emptyState(titleKey: "action.stop") {
                    service.cancel() // 这一轮不再写回
                }
            }
            if !settings.isReady {
                Text(BookL10n.string("help.configureBookLLM")) // 先去设置，不发请求
                    .font(.footnote)
                    .foregroundStyle(IOSPaper.inkMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, IOSLayout.emptyStateHorizontalPadding)
            } else if document.selection.isEmpty {
                Text(BookL10n.string("welcome.hint2")) // 先回原文选中
                    .font(.footnote)
                    .foregroundStyle(IOSPaper.inkMuted)
                    .padding(.horizontal, IOSLayout.emptyStateHorizontalPadding)
            }
            Spacer()
        }
        .padding(.horizontal, IOSLayout.emptyStateHorizontalPadding)
    }

    /// 追问输入。这一版只留下输入条，发送仍等模型接到 iOS。
    private var followUpBar: some View {
        HStack {
            TextField(BookL10n.string("placeholder.translation"), text: $followUp)
                .textFieldStyle(.roundedBorder)
            Button(BookL10n.string("action.send")) {
                service.explain(document: document, settings: settings, selectionOnly: false, followUp: followUp)
                followUp = "" // 发出去就清掉输入
            }
            .foregroundStyle(IOSPaper.buttonBorderedLabel)
            .iosInkBorderedButtonStyle()
            .disabled(followUp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !settings.isReady || service.running)
        }
        .padding(IOSLayout.chromeVerticalPadding)
    }

    /// 模型未就绪就去设置；就绪时按选区或全文请求讲解。
    private func openOrExplain(selectionOnly: Bool) {
        if !settings.isReady {
            shell.select(.settings) // 设计要求先打开模型设置
            return
        }
        service.explain(document: document, settings: settings, selectionOnly: selectionOnly)
    }
}
