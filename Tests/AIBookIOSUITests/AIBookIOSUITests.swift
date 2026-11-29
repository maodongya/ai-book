import XCTest

/// 启动参数见 `IOSSnapshotHints`。阅读与对照用 DEBUG 样例注入。
final class AIBookIOSUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testSnapshotTranslationCompareShowsCompareGrid() throws {
        let app = launchApp(arguments: ["-SnapshotTranslationCompare"])

        let compareList = app.descendants(matching: .any)["ios.compareList"]
        XCTAssertTrue(compareList.waitForExistence(timeout: 8))

        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "床前")).firstMatch
                .waitForExistence(timeout: 4)
        )
        let englishInGrid = app.textViews.containing(NSPredicate(format: "value CONTAINS %@", "Before")).firstMatch
        let englishInLabel = app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "Before")).firstMatch
        XCTAssertTrue(englishInGrid.waitForExistence(timeout: 4) || englishInLabel.waitForExistence(timeout: 1))
    }

    func testTabBarSwitchesToExplanation() throws {
        let app = launchApp(arguments: ["-SnapshotTranslationCompare"])

        let explanationTab = app.buttons["ios.tab.explanation"]
        XCTAssertTrue(explanationTab.waitForExistence(timeout: 6))
        explanationTab.tap()

        XCTAssertTrue(explanationTab.isSelected)
    }

    /// 底栏进入阅读后隐藏导航。
    func testReadingTabHidesBottomBar() throws {
        let app = launchApp(arguments: ["-SnapshotTranslationCompare"])

        let sourceTab = app.buttons["ios.tab.source"]
        XCTAssertTrue(sourceTab.waitForExistence(timeout: 6))
        sourceTab.tap()

        let readingTab = app.buttons["ios.tab.reading"]
        XCTAssertTrue(readingTab.waitForExistence(timeout: 4))
        XCTAssertTrue(readingTab.isEnabled)
        readingTab.tap()

        XCTAssertTrue(bodyContainsPoem(app))
        XCTAssertFalse(app.buttons["ios.tab.source"].waitForExistence(timeout: 1.5))
    }

    /// `-SnapshotReading` 直达沉浸阅读，页脚与正文可访问。
    func testSnapshotReadingShowsBodyAndFooter() throws {
        let app = launchApp(arguments: ["-SnapshotReading"])

        XCTAssertTrue(bodyContainsPoem(app))
        let footer = app.descendants(matching: .any)["ios.reading.footer"]
        let footerByLabel = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "页")).firstMatch
        XCTAssertTrue(footer.waitForExistence(timeout: 4) || footerByLabel.waitForExistence(timeout: 4))
    }

    /// 旋转后仍能看见正文（回归换行与分页）。
    func testReadingSurvivesRotation() throws {
        let app = launchApp(arguments: ["-SnapshotReading"])
        XCTAssertTrue(bodyContainsPoem(app))

        let device = XCUIDevice.shared
        let original = device.orientation
        addTeardown { device.orientation = original }

        device.orientation = .landscapeLeft
        waitUntilTrue(self.bodyContainsPoem(app), timeout: 6)

        device.orientation = .portrait
        waitUntilTrue(self.bodyContainsPoem(app), timeout: 6)
    }

    /// 横屏进入翻译对照后仍可达对照表（宽屏/分屏相关冒烟）。
    func testCompareGridAfterLandscapeRotation() throws {
        let app = launchApp(arguments: ["-SnapshotTranslationCompare"])

        let device = XCUIDevice.shared
        let original = device.orientation
        addTeardown { device.orientation = original }

        device.orientation = .landscapeLeft

        let compareList = app.descendants(matching: .any)["ios.compareList"]
        XCTAssertTrue(compareList.waitForExistence(timeout: 10))
    }

    // MARK: - Helpers

    private func launchApp(arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments.append(contentsOf: arguments)
        app.launch()
        return app
    }

    private func bodyContainsPoem(_ app: XCUIApplication, timeout: TimeInterval = 8) -> Bool {
        let predicates = [
            NSPredicate(format: "label CONTAINS %@", "床前"),
            NSPredicate(format: "value CONTAINS %@", "床前"),
        ]
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            for predicate in predicates {
                if app.staticTexts.containing(predicate).firstMatch.exists { return true }
                if app.textViews.containing(predicate).firstMatch.exists { return true }
                if app.otherElements.containing(predicate).firstMatch.exists { return true }
            }
            if app.descendants(matching: .any)["ios.reading.body"].exists { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        return false
    }

    private func waitUntilTrue(
        _ expression: @autoclosure @escaping () -> Bool,
        timeout: TimeInterval,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if expression() { return }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        XCTFail("Condition not met within \(timeout)s", file: file, line: line)
    }

    private func addTeardown(_ block: @escaping () -> Void) {
        addTeardownBlock {
            block()
        }
    }
}