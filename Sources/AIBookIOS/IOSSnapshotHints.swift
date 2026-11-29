#if DEBUG
import Foundation

/// 模拟器与 UI 测试用启动参数。
enum IOSSnapshotHints {
    /// 注入静夜思样例并打开翻译对照。
    static var translationCompare: Bool {
        ProcessInfo.processInfo.arguments.contains("-SnapshotTranslationCompare")
    }

    /// 注入样例并直接进入沉浸阅读（第一页）。
    static var readingSmoke: Bool {
        ProcessInfo.processInfo.arguments.contains("-SnapshotReading")
    }
}
#endif