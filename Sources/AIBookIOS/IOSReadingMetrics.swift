import CoreGraphics
import SwiftUI

/// 阅读页尺寸：分页与 `IOSReadingPage` 边距一致。
enum IOSReadingMetrics {
    static let topBarHeight: CGFloat = 64
    static let footerBlockHeight: CGFloat = 44
    static let footerBottomPadding: CGFloat = 12
    /// 顶栏显隐动画结束后再重分页，避免半屏空白闪烁（阶段 A5）。
    static let chromeRepaginationDebounce: Duration = .milliseconds(300)

    /// 顶栏+页脚可见时占去的竖直空间（与 SwiftUI 布局大致对齐）。
    static func chromeVerticalReserve(chromeVisible: Bool) -> CGFloat {
        guard chromeVisible else { return 0 }
        return topBarHeight + footerBlockHeight + footerBottomPadding
    }

    /// TextKit 分页用可排字区域，与当前顶栏显隐一致。
    static func paginationContentSize(in geo: GeometryProxy, chromeVisible: Bool) -> CGSize {
        paginationContentSize(
            containerSize: geo.size,
            safeAreaTop: geo.safeAreaInsets.top,
            safeAreaBottom: geo.safeAreaInsets.bottom,
            chromeVisible: chromeVisible
        )
    }

    static func paginationContentSize(
        containerSize: CGSize,
        safeAreaTop: CGFloat,
        safeAreaBottom: CGFloat,
        chromeVisible: Bool
    ) -> CGSize {
        let pad = IOSLayout.bodyHorizontalPadding(for: containerSize)
        let topInset = chromeVisible ? pad : pad + IOSLayout.readingImmersiveTopExtra
        let bottomInset = pad + IOSLayout.readingImmersiveBottomExtra
        var usableHeight = containerSize.height - safeAreaTop - safeAreaBottom
        usableHeight -= chromeVerticalReserve(chromeVisible: chromeVisible)
        usableHeight -= topInset + bottomInset

        let pageWidth = IOSReadingPreferences.singlePageWidth(in: containerSize)
        let width = max(1, pageWidth - 2 * pad)
        let height = max(1, usableHeight)
        return CGSize(width: width, height: height)
    }
}