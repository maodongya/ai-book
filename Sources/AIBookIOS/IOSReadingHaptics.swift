import UIKit

/// 阅读翻页触觉（阶段 I-C3）。成功换页时轻触一下。
enum IOSReadingHaptics {
    static func pageTurn() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.prepare()
        generator.impactOccurred()
    }
}