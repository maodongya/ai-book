import XCTest
@testable import AIBookIOS

/// 气泡先向右、再向下，窄屏不并排，阅读页收起气泡。
final class IOSShellTests: XCTestCase {
    /// 菜单顺序是原文、翻译、讲解、设置。
    func testBubbleOrderMatchesTheDesign() {
        XCTAssertEqual(IOSPage.bubbleOrder, [.source, .translation, .explanation, .settings])
    }

    /// 底栏顺序是原文、讲解、翻译、阅读。
    func testTabBarOrderMatchesTheDesign() {
        XCTAssertEqual(IOSPage.tabBarOrder, [.source, .explanation, .translation, .reading])
    }

    /// 有对齐块时优先按块配对。
    func testParagraphPairsPreferAlignmentBlocks() {
        let block = TranslationBlock(
            sourceRange: NSRange(location: 0, length: 2),
            sourceText: "床前明月光",
            translationText: "Moon",
            level: .paragraph,
            order: 0
        )
        let alignment = TranslationAlignment(
            mode: .paragraph,
            blocks: [block],
            sourceContentHash: "x",
            createdAt: Date(),
            isStale: false
        )
        let result = IOSParagraphPairs.pairs(source: "床前明月光", other: "Moon", alignment: alignment)
        XCTAssertTrue(result.usesAlignment)
        XCTAssertEqual(result.pairs.count, 1)
        XCTAssertEqual(result.pairs[0].other, "Moon")
    }

    /// iPhone 横屏宽度不并排，iPad 横屏才并排。
    func testPhoneWidthStaysSinglePage() {
        XCTAssertFalse(IOSLayout.usesSideBySide(width: 932))
        XCTAssertTrue(IOSLayout.usesSideBySide(width: 1180))
    }

    /// 讲解与翻译之间切换时保留右全屏；回原文或设置则恢复双栏。
    @MainActor
    func testLearningPaneFocusSurvivesAssistantTabSwitch() {
        let shell = IOSShellModel()
        shell.setLearningPaneFocus(.trailing)
        shell.select(.translation)
        XCTAssertEqual(shell.learningPaneFocus, .trailing)
        shell.select(.explanation)
        XCTAssertEqual(shell.learningPaneFocus, .trailing)
        shell.select(.source)
        XCTAssertEqual(shell.learningPaneFocus, .both)
        shell.setLearningPaneFocus(.trailing)
        shell.select(.settings)
        XCTAssertEqual(shell.learningPaneFocus, .both)
    }

    /// 进入阅读后气泡消失，返回时回到原来的页。
    @MainActor
    func testReadingHidesTheBubbleAndReturnsToThePreviousPage() {
        let shell = IOSShellModel()
        shell.select(.explanation)
        shell.enterReading()
        XCTAssertEqual(shell.page, .reading)
        XCTAssertFalse(shell.showsBubble)
        shell.exitReading()
        XCTAssertEqual(shell.page, .explanation)
        XCTAssertTrue(shell.showsBubble)
    }

    /// 松手没过三分之一就留在本页。
    func testTurnRequiresAboutOneThirdOfThePage() {
        XCTAssertEqual(IOSReadingTurn.pageDelta(translation: -100, pageWidth: 390), 0)
        XCTAssertEqual(IOSReadingTurn.pageDelta(translation: -140, pageWidth: 390), 1)
        XCTAssertEqual(IOSReadingTurn.pageDelta(translation: 140, pageWidth: 390), -1)
    }

    /// 短于一页的正文仍然有一页。
    func testShortTextIsOneReadingPage() {
        XCTAssertEqual(IOSReadingPages.slices(of: "abc", pageSize: 10), ["abc"])
        XCTAssertEqual(IOSReadingPages.slices(of: "", pageSize: 10), [""])
    }

    /// 讲解提示里必须带上要讲的原文。
    func testExplainPromptCarriesTheSource() {
        let prompt = IOSReadingPrompt.explain(source: "床前明月光", target: .zhHans, followUp: nil)
        XCTAssertTrue(prompt.user.contains("床前明月光"))
        XCTAssertTrue(prompt.system.contains("zh-Hans"))
    }

