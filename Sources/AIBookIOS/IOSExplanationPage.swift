import SwiftUI

/// 讲解页。没有讲解时只留两枚按钮；有了之后上半是正文，下半是追问。
struct IOSExplanationPage: View {
    @ObservedObject var document: IOSDocument
    @ObservedObject var shell: IOSShellModel
    @ObservedObject var settings: IOSModelSettings
    @ObservedObject var localization: IOSLocalizationSettings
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
            if !inSplitColumn {
                IOSPageHeading(titleKey: "target.explanation")
            }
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
                explanationTargetRow
                    .padding(.horizontal, IOSLayout.bodyHorizontalPadding(isSplitColumn: inSplitColumn))
                    .padding(.top, IOSLayout.bodyTextTopPadding)
                IOSAssistantContentToolbar(
                    inSplitColumn: inSplitColumn,
                    languageIDs: document.explanationLanguageIDs,
                    activeLanguageID: Binding(
                        get: { document.activeLanguageID },
                        set: { document.selectLanguage($0) }
                    ),
                    comparing: $comparing,
                    compareTitleKey: "explanation.tableCompare"
                )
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

    private var explanationTargetRow: some View {
        IOSBookLanguageTargetSummaryRow(
            kind: .explanation,
            settings: settings,
            localization: localization
        )
    }

    /// 空状态。模型没配好时按钮改去设置，不先发一次失败请求。
    private var empty: some View {
        VStack(spacing: 12) {
            explanationTargetRow
                .padding(.horizontal, IOSLayout.emptyStateHorizontalPadding)
                .padding(.bottom, 4)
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
            } else if document.selection.isEmpty {
                Text(BookL10n.string("welcome.hint2"))
                    .font(.footnote)
                    .foregroundStyle(IOSPaper.inkMuted)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, IOSLayout.emptyStateHorizontalPadding)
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
