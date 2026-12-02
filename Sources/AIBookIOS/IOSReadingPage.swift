import SwiftUI

/// 沉浸阅读。点左右或滑动翻页，没有讲解和翻译。
struct IOSReadingPage: View {
    @ObservedObject var document: IOSDocument
    @ObservedObject var shell: IOSShellModel
    @ObservedObject var voice: IOSVoiceController
    @ObservedObject private var styleManager = BookStyleManager.shared // 阅读页跟 Mac 阅读字号
    @State private var drag: CGFloat = 0
    @State private var chromeVisible = true
    /// 分页用顶栏占高；与 `chromeVisible` 错开，防抖重算页数。
    @State private var paginationChromeVisible = true
    @State private var chromeHideTask: Task<Void, Never>?
    @State private var chromeRepaginationTask: Task<Void, Never>?
    @State private var keyboardLayoutSize: CGSize = .zero
    @State private var keyboardSafeTop: CGFloat = 0
    @State private var keyboardSafeBottom: CGFloat = 0
    @State private var layoutPages: [IOSBookPaginator.Page] = [
        IOSBookPaginator.Page(text: "", range: NSRange(location: 0, length: 0)),
    ]
    @State private var paginationCacheKey: IOSReadingMetrics.PaginationCacheKey?
    @State private var geometryPaginationTask: Task<Void, Never>?

    var body: some View {
        let _ = styleManager.revision // 切预设时阅读页墨色与字体一起变
        GeometryReader { geo in
            let count = max(layoutPages.count, 1)
            let index = resolvedIndex(in: layoutPages)
            ZStack {
                IOSPaper.page.ignoresSafeArea()
                if chromeVisible {
                    VStack(spacing: 0) {
                        topBar() // 独占顶行，正文从其下开始
                        pageLayer(
                            layoutPages: layoutPages,
                            index: index,
                            geo: geo,
                            pageCount: count
                        )
                        footerLabel(index: index, count: count)
                            .padding(.bottom, 12)
                    }
                    .transition(.opacity)
                } else {
                    pageLayer(
                        layoutPages: layoutPages,
                        index: index,
                        geo: geo,
                        pageCount: count
                    )
                }
            }
            .onAppear {
                keyboardLayoutSize = geo.size
                keyboardSafeTop = geo.safeAreaInsets.top
                keyboardSafeBottom = geo.safeAreaInsets.bottom
                refreshLayoutPages(in: geo, chromeVisible: paginationChromeVisible, force: true)
                scheduleChromeHide()
            }
            .onChange(of: document.source) { _, _ in
                refreshLayoutPages(in: geo, chromeVisible: paginationChromeVisible, force: true)
            }
            .onChange(of: styleManager.revision) { _, _ in
                refreshLayoutPages(in: geo, chromeVisible: paginationChromeVisible, force: true)
            }
            .onChange(of: geo.size) { _, size in
                keyboardLayoutSize = size
                keyboardSafeTop = geo.safeAreaInsets.top
                keyboardSafeBottom = geo.safeAreaInsets.bottom
                scheduleGeometryPaginationRefresh(in: geo, chromeVisible: paginationChromeVisible)
            }
            .onChange(of: chromeVisible) { _, visible in
                schedulePaginationForChrome(visible, in: geo)
            }
            .onChange(of: paginationChromeVisible) { _, _ in
                refreshLayoutPages(in: geo, chromeVisible: paginationChromeVisible, force: true)
            }
            .focusable()
            .onKeyPress(.leftArrow) {
                turnPage(by: -1)
                return .handled
            }
            .onKeyPress(.rightArrow) {
                turnPage(by: 1)
                return .handled
            }
            .onKeyPress(.escape) {
                shell.exitReading()
                return .handled
            }
        }
    }