    /// 聊天补全能从 choices 里取出助手正文。
    func testAssistantTextReadsTheFirstChoice() throws {
        let json = #"{"choices":[{"message":{"content":"  明月 "}}]}"#.data(using: .utf8)!
        XCTAssertEqual(try IOSChatClient.assistantText(from: json), "明月")
    }

    func testSanitizedKeyStripsBearerPrefix() {
        XCTAssertEqual(
            LLMProfileStore.sanitizedKey("Bearer sk-test"),
            "sk-test"
        )
    }

    func testAPIErrorPayloadDetected() {
        let body = #"{"error":{"message":"Authentication Fails","type":"authentication_error"}}"#
        XCTAssertTrue(IOSChatClient.isAPIErrorPayload(body))
        XCTAssertFalse(IOSChatClient.isAPIErrorPayload("床前明月光"))
    }

    @MainActor
    func testToggleTranslationTargetLanguageMatchesMacRules() {
        let prior = TranslationTargetLanguageStore.loadSelection(appLanguage: .zhHans)
        defer { TranslationTargetLanguageStore.saveSelection(prior) }
        TranslationTargetLanguageStore.saveSelection([.zhHans, .en])
        let settings = IOSModelSettings()
        settings.toggleTranslationTargetLanguage(.en, appLanguage: .zhHans)
        XCTAssertEqual(
            settings.translationTargetLanguages(appLanguage: .zhHans).map(\.rawValue),
            [TranslationTargetLanguage.zhHans.rawValue]
        )
        settings.toggleTranslationTargetLanguage(.en, appLanguage: .zhHans)
        XCTAssertTrue(settings.translationTargetLanguages(appLanguage: .zhHans).contains(.en))
    }

    /// 「全文讲解」在请求模型前就能对上本地口令。
    func testFullExplainPhraseMapsLocally() {
        let plan = OperationPhraseMatch.localPlan(for: "全文讲解", language: .zhHans)
        XCTAssertEqual(plan?.actions, [.explainFullText])
    }

    /// 行数不同时，多出来的一侧是空字符串，不错位到下一行。
    func testParagraphPairsKeepIndexWhenLengthsDiffer() {
        let pairs = IOSParagraphPairs.pairs(source: "甲\n乙", other: "A")
        XCTAssertEqual(pairs.count, 2)
        XCTAssertEqual(pairs[0].other, "A")
        XCTAssertEqual(pairs[1].source, "乙")
        XCTAssertEqual(pairs[1].other, "")
    }

    /// `.aibook` 写出去再读回来，原文和一种语言的译文都在。
    func testAIBookRoundTripKeepsSourceAndTranslation() throws {
        var bundle = AIBookBundle(title: "静夜思", source: "床前明月光", languages: [:])
        bundle.upsert(languageID: "zh-Hans", translationText: "Bright moon")
        let decoded = try AIBookBundle.decode(try bundle.encoded())
        XCTAssertEqual(decoded.source, "床前明月光")
        XCTAssertEqual(decoded.languages["zh-Hans"]?.translationText, "Bright moon")
    }

    /// 新建原文会清掉未保存的正文和讲解。
    @MainActor
    func testNewDocumentClearsTheOpenBook() {
        let document = IOSDocument()
        document.openText(name: "静夜思", text: "床前明月光")
        document.storeExplanation("注释")
        document.editSource("改过")
        document.newDocument()
        XCTAssertFalse(document.hasSource)
        XCTAssertEqual(document.explanation, "")
        XCTAssertFalse(document.dirty)
    }

    /// 名著补充只取标记之间的正文。
    func testSupplementBodyKeepsTheMarkedPassage() {
        let reply = "说明\n<<<名著补充>>>\n床前明月光\n<<<END>>>\n多余"
        XCTAssertEqual(IOSReadingPrompt.supplementBody(from: reply), "床前明月光")
    }

    func testAlignmentSyncPairsParagraphs() {
        let alignment = IOSAlignmentSync.alignParagraphs(source: "甲\n\n乙", companion: "A\n\nB")
        XCTAssertEqual(alignment?.blocks.count, 2)
        XCTAssertEqual(alignment?.blocks[0].translationText, "A")
    }

