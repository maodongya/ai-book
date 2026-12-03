import SwiftUI
import UniformTypeIdentifiers

/// iOS 根界面。窄屏一次一页；够宽时原文和助手并排，中间只有分隔线。
struct IOSRootView: View {
    @StateObject private var shell = IOSShellModel()
    @StateObject private var document = IOSDocument()
    @StateObject private var localization = IOSLocalizationSettings()
    @ObservedObject private var styleManager = BookStyleManager.shared // 单例，与 Mac 共用偏好
    @StateObject private var settings = IOSModelSettings()
    @StateObject private var service = IOSReadingService()
    @StateObject private var speaker = IOSSpeaker()
    @StateObject private var voice = IOSVoiceController()
    @State private var exportPresented = false
    @State private var folderItems: [URL] = []
    @State private var folderPresented = false
    @State private var keptFolder: URL?
    @State private var libraryFiles: [URL] = []
    @State private var browseAfterLibrary = false
    @State private var showManual = false
    @State private var showPrivacy = false
    @AppStorage(IOSLayout.splitSourceFractionStorageKey) private var splitSourceFractionStored: Double = 0.5
    @State private var libraryColumnVisibility: NavigationSplitViewVisibility = .automatic
    @State private var librarySidebarPath = NavigationPath()
    @State private var libraryOpenFailureMessage: String?

    var body: some View {
        rootScene
        .background {
            IOSFilePicker(kind: $document.importKind) { url, kind in
                openImported(url, kind: kind) // 选中后写回对应的页
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                if speaker.speaking {
                    speechBar // 朗读播控在最上
                }
                if shell.page != .reading {
                    IOSTopCommandBar(
                        shell: shell,
                        document: document,
                        settings: settings,
                        localization: localization,
                        service: service,
                        speaker: speaker,
                        voice: voice,
                        showManual: $showManual,
                        showPrivacy: $showPrivacy
                    )
                }
            }
        }
        .iosBookAppearance(localization: localization, styleManager: styleManager) // 语言与纸色跟 Mac 令牌
        .onAppear {
            service.speaker = speaker
            voice.bind(shell: shell, document: document, settings: settings, service: service, speaker: speaker)
            document.modelReady = settings.isReady // 已保存的密钥打开时就能讲解
            openBundledBooksIfNeeded() // 安装包里的书拷进文稿，并打开默认的一本
            #if DEBUG
            applySnapshotTranslationFixtureIfNeeded()
            applySnapshotReadingFixtureIfNeeded()
            #endif
        }
        .onChange(of: settings.apiKey) { _, _ in document.modelReady = settings.isReady }
        .onChange(of: settings.baseURL) { _, _ in document.modelReady = settings.isReady }
        .onChange(of: settings.model) { _, _ in document.modelReady = settings.isReady }
        .onReceive(NotificationCenter.default.publisher(for: .iosShortcutEnterReading)) { _ in
            guard document.hasSource else { return }
            shell.enterReading()
        }
        .onReceive(NotificationCenter.default.publisher(for: .iosShortcutStop)) { _ in
            service.cancel()
            speaker.stop()
        }
        .fileExporter(
            isPresented: $exportPresented,
            document: IOSDataFile(data: document.exportData()),
            contentType: document.exportKind == .aibook ? .data : .plainText,
            defaultFilename: document.exportFilename()
        ) { result in
            if case .success = result, document.exportKind?.clearsSourceDirty == true {
                document.dirty = false // 原文已经交给系统文件
            }
            document.exportKind = nil
        }
        .onChange(of: document.exportKind) { _, kind in
            exportPresented = kind != nil // 菜单和口令都从这里导出
        }
        .onOpenURL { url in
            openImported(url, kind: .book)
        }
        .dropDestination(for: URL.self) { urls, _ in
            guard let url = urls.first else { return false }
            openImported(url, kind: importKind(for: url))
            return true
        }
        .sheet(isPresented: $folderPresented, onDismiss: releaseFolder) {
            NavigationStack {
                List(folderItems, id: \.path) { url in
                    Button(url.lastPathComponent) {
                        openImported(url, kind: .book) // 目录里点一份 txt 或 aibook
                        folderPresented = false
                    }
                }
                .navigationTitle(BookL10n.string("directory.opened"))
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(BookL10n.string("alert.cancel")) {
                            folderPresented = false // 空目录也能返回
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $document.libraryPresented, onDismiss: openBrowserIfAsked) {
            librarySheet // 应用文稿里的文本，取消一定能关掉
        }
        .sheet(isPresented: $showManual) {
            NavigationStack {
                IOSUserManualView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(BookL10n.string("action.close")) { showManual = false }
                        }
                    }
            }
        }
        .alert(BookL10n.string("ios.library.openFailed.title"), isPresented: Binding(
            get: { libraryOpenFailureMessage != nil },
            set: { if !$0 { libraryOpenFailureMessage = nil } }
        )) {
            Button(BookL10n.string("alert.cancel"), role: .cancel) {
                libraryOpenFailureMessage = nil
            }
        } message: {
            Text(libraryOpenFailureMessage ?? "")
        }
        .sheet(isPresented: $showPrivacy) {
            NavigationStack {
                IOSPrivacyPolicyView()
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button(BookL10n.string("action.close")) { showPrivacy = false }
                        }
                    }
            }
        }
    }

    @ViewBuilder
    private var rootScene: some View {
        if IOSLayout.usesLibrarySidebar {
            NavigationSplitView(columnVisibility: $libraryColumnVisibility) {
                librarySidebarColumn
            } detail: {
                mainWorkspace
            }
            .navigationSplitViewStyle(.balanced)
            .onChange(of: shell.readingImmersive) { _, immersive in
                libraryColumnVisibility = immersive ? .detailOnly : .automatic
            }
            .onChange(of: shell.learningPaneFocus) { _, focus in
                if IOSLayout.usesLibrarySidebar, focus != .both {
                    libraryColumnVisibility = .detailOnly
                }
            }
        } else {
            mainWorkspace
        }
    }

    private var librarySidebarColumn: some View {
        NavigationStack(path: $librarySidebarPath) {
            IOSLibrarySidebar(
                libraryFiles: libraryFiles,
                recentFiles: IOSRecentLibrary.resolvedURLs(),
                openedBookPath: document.openedBookPath,
                onRefresh: refreshLibrary,
                onOpenBook: { openBookFromLibrary($0) },
                onBrowse: {
                    browseAfterLibrary = false
                    document.importKind = .book
                }
            )
            .navigationDestination(for: URL.self) { folder in
                seedFolderPage(folder)
            }
        }
    }

    private var mainWorkspace: some View {
        GeometryReader { geo in
            let wideAssistant = IOSLayout.usesSideBySide(width: geo.size.width) && shell.page.sitsBesideSource
            let split = wideAssistant && shell.learningPaneFocus == .both
            VStack(spacing: 0) {
                ZStack(alignment: .topLeading) {
                    IOSPaper.page.ignoresSafeArea()
                    content(
                        wideAssistant: wideAssistant,
                        split: split,
                        containerWidth: geo.size.width
                    ) // 正文铺满，顶栏用 safeAreaInset 让位
                }
                if shell.showsBubble {
                    IOSBottomTabBar(shell: shell, document: document)
                }
            }
        }
    }

    /// 本应用的文稿目录。种子书和用户打开的文件都放这里。
    private var documentsFolder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] // 沙盒文稿，重装会清空
    }

    /// 安装后把包内的书放进文稿。还没打开正文时，直接打开默认的那一本。
    private func openBundledBooksIfNeeded() {
        let documents = documentsFolder
        if let seed = IOSSeedLibrary.bundledRoot(),
           let book = try? IOSSeedLibrary.install(from: seed, into: documents) {
            if !document.hasSource {
                openImported(book, kind: .book) // 冷启动直接看到初始书，方便测试
            }
            return // 有种子书就不再塞静夜思
        }
        placeSampleTextIfNeeded() // 包里没有 book 文件夹时仍留一份短文
    }

    /// 模拟器的「我的 iPhone」是空的。包里没有种子书时放一份短文。
    private func placeSampleTextIfNeeded() {
        let file = documentsFolder.appendingPathComponent("静夜思.txt")
        guard !FileManager.default.fileExists(atPath: file.path) else { return }
        try? "床前明月光，疑是地上霜。".write(to: file, atomically: true, encoding: .utf8) // 只在还没有文件时写一份
    }

    /// 应用文稿目录里的文件夹、txt 和 aibook。
    private func refreshLibrary() {
        let folder = documentsFolder
        if let seed = IOSSeedLibrary.bundledRoot() {
            _ = try? IOSSeedLibrary.install(from: seed, into: folder) // 后补进包里的书也能在列表里出现
        } else {
            placeSampleTextIfNeeded()
        }
        libraryFiles = IOSSeedLibrary.libraryEntries(in: folder) // 文件夹在前，散落的书在后
    }

    /// 列表关掉之后再弹系统选择器，避免两个页面叠在一起。
    private func openBrowserIfAsked() {
        guard browseAfterLibrary else { return }
        browseAfterLibrary = false
        document.importKind = .book // 此时列表已经不在
    }

    /// 打开文件先走这份列表。系统选择器仍可从右上角进去。
    private var librarySheet: some View {
        NavigationStack {
            IOSLibraryBookList(
                recentFiles: IOSRecentLibrary.resolvedURLs(),
                libraryFiles: libraryFiles,
                openedBookPath: document.openedBookPath,
                onOpenBook: { url in
                    openBookFromLibrary(url)
                },
                folderDestination: { folder in
                    AnyView(seedFolderPage(folder))
                },
                usesSidebarListStyle: false
            )
            .navigationTitle(BookL10n.string("welcome.openTextFile"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(BookL10n.string("alert.cancel")) {
                        document.libraryPresented = false // 返回原文，不再停在空的系统浏览器
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button(BookL10n.string("action.openFile")) {
                        browseAfterLibrary = true // 等这份列表关掉
                        document.libraryPresented = false
                    }
                }
            }
            .onAppear { refreshLibrary() } // 每次打开都重新列一遍
        }
    }

    /// 一个种子文件夹里的书。点名字就打开，并关掉文稿列表。
    private func seedFolderPage(_ folder: URL) -> some View {
        let files = IOSSeedLibrary.bookFiles(under: folder) // 这一类下面的 txt 和 aibook
        return List(files, id: \.path) { url in
            Button {
                openBookFromLibrary(url)
            } label: {
                HStack {
                    Text(url.lastPathComponent)
                        .foregroundStyle(IOSPaper.ink)
                    Spacer(minLength: 4)
                    if document.openedBookPath == url.path {
                        Image(systemName: "checkmark")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(IOSPaper.inkMuted)
                    }
                }
            }
            .buttonStyle(.plain)
        }
        .navigationTitle(folder.lastPathComponent) // 标题用文件夹名，例如「中庸」
    }

    /// 从书库选中后：加载正文、收起 Sheet，侧栏回到根并聚焦阅读区。
    private func openBookFromLibrary(_ url: URL) {
        guard openImported(url, kind: .book) else {
            libraryOpenFailureMessage = BookL10n.format(
                "ios.library.openFailed",
                url.lastPathComponent
            )
            return
        }
        document.libraryPresented = false
        guard IOSLayout.usesLibrarySidebar else { return }
        librarySidebarPath = NavigationPath()
        libraryColumnVisibility = .detailOnly
    }

    private var splitSourceFraction: Binding<CGFloat> {
        Binding(
            get: { IOSLayout.clampedSplitSourceFraction(CGFloat(splitSourceFractionStored)) },
            set: { splitSourceFractionStored = Double(IOSLayout.clampedSplitSourceFraction($0)) }
        )
    }

    private func sideBySideColumns(totalWidth: CGFloat) -> some View {
        let gutter = IOSLayout.splitGutterHitWidth
        let usable = max(0, totalWidth - gutter)
        let leftWidth = usable * splitSourceFraction.wrappedValue
        let rightWidth = max(0, usable - leftWidth)
        return HStack(spacing: 0) {
            sourcePage(showsPageMenu: false, inSplitColumn: true) // 底栏负责换页
                .frame(width: leftWidth)
            IOSSplitGutter(totalWidth: totalWidth, sourceFraction: splitSourceFraction)
            IOSSplitAssistantPane(shell: shell) {
                translationPage(showsPageMenu: false, inSplitColumn: true)
            } explanation: {
                explanationPage(showsPageMenu: false, inSplitColumn: true)
            }
            .frame(width: rightWidth)
        }
    }

    /// 单页、并排或 Mac 式左/右全屏。
    @ViewBuilder
    private func content(wideAssistant: Bool, split: Bool, containerWidth: CGFloat) -> some View {
        if shell.page == .reading {
            IOSReadingPage(document: document, shell: shell, voice: voice)
        } else if wideAssistant, shell.learningPaneFocus == .trailing {
            assistantFullWidthPane()
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else if wideAssistant, shell.learningPaneFocus == .leading {
            sourcePage(showsPageMenu: false, inSplitColumn: false)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else if split {
            sideBySideColumns(totalWidth: containerWidth)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            single // 窄于并排宽度，立刻回到单页
        }
    }

    /// 宽屏右全屏：讲解与翻译分段，占满中间区域。
    private func assistantFullWidthPane() -> some View {
        IOSSplitAssistantPane(
            shell: shell,
            showsFocusChrome: true,
            translation: {
                translationPage(showsPageMenu: false, inSplitColumn: false)
            },
            explanation: {
                explanationPage(showsPageMenu: false, inSplitColumn: false)
            }
        )
    }

    /// iPhone 和窄 iPad 的整屏。
    @ViewBuilder
    private var single: some View {
        switch shell.page {
        case .source:
            sourcePage() // 整屏原文，左侧带换页菜单
        case .translation:
            translationPage() // 整屏翻译，左侧带换页菜单
        case .explanation:
            explanationPage() // 整屏讲解，左侧带换页菜单
        case .settings:
            IOSSettingsPage(settings: settings, shell: shell, localization: localization, styleManager: styleManager)
        case .reading:
            IOSReadingPage(document: document, shell: shell, voice: voice)
        }
    }

    private func sourcePage(showsPageMenu: Bool = true, inSplitColumn: Bool = false) -> some View {
        IOSSourcePage(
            document: document,
            shell: shell,
            settings: settings,
            service: service,
            speaker: speaker,
            showsPageMenu: showsPageMenu,
            inSplitColumn: inSplitColumn
        )
    }

    private func explanationPage(showsPageMenu: Bool = true, inSplitColumn: Bool = false) -> some View {
        IOSExplanationPage(
            document: document,
            shell: shell,
            settings: settings,
            localization: localization,
            service: service,
            speaker: speaker,
            showsPageMenu: showsPageMenu,
            inSplitColumn: inSplitColumn
        )
    }

    private func translationPage(showsPageMenu: Bool = true, inSplitColumn: Bool = false) -> some View {
        IOSTranslationPage(
            document: document,
            shell: shell,
            settings: settings,
            localization: localization,
            service: service,
            speaker: speaker,
            showsPageMenu: showsPageMenu,
            inSplitColumn: inSplitColumn
        )
    }

    private func importKind(for url: URL) -> IOSImportKind {
        let ext = url.pathExtension.lowercased()
        if ext == "aibook" || ext == "txt" { return .book }
        return .book
    }

    /// 打开文本、aibook、目录，或把一份文本写进讲解、译文。
    @discardableResult
    private func openImported(_ url: URL, kind: IOSImportKind) -> Bool {
        let accessed = url.startAccessingSecurityScopedResource()
        var isDirectory: ObjCBool = false
        let exists = FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        if exists, isDirectory.boolValue, kind == .directory {
            IOSDirectoryBookmark.save(url)
            keptFolder?.stopAccessingSecurityScopedResource()
            keptFolder = accessed ? url : nil // 列表还在时不能还掉目录权限
            let children = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil)) ?? []
            folderItems = children.filter { ["txt", "aibook"].contains($0.pathExtension.lowercased()) }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            folderPresented = true
            return true
        }
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        if kind == .book,
           url.pathExtension.lowercased() == "aibook",
           let data = try? Data(contentsOf: url),
           let bundle = try? AIBookBundle.decode(data) {
            document.openBundle(bundle) // 原文和各语言稿一起回来
            noteOpenedBook(at: url)
            shell.select(.source)
            return true
        }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else { return false }
        switch kind {
        case .explanation:
            document.storeExplanation(text) // 只写当前语言的讲解
            shell.select(.explanation)
        case .translation:
            document.storeTranslation(text)
            shell.select(.translation)
        case .book:
            document.openText(name: url.deletingPathExtension().lastPathComponent, text: text)
            noteOpenedBook(at: url)
            shell.select(.source)
        case .directory:
            break // 文件夹已在上面列出来
        }
        return true
    }

    /// 文稿内打开的书记入最近列表，供侧栏高亮。
    private func noteOpenedBook(at url: URL) {
        let documentsPath = documentsFolder.standardizedFileURL.path
        let bookPath = url.standardizedFileURL.path
        guard bookPath.hasPrefix(documentsPath) else { return }
        document.openedBookPath = bookPath
        IOSRecentLibrary.recordOpenedBook(at: url)
    }

    #if DEBUG
    /// 注入示例译文并切到翻译页，供模拟器对照截图。
    private func applySnapshotTranslationFixtureIfNeeded() {
        guard IOSSnapshotHints.translationCompare else { return }
        document.openText(
            name: "静夜思",
            text: "床前明月光，\n疑是地上霜。\n\n举头望明月，\n低头思故乡。"
        )
        document.storeTranslation(
            "Before my bed a pool of light,\nIs it hoar-frost on the ground?\n\nHead up, I watch the moon; head down,\nIn thought of home I am drowned."
        )
        shell.select(.translation)
    }

    /// 注入样例并进入阅读，供旋转/分屏 UI 测试。
    private func applySnapshotReadingFixtureIfNeeded() {
        guard IOSSnapshotHints.readingSmoke else { return }
        document.openText(
            name: "静夜思",
            text: "床前明月光，\n疑是地上霜。\n\n举头望明月，\n低头思故乡。"
        )
        shell.enterReading()
    }
    #endif

    /// 目录列表关掉后再归还安全范围。
    private func releaseFolder() {
        keptFolder?.stopAccessingSecurityScopedResource()
        keptFolder = nil
    }

    /// 正在朗读时独占顶栏一行：左侧来源，右侧播控。
    private var speechBar: some View {
        HStack(spacing: 10) {
            if let key = speaker.contextTitleKey {
                Text(BookL10n.string(key))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(IOSPaper.ink)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Button(speaker.paused ? BookL10n.string("action.resume") : BookL10n.string("action.pause")) {
                if speaker.paused {
                    speaker.resume() // 从暂停处继续
                } else {
                    speaker.pause() // 先停住，不丢掉进度
                }
            }
            .iosProminentButtonStyle()
            Button(BookL10n.string("action.stop")) { speaker.stop() } // 结束这一次朗读
                .foregroundStyle(IOSPaper.buttonBorderedLabel)
                .iosInkBorderedButtonStyle()
        }
        .padding(.horizontal, IOSLayout.chromeHorizontalPadding)
        .padding(.vertical, IOSLayout.chromeVerticalPadding)
        .frame(maxWidth: .infinity)
        .iosPanelChrome(edge: .bottom)
    }
}