    @ViewBuilder
    private func pageLayer(
        layoutPages: [IOSBookPaginator.Page],
        index: Int,
        geo: GeometryProxy,
        pageCount: Int
    ) -> some View {
        let edge = IOSLayout.bodyHorizontalPadding(for: geo.size)
        readingBody(
            pages: layoutPages,
            index: index,
            reservesTopChrome: chromeVisible,
            contentWidth: max(1, geo.size.width - 2 * edge),
            horizontalPadding: edge
        )
        .offset(x: drag)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .gesture(dragGesture(pageWidth: geo.size.width, pageCount: pageCount, index: index, pages: layoutPages))
        .onTapGesture { location in
            handleTap(
                location.x,
                width: geo.size.width,
                pageCount: pageCount,
                index: index,
                pages: layoutPages
            )
        }
    }

    private func footerLabel(index: Int, count: Int) -> some View {
        Text(footer(index: index, count: count))
            .font(.footnote)
            .foregroundStyle(IOSPaper.inkMuted)
            .padding(.horizontal, IOSLayout.chromeHorizontalPadding)
            .padding(.vertical, 6)
            .background(IOSPaper.panel, in: Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(IOSPaper.panelBorder, lineWidth: 1)
            )
            .accessibilityIdentifier("ios.reading.footer")
    }

    @ViewBuilder
    private func readingBody(
        pages: [IOSBookPaginator.Page],
        index: Int,
        reservesTopChrome: Bool,
        contentWidth: CGFloat,
        horizontalPadding: CGFloat
    ) -> some View {
        let edge = horizontalPadding
        let top = reservesTopChrome ? edge : edge + IOSLayout.readingImmersiveTopExtra
        let bottom = edge + IOSLayout.readingImmersiveBottomExtra
        singlePageText(pages, index: index, contentWidth: contentWidth)
            .frame(width: contentWidth, alignment: .topLeading)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .accessibilityIdentifier("ios.reading.body")
            .padding(.horizontal, edge)
            .padding(.top, top)
            .padding(.bottom, bottom)
    }

    private func singlePageText(_ pages: [IOSBookPaginator.Page], index: Int, contentWidth: CGFloat) -> some View {
        let typography = styleManager.tokens.typography
        return IOSReadingPagedText(
            text: pageText(pages, index: index),
            typography: typography,
            ink: IOSPaper.uiInk,
            layoutWidth: contentWidth
        )
    }

    /// 沉浸阅读顶栏：左退出，右麦克风；单页全屏。
    private func topBar() -> some View {
        HStack(alignment: .top, spacing: 10) {
            IOSQuickActionButton(titleKey: "action.close", systemImage: "xmark") {
                shell.exitReading() // 回到进入阅读前的那一页
            }
            .accessibilityIdentifier("ios.reading.close")
            Spacer(minLength: 8)
            IOSMicButton(voice: voice, presentation: .readingChrome)
        }
        .padding(.horizontal, IOSLayout.chromeHorizontalPadding)
        .padding(.vertical, IOSLayout.chromeVerticalPadding)
        .frame(maxWidth: .infinity)
        .iosPanelChrome(edge: .bottom)
    }

