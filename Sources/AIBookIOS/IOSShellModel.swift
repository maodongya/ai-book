import Foundation

/// iOS 壳层：当前页与阅读沉浸。底栏负责换页，不再保留半圆拉开动画状态。
@MainActor
final class IOSShellModel: ObservableObject {
    /// 当前铺满屏幕的那一页。
    @Published private(set) var page: IOSPage = .source
    /// 阅读页隐藏底栏，退出后再回来。
    @Published private(set) var readingImmersive = false
    /// 进入阅读之前停在哪一页，返回时回到那里。
    private var pageBeforeReading: IOSPage = .source
    /// iPad 宽屏双栏时的焦点，与 Mac 学习模式一致。
    @Published private(set) var learningPaneFocus: IOSLearningPaneFocus = .both

    var showsBubble: Bool { !readingImmersive }

    func select(_ page: IOSPage) {
        if page == .reading {
            enterReading()
            return
        }
        if self.page == .reading {
            readingImmersive = false
        }
        reconcileLearningPaneFocus(whenLeaving: self.page, entering: page)
        self.page = page
    }

    func enterReading() {
        if page != .reading {
            pageBeforeReading = page
        }
        learningPaneFocus = .both
        page = .reading
        readingImmersive = true
    }

    func exitReading() {
        page = pageBeforeReading
        readingImmersive = false
    }

    func setLearningPaneFocus(_ focus: IOSLearningPaneFocus) {
        guard learningPaneFocus != focus else { return }
        learningPaneFocus = focus
    }

    func toggleLearningPaneFocus(for side: IOSLearningPaneSide) {
        switch side {
        case .leading:
            setLearningPaneFocus(learningPaneFocus == .leading ? .both : .leading)
        case .trailing:
            setLearningPaneFocus(learningPaneFocus == .trailing ? .both : .trailing)
        }
    }

    private func reconcileLearningPaneFocus(whenLeaving old: IOSPage, entering new: IOSPage) {
        if new == .settings || new == .reading {
            learningPaneFocus = .both
            return
        }
        guard learningPaneFocus != .both else { return }
        let leavingAssistant = old.sitsBesideSource
        let enteringAssistant = new.sitsBesideSource
        if !enteringAssistant || !leavingAssistant {
            learningPaneFocus = .both
        }
    }
}