import SwiftUI

/// 书库列表：最近打开 + 文稿内书籍。侧栏与 Sheet 共用。
struct IOSLibraryBookList: View {
    let recentFiles: [URL]
    let libraryFiles: [URL]
    let openedBookPath: String?
    let onOpenBook: (URL) -> Void
    var folderDestination: (URL) -> AnyView = { _ in AnyView(EmptyView()) }
    var usesSidebarListStyle = true
    /// 侧栏用 `NavigationStack(path:)` 推入文件夹，便于选中书后回到根级。
    var usesPathNavigation = false

    var body: some View {
        Group {
            if usesSidebarListStyle {
                bookList.listStyle(.sidebar)
            } else {
                bookList.listStyle(.insetGrouped)
            }
        }
    }

    private var bookList: some View {
        List {
            if !recentFiles.isEmpty {
                Section(BookL10n.string("ios.library.recent")) {
                    ForEach(recentFiles, id: \.path) { url in
                        fileRow(url)
                    }
                }
            }
            Section(BookL10n.string("ios.library.onDevice")) {
                ForEach(libraryFiles, id: \.path) { url in
                    if IOSSeedLibrary.isDirectory(url) {
                        folderRow(url)
                    } else {
                        fileRow(url)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func folderRow(_ url: URL) -> some View {
        if usesPathNavigation {
            NavigationLink(value: url) {
                Text(url.lastPathComponent)
                    .foregroundStyle(IOSPaper.ink)
            }
        } else {
            NavigationLink {
                folderDestination(url)
            } label: {
                Text(url.lastPathComponent)
                    .foregroundStyle(IOSPaper.ink)
            }
        }
    }

    private func fileRow(_ url: URL) -> some View {
        let selected = openedBookPath == url.path
        return Button {
            onOpenBook(url)
        } label: {
            HStack {
                Text(url.lastPathComponent)
                    .foregroundStyle(IOSPaper.ink)
                Spacer(minLength: 4)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(IOSPaper.inkMuted)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("ios.library.file.\(url.lastPathComponent)")
    }
}

/// iPad `NavigationSplitView` 侧栏（阶段 C2）。
struct IOSLibrarySidebar: View {
    let libraryFiles: [URL]
    let recentFiles: [URL]
    let openedBookPath: String?
    let onRefresh: () -> Void
    let onOpenBook: (URL) -> Void
    let onBrowse: () -> Void

    var body: some View {
        IOSLibraryBookList(
            recentFiles: recentFiles,
            libraryFiles: libraryFiles,
            openedBookPath: openedBookPath,
            onOpenBook: onOpenBook,
            usesPathNavigation: true
        )
        .navigationTitle(BookL10n.string("ios.library.sidebarTitle"))
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(BookL10n.string("action.openFile"), action: onBrowse)
            }
        }
        .onAppear(perform: onRefresh)
        .accessibilityIdentifier("ios.library.sidebar")
    }
}