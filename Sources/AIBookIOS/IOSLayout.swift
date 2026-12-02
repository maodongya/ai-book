import CoreGraphics
import Foundation
import SwiftUI
import UIKit

/// 宽窄决定单页还是并排。iPhone 横屏仍走单页，避免压出一条书脊。
enum IOSLayout {
    static let sideBySideMinWidth: CGFloat = 1000 // iPad 横屏并排阈值
    /// 并排左右栏竖分隔线宽与墨色透明度（阶段 B2，目标 26–28%）。
    static let splitGutterWidth: CGFloat = 1
    static let splitGutterInkMutedOpacity: CGFloat = 0.27
    /// 并排左栏占比可调区间（阶段 C1）。
    static let splitSourceFractionDefault: CGFloat = 0.5
    static let splitSourceFractionMin: CGFloat = 0.45
    static let splitSourceFractionMax: CGFloat = 0.55
    static var splitGutterHitWidth: CGFloat { isPad ? 24 : 20 }
    static let splitSourceFractionStorageKey = "aiBook.ios.splitSourceFraction"

    static func clampedSplitSourceFraction(_ value: CGFloat) -> CGFloat {
        min(max(value, splitSourceFractionMin), splitSourceFractionMax)
    }
    /// 顶/底栏面板描边相对令牌色的 alpha（阶段 B2：iPad 略柔）。
    static var panelBorderOpacityLight: CGFloat { isPad ? 0.64 : 0.72 }
    static var panelBorderOpacityDark: CGFloat { isPad ? 0.48 : 0.55 }
    /// 深色主题下 iOS 正文墨基准提亮（`IOSColorContrast.ink`）。
    static let inkBrightnessDeltaDark: CGFloat = 0.06
    /// 深色 + iPad 在基准上再提亮（§3.1 P2）。
    static let padDarkInkExtraBrightness: CGFloat = 0.04
    /// 设置页主题预设网格列数（阶段 B4）。
    static var stylePresetGridColumnCount: Int { isPad ? 2 : 2 }
    /// 设置页排版预览区高度。
    static var typographyPreviewHeight: CGFloat { isPad ? 168 : 132 }

    /// 页标题距正文区顶缘（顶栏已用 safeAreaInset 占位）
    static var pageTitleTopPadding: CGFloat {
        isPad ? 16 : 12
    }

    /// 标题左右与正文左缘对齐。
    static var pageTitleHorizontalPadding: CGFloat {
        bodyHorizontalPadding
    }

    /// 原文页正文区顶边距。
    static var bodyTextTopPadding: CGFloat {
        isPad ? 16 : 12
    }

    /// 顶栏、快捷条、阅读 chrome 水平内边距。
    static var chromeHorizontalPadding: CGFloat {
        isPad ? 20 : 12
    }

    /// 追问条、顶栏语音字幕等竖向内边距。
    static var chromeVerticalPadding: CGFloat {
        isPad ? 14 : 12
    }

    /// 状态行、分段控件与标题区的间距。
    static let statusBannerTopPadding: CGFloat = 8

    /// 讲解/翻译工具条竖向内边距（语言 + 对照一行）。
    static var assistantToolbarVerticalPadding: CGFloat { isPad ? 10 : 8 }


    /// 对照表单元竖向内边距。
    static var compareCellVerticalPadding: CGFloat {
        isPad ? 14 : 12
    }

    /// 空状态主按钮区域水平留白。
    static var emptyStateHorizontalPadding: CGFloat {
        isPad ? 32 : 24
    }

    /// 对照表单元水平内边距。
    static var compareCellHorizontalPadding: CGFloat {
        isPad ? 16 : 14
    }

    /// 沉浸阅读顶栏隐藏时的额外顶边距。
    static let readingImmersiveTopExtra: CGFloat = 6
    static let readingImmersiveBottomExtra: CGFloat = 4