    func testReadingPreferencesSinglePage() {
        XCTAssertFalse(IOSReadingPreferences.showsDualSpread(containerSize: CGSize(width: 1200, height: 800)))
        XCTAssertEqual(IOSReadingPreferences.spreadLeftIndex(3), 3)
        XCTAssertEqual(IOSReadingPreferences.singlePageWidth(in: CGSize(width: 400, height: 800)), 400)
    }

    func testBodyHorizontalPaddingTokens() {
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertEqual(IOSLayout.bodyHorizontalPadding(for: CGSize(width: 834, height: 1194)), 28)
            XCTAssertEqual(IOSLayout.bodyHorizontalPadding(for: CGSize(width: 1194, height: 834)), 24)
            XCTAssertEqual(IOSLayout.bodyHorizontalPadding(isSplitColumn: true), 20)
        } else {
            XCTAssertEqual(IOSLayout.bodyHorizontalPadding(for: CGSize(width: 390, height: 844)), 24)
            XCTAssertEqual(IOSLayout.bodyHorizontalPadding(for: CGSize(width: 844, height: 390)), 24)
        }
    }

    func testPaginationContentSizeRespectsChrome() {
        let container = CGSize(width: 1200, height: 834)
        let immersive = IOSReadingMetrics.paginationContentSize(
            containerSize: container,
            safeAreaTop: 0,
            safeAreaBottom: 0,
            chromeVisible: false
        )
        let chrome = IOSReadingMetrics.paginationContentSize(
            containerSize: container,
            safeAreaTop: 0,
            safeAreaBottom: 0,
            chromeVisible: true
        )
        XCTAssertGreaterThan(immersive.width, 1100)
        XCTAssertLessThan(chrome.height, immersive.height)
    }

    func testChromeRepaginationDebounceMatchesSpec() {
        XCTAssertEqual(IOSReadingMetrics.chromeRepaginationDebounce, .milliseconds(300))
    }

    func testBottomTabTouchTargetsMeetIPadSpec() {
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertEqual(IOSLayout.bottomTabMinHeight, 48)
            XCTAssertEqual(IOSLayout.bottomTabTopPadding, 8)
            XCTAssertEqual(IOSLayout.bottomTabBottomPadding, 6)
        } else {
            XCTAssertEqual(IOSLayout.bottomTabMinHeight, 44)
        }
        XCTAssertEqual(IOSLayout.bottomTabSelectionIndicatorHeight, 2)
    }

    @MainActor
    func testButtonChromeUsesStyleTokens() {
        BookStyleManager.shared.selectPreset(.classicStudy)
        _ = IOSPaper.revision
        XCTAssertGreaterThan(IOSPaper.buttonFill.description.count, 0)
        XCTAssertGreaterThan(IOSPaper.buttonProminentText.description.count, 0)
    }

    func testPhoneLandscapeIconsOnlyTabBarIC1() {
        if UIDevice.current.userInterfaceIdiom == .phone {
            XCTAssertTrue(IOSLayout.phoneLandscapeIconsOnlyTabBar(verticalSizeClass: .compact))
            XCTAssertFalse(IOSLayout.phoneLandscapeIconsOnlyTabBar(verticalSizeClass: .regular))
        } else {
            XCTAssertFalse(IOSLayout.phoneLandscapeIconsOnlyTabBar(verticalSizeClass: .compact))
        }
    }

    func testPhoneReadingFontSizeFloorIB4() {
        XCTAssertEqual(IOSLayout.phoneReadingFontSizeFloor, 16)
        if UIDevice.current.userInterfaceIdiom == .phone {
            XCTAssertEqual(IOSLayout.effectiveReadingFontSize(14), 16)
            XCTAssertEqual(IOSLayout.effectiveReadingFontSize(18), 18)
        } else {
            XCTAssertEqual(IOSLayout.effectiveReadingFontSize(14), 14)
        }
    }

    func testBookParagraphSpacingMatchesIA2() {
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertEqual(IOSLayout.bookParagraphSpacing, 14)
        } else {
            XCTAssertEqual(IOSLayout.bookParagraphSpacing, 15)
        }
        XCTAssertEqual(IOSBookPaginator.paragraphSpacing, IOSLayout.bookParagraphSpacing)
    }

    func testRecentLibraryRespectsMaxEntries() {
        XCTAssertEqual(IOSRecentLibrary.maxEntries, 12)
        let folder = FileManager.default.temporaryDirectory
        for index in 0 ..< 15 {
            let file = folder.appendingPathComponent("recent-\(index).txt")
            try? "x".write(to: file, atomically: true, encoding: .utf8)
            IOSRecentLibrary.recordOpenedBook(at: file)
        }
        XCTAssertLessThanOrEqual(IOSRecentLibrary.resolvedURLs().count, IOSRecentLibrary.maxEntries)
    }

    func testLibrarySidebarEnabledOnPadOnly() {
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertTrue(IOSLayout.usesLibrarySidebar)
        } else {
            XCTAssertFalse(IOSLayout.usesLibrarySidebar)
        }
    }

    func testSplitSourceFractionClampsToC1Range() {
        XCTAssertEqual(IOSLayout.splitSourceFractionDefault, 0.5, accuracy: 0.001)
        XCTAssertEqual(IOSLayout.clampedSplitSourceFraction(0.3), 0.45, accuracy: 0.001)
        XCTAssertEqual(IOSLayout.clampedSplitSourceFraction(0.6), 0.55, accuracy: 0.001)
        XCTAssertEqual(IOSLayout.clampedSplitSourceFraction(0.48), 0.48, accuracy: 0.001)
    }

    func testStyleSettingsLayoutTokensMatchB4() {
        XCTAssertEqual(IOSLayout.stylePresetGridColumnCount, 2)
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertEqual(IOSLayout.typographyPreviewHeight, 168, accuracy: 0.5)
        } else {
            XCTAssertEqual(IOSLayout.typographyPreviewHeight, 132, accuracy: 0.5)
        }
    }

    func testPadDarkInkExtraBrightnessMatchesP2() {
        XCTAssertEqual(IOSLayout.inkBrightnessDeltaDark, 0.06, accuracy: 0.001)
        XCTAssertEqual(IOSLayout.padDarkInkExtraBrightness, 0.04, accuracy: 0.001)
    }

    func testSplitGutterAndPanelBorderOpacityMatchB2() {
        XCTAssertEqual(IOSLayout.splitGutterWidth, 1)
        XCTAssertEqual(IOSLayout.splitGutterInkMutedOpacity, 0.27, accuracy: 0.001)
        if UIDevice.current.userInterfaceIdiom == .pad {
            XCTAssertEqual(IOSLayout.panelBorderOpacityLight, 0.64, accuracy: 0.001)
            XCTAssertEqual(IOSLayout.panelBorderOpacityDark, 0.48, accuracy: 0.001)
        } else {
            XCTAssertEqual(IOSLayout.panelBorderOpacityLight, 0.72, accuracy: 0.001)
            XCTAssertEqual(IOSLayout.panelBorderOpacityDark, 0.55, accuracy: 0.001)
        }
    }

    func testStreamSSEParsesContentDelta() {
        let line = #"data: {"choices":[{"delta":{"content":"月"}}]}"#
        XCTAssertEqual(IOSChatClient.streamTextPiece(fromSSELine: line), "月")
    }

    func testHighlightFollowsReadingAnchor() {
        let source = "第一段\n\n第二段"
        let pairs = IOSParagraphPairs.pairs(source: source, other: "A\n\nB")
        XCTAssertEqual(
            IOSParagraphPairs.highlightedPairIndex(
                pairs: pairs,
                source: source,
                selection: "",
                characterAnchor: 1
            ),
            0
        )
        XCTAssertEqual(
            IOSParagraphPairs.highlightedPairIndex(
                pairs: pairs,
                source: source,
                selection: "",
                characterAnchor: 5
            ),
            1
        )
    }
}