    private func scheduleGeometryPaginationRefresh(in geo: GeometryProxy, chromeVisible: Bool) {
        geometryPaginationTask?.cancel()
        geometryPaginationTask = Task {
            try? await Task.sleep(for: .milliseconds(80))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                refreshLayoutPages(in: geo, chromeVisible: chromeVisible)
            }
        }
    }

    private func refreshLayoutPages(in geo: GeometryProxy, chromeVisible: Bool, force: Bool = false) {
        let contentSize = IOSReadingMetrics.paginationContentSize(in: geo, chromeVisible: chromeVisible)
        refreshLayoutPages(contentSize: contentSize, chromeVisible: chromeVisible, force: force)
    }

    private func refreshLayoutPages(contentSize: CGSize, chromeVisible: Bool, force: Bool = false) {
        let key = IOSReadingMetrics.PaginationCacheKey.make(
            source: document.source,
            contentSize: contentSize,
            styleRevision: styleManager.revision,
            chromeVisible: chromeVisible
        )
        guard force || key != paginationCacheKey else { return }
        paginationCacheKey = key
        let typography = styleManager.tokens.typography
        let pages = IOSBookPaginator.paginate(text: document.source, contentSize: contentSize, typography: typography)
        layoutPages = pages.isEmpty
            ? [IOSBookPaginator.Page(text: "", range: NSRange(location: 0, length: 0))]
            : pages
        syncIndexAfterRepagination(layoutPages)
    }

    private func resolvedIndex(in pages: [IOSBookPaginator.Page]) -> Int {
        let anchor = min(document.readingCharacterAnchor, (document.source as NSString).length)
        if let match = pages.firstIndex(where: { NSLocationInRange(anchor, $0.range) }) {
            return match
        }
        return min(document.readingIndex, max(pages.count - 1, 0))
    }

    private func syncIndexAfterRepagination(_ pages: [IOSBookPaginator.Page]) {
        let index = resolvedIndex(in: pages)
        let anchor = pages.indices.contains(index) ? pages[index].range.location : document.readingCharacterAnchor
        guard document.readingIndex != index || document.readingCharacterAnchor != anchor else { return }
        document.rememberReading(pageIndex: index, characterAnchor: anchor)
    }

    private func pageText(_ pages: [IOSBookPaginator.Page], index: Int) -> String {
        guard pages.indices.contains(index) else { return "" }
        return pages[index].text
    }

    private func footer(index: Int, count: Int) -> String {
        BookL10n.format("vm.page.single", index + 1, count)
    }

    private func dragGesture(
        pageWidth: CGFloat,
        pageCount: Int,
        index: Int,
        pages: [IOSBookPaginator.Page]
    ) -> some Gesture {
        DragGesture()
            .onChanged { value in
                drag = value.translation.width // 跟手
            }
            .onEnded { value in
                let delta = IOSReadingTurn.pageDelta(translation: value.translation.width, pageWidth: pageWidth)
                apply(delta, pageCount: pageCount, index: index, pages: pages)
                drag = 0
            }
    }

    private func handleTap(
        _ x: CGFloat,
        width: CGFloat,
        pageCount: Int,
        index: Int,
        pages: [IOSBookPaginator.Page]
    ) {
        let edge = width / 5
        if x > edge, x < width - edge {
            withAnimation(.easeInOut(duration: 0.2)) {
                chromeVisible.toggle()
            }
            if chromeVisible { scheduleChromeHide() }
            return
        }
        let delta = x < width / 2 ? -1 : 1
        apply(delta, pageCount: pageCount, index: index, pages: pages)
        withAnimation { chromeVisible = false }
    }

    private func scheduleChromeHide() {
        chromeHideTask?.cancel()
        chromeHideTask = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled, chromeVisible else { return }
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.25)) { chromeVisible = false }
            }
        }
    }

    private func schedulePaginationForChrome(_ visible: Bool, in geo: GeometryProxy) {
        guard paginationChromeVisible != visible else { return }
        chromeRepaginationTask?.cancel()
        chromeRepaginationTask = Task {
            try? await Task.sleep(for: IOSReadingMetrics.chromeRepaginationDebounce)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                paginationChromeVisible = visible
            }
        }
    }

    private func turnPage(by delta: Int) {
        guard keyboardLayoutSize.width > 0, document.hasSource else { return }
        let contentSize = IOSReadingMetrics.paginationContentSize(
            containerSize: IOSReadingMetrics.quantizedContainerSize(keyboardLayoutSize),
            safeAreaTop: keyboardSafeTop,
            safeAreaBottom: keyboardSafeBottom,
            chromeVisible: paginationChromeVisible
        )
        refreshLayoutPages(contentSize: contentSize, chromeVisible: paginationChromeVisible)
        let pages = layoutPages
        let count = max(pages.count, 1)
        let index = resolvedIndex(in: pages)
        apply(delta, pageCount: count, index: index, pages: pages)
        if delta != 0 {
            withAnimation { chromeVisible = false }
        }
    }

    private func apply(
        _ delta: Int,
        pageCount: Int,
        index: Int,
        pages: [IOSBookPaginator.Page]
    ) {
        let next = min(max(index + delta, 0), pageCount - 1) // 首页再向右留在首页
        if delta != 0, next != index {
            IOSReadingHaptics.pageTurn()
        }
        let anchor = pages.indices.contains(next) ? pages[next].range.location : document.readingCharacterAnchor
        document.rememberReading(pageIndex: next, characterAnchor: anchor)
    }
}