    /// 底栏竖向内边距（上、下）— iPad 略加高触控区。
    static var bottomTabTopPadding: CGFloat { isPad ? 8 : 6 }
    static var bottomTabBottomPadding: CGFloat { isPad ? 6 : 4 }
    static var bottomTabHorizontalPadding: CGFloat { isPad ? 12 : 8 }
    /// 横屏底栏仅图标时略减竖向 padding（阶段 I-C1）。
    static var bottomTabLandscapeVerticalPadding: CGFloat { 4 }
    /// 选区快捷条竖向内边距，略低于 `chromeVerticalPadding`（阶段 I-C2）。
    static var selectionBarVerticalPadding: CGFloat { isPad ? 14 : 10 }
    /// 选区条与原文底栏叠放间距（阶段 I-C2）。
    static var phoneSelectionStackSpacing: CGFloat { isPad ? 0 : 4 }
    /// 单 Tab 触控热区高度（阶段 B1）。
    static var bottomTabMinHeight: CGFloat { isPad ? 48 : 44 }
    static let bottomTabSelectionIndicatorHeight: CGFloat = 2

    private static var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }

    /// 正文左右留白。原文、阅读、分页共用。见 `Ipad优化方案.md` / `iphone优化方案.md` §3.2。
    static func bodyHorizontalPadding(
        for containerSize: CGSize = UIScreen.main.bounds.size,
        isSplitColumn: Bool = false
    ) -> CGFloat {
        guard isPad else { return 24 }
        if isSplitColumn { return 20 }
        return containerSize.width > containerSize.height ? 24 : 28
    }

    /// 无几何信息时的回退（主屏 bounds）。
    static var bodyHorizontalPadding: CGFloat {
        bodyHorizontalPadding(for: UIScreen.main.bounds.size)
    }

    /// 与 `bodyHorizontalPadding` 同值，阅读页沿用此名。
    static var readingTextPadding: CGFloat { bodyHorizontalPadding }

    static func usesSideBySide(width: CGFloat) -> Bool {
        width >= sideBySideMinWidth // 够宽才原文+副页并排
    }

    /// iPad 使用 `NavigationSplitView` 书库侧栏（阶段 C2）。
    static var usesLibrarySidebar: Bool { isPad }

    /// 正文段间距：iPhone 略紧后略增行距呼吸感（阶段 I-A2）。
    static var bookParagraphSpacing: CGFloat { isPad ? 14 : 15 }

    static let phoneTypographyHintStorageKey = "aiBook.ios.phone.typographyHintShown"
    static let phoneDynamicTypeClampHintStorageKey = "aiBook.ios.phone.dynamicTypeClampHintShown"

    /// 顶栏 ⋯ / 麦克风点按热区（阶段 I-B2）。
    static let topChromeHitSize: CGFloat = 44

    /// 空状态主操作最小高度（阶段 I-B）。
    static let emptyStateButtonMinHeight: CGFloat = 44

    /// iPhone 正文字号下限（阶段 I-B4，与 §5.2 一致）。
    static let phoneReadingFontSizeFloor: CGFloat = 16

    /// 分页与 `UITextView` 共用：手机正文不低于 16pt。
    static func effectiveReadingFontSize(_ readingSize: CGFloat) -> CGFloat {
        guard UIDevice.current.userInterfaceIdiom == .phone else { return readingSize }
        return max(readingSize, phoneReadingFontSizeFloor)
    }

    /// iPhone 横屏竖向 size class 为 compact 时底栏只显示图标（阶段 I-C1）。
    static func phoneLandscapeIconsOnlyTabBar(verticalSizeClass: UserInterfaceSizeClass?) -> Bool {
        guard !isPad else { return false }
        return verticalSizeClass == .compact
    }
}

/// 阅读页松手时是否翻页。超过页宽约三分之一才离开本页。
enum IOSReadingTurn {
    static func pageDelta(translation: CGFloat, pageWidth: CGFloat) -> Int {
        guard pageWidth > 0 else { return 0 } // 未布局完成不翻
        let threshold = pageWidth / 3 // 三分之一屏为翻页门槛
        if translation <= -threshold { return 1 } // 左滑下一页
        if translation >= threshold { return -1 } // 右滑上一页
        return 0 // 回弹留本页
    }
}