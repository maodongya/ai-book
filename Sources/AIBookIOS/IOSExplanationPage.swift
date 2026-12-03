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
                if document.explanationComparing, document.explanationAlignment?.isStale == true {
                    Text(BookL10n.string("vm.align.stale"))
                        .font(.footnote)
                        .foregroundStyle(IOSPaper.inkMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, IOSLayout.bodyHorizontalPadding(isSplitColumn: inSplitColumn))
                }
                if document.explanationComparing {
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

    /// 空状态：并排栏保留快捷条；整屏用手机顶栏 ⋯ 菜单，省垂直空间。
    private var empty: some View {
        Group {
            if inSplitColumn {
                VStack(spacing: 12) {
                    IOSAssistantEmptyActions(inSplitColumn: inSplitColumn) {
                        IOSAssistantEmptyActionButton(
                            titleKey: "action.explainSelection",
                            disabled: settings.isReady && document.selection.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ) {
                            openOrExplain(selectionOnly: true)
                        }
                        IOSAssistantEmptyActionButton(
                            titleKey: "action.explainFull",
                            disabled: settings.isReady && !document.hasSource
                        ) {
                            openOrExplain(selectionOnly: false)
                        }
                        if service.running {
                            IOSAssistantEmptyActionButton(titleKey: "action.stop") {
                                service.cancel()
                            }
                        }
                    }
                    if !settings.isReady {
                        Text(BookL10n.string("help.configureBookLLM"))
                            .font(.footnote)
                            .foregroundStyle(IOSPaper.inkMuted)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, IOSLayout.emptyStateHorizontalPadding)
                    }
                }
            } else {
                IOSAssistantOverflowEmptyHint(
                    settingsReady: settings.isReady,
                    serviceStatus: service.status,
                    selectionHint: document.selection.isEmpty ? BookL10n.string("welcome.hint2") : nil
                )
            }
        }
    }

    /// 追问输入。这一版只留下输入条，发送仍等模型接到 iOS。
    private var followUpBar: some View {
        HStack(spacing: 10) {
            TextField(BookL10n.string("placeholder.translation"), text: $followUp)
                .textFieldStyle(.roundedBorder)
            Button(BookL10n.string("action.send")) {
                service.explain(document: document, settings: settings, selectionOnly: false, followUp: followUp)
                followUp = ""
            }
            .iosProminentButtonStyle()
            .disabled(followUp.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !settings.isReady || service.running)
        }
        .padding(.horizontal, IOSLayout.chromeHorizontalPadding)
        .padding(.vertical, IOSLayout.chromeVerticalPadding)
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
