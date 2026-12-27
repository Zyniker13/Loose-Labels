import XCTest

/// Plays the lesson and one day from start to finish, keeping a picture of each screen.
@MainActor
final class PlayTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(_ arguments: String...) { launch(arguments) }

    private func launch(_ arguments: [String]) {
        app = XCUIApplication()
        app.launchArguments = ["--fresh"] + arguments
        app.launch()
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    /// Scrolls until the element can be tapped, then taps it.
    private func tap(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        let target = element(identifier)
        XCTAssertTrue(target.waitForExistence(timeout: 30), "\(identifier) is missing", file: file, line: line)
        for _ in 0..<8 where !target.isHittable { scrollDown() }
        press(target)
    }

    /// Chooses a slip in the second half, first scrolling it clear of the bar at the bottom.
    private func choose(_ slip: Int, file: StaticString = #filePath, line: UInt = #line) {
        let row = element("slip-\(slip)")
        XCTAssertTrue(row.waitForExistence(timeout: 30), "slip-\(slip) is missing", file: file, line: line)
        let bar = element("words").frame.minY - 10
        for _ in 0..<8 where !row.isHittable || row.frame.midY > bar - 8 { scrollDown() }
        press(row)
        #if !os(macOS)
            XCTAssertTrue(row.isSelected, "slip-\(slip) was not chosen", file: file, line: line)
        #endif
    }

    private func press(_ target: XCUIElement) {
        #if os(macOS)
            target.click()
        #else
            target.tap()
        #endif
    }

    private func scrollDown() {
        #if os(macOS)
            app.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: -200)
        #else
            app.swipeUp(velocity: .slow)
        #endif
    }

    private func scrollUp() {
        #if os(macOS)
            app.scrollViews.firstMatch.scroll(byDeltaX: 0, deltaY: 2_000)
        #else
            app.swipeDown()
        #endif
    }

    private func picture(_ name: String) {
        let shot = XCTAttachment(screenshot: app.windows.firstMatch.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// A friend's telegram can be what brings a new player here, so its link must outlast the lesson.
    func testTheLessonFromStartToFinish() {
        launch("--telegram", "24HY-F82X-AK5F")
        XCTAssertTrue(element("begin").waitForExistence(timeout: 30))
        picture("1-welcome")
        tap("begin")
        XCTAssertTrue(element("lesson").waitForExistence(timeout: 10))
        // A wrong move is refused.
        tap("label-Army")
        tap("can-0")
        XCTAssertTrue(element("label-Army").exists)
        for (label, can) in [("Plum", 4), ("Sulphur", 0), ("Coral", 3), ("Sky", 7)] {
            tap("label-\(label)")
            tap("can-\(can)")
        }
        picture("2-lesson")
        for (label, can) in [("Army", 8), ("Forest", 6), ("Etruscan", 5), ("Peacock", 1), ("Dragon's-blood", 2)] {
            tap("label-\(label)")
            tap("can-\(can)")
        }
        tap("check")
        tap("lesson-write")
        choose(2)
        tap("test")
        XCTAssertTrue(element("vague").waitForExistence(timeout: 10))
        picture("3-vague")
        for index in [3, 4, 6, 7, 10, 11] { choose(index) }
        tap("test")
        XCTAssertTrue(element("sent").waitForExistence(timeout: 10))
        tap("lesson-done")
        XCTAssertTrue(element("slips").waitForExistence(timeout: 60))
        picture("9-telegram")
        goBack()
        XCTAssertTrue(element("read").waitForExistence(timeout: 10))
        picture("4-home")
    }

    func testABadLinkSaysSo() {
        launch("--skip-lesson", "--telegram", "24HY-F82X-AK5E")
        XCTAssertTrue(app.staticTexts["That telegram did not open"].waitForExistence(timeout: 30))
    }

    func testPracticeComesBackUntilANewShelfIsAskedFor() {
        launch("--skip-lesson")
        tap("practice")
        XCTAssertTrue(element("slips").waitForExistence(timeout: 60))
        let first = labelNames()
        tap(first[0])
        tap("can-4")
        goBack()
        tap("practice")
        XCTAssertTrue(element("slips").waitForExistence(timeout: 60))
        XCTAssertEqual(labelNames(), Array(first.dropFirst()))
        tap("new-shelf")
        // One label can be on both shelves by chance, but not all of them.
        let changed = expectation(for: NSPredicate { [self] _, _ in
            MainActor.assumeIsolated { labelNames().count == 9 && labelNames() != first }
        }, evaluatedWith: nil)
        wait(for: [changed], timeout: 60)
    }

    /// The labels still in the tray.
    private func labelNames() -> [String] {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'label-'")).allElementsBoundByIndex
            .map(\.identifier)
    }

    private func goBack() {
        #if os(macOS)
            app.typeKey("[", modifierFlags: .command)
            if !element("read").waitForExistence(timeout: 3) { press(app.buttons["Back"].firstMatch) }
        #else
            press(app.navigationBars.buttons.firstMatch)
        #endif
    }

    #if os(iOS)
        /// Apple's own checks for contrast, touch sizes, clipped text, and missing descriptions, on every screen.
        func testAccessibilityInLightMode() throws { try auditEveryScreen(dark: false) }
        func testAccessibilityInDarkMode() throws { try auditEveryScreen(dark: true) }

        private func auditEveryScreen(dark: Bool) throws {
            continueAfterFailure = true
            let look = dark ? ["--dark"] : []
            launch(look)
            try audit("welcome", dark)
            tap("begin")
            try audit("lesson", dark)
            launch(look + ["--skip-lesson", "--day", "3"])
            XCTAssertTrue(element("read").waitForExistence(timeout: 30))
            try audit("home", dark)
            press(app.buttons["Settings"].firstMatch)
            XCTAssertTrue(element("numbers").waitForExistence(timeout: 10))
            try audit("settings", dark)
            goBack()
            tap("earlier-days")
            XCTAssertTrue(app.buttons["Read No. 2"].waitForExistence(timeout: 10))
            try audit("earlier days", dark)
            goBack()
            tap("read")
            XCTAssertTrue(element("can-0").waitForExistence(timeout: 60))
            try audit("read", dark)
            if dark { picture("10-dark-read") }
            goBack()
            tap("write")
            XCTAssertTrue(element("words").waitForExistence(timeout: 60))
            choose(0)
            tap("test")
            XCTAssertTrue(element("vague").waitForExistence(timeout: 10))
            try audit("write", dark)
            if dark { picture("11-dark-write") }
        }

        private func audit(_ screen: String, _ dark: Bool) throws {
            // The words on the cans and in the bar at the bottom stop growing on purpose, so that the shelf and the
            // slips still fit. Holding a can shows its label large.
            let cans = (0..<9).map { element("can-\($0)") }.filter(\.exists).map(\.frame)
            let stopGrowing = cans + ["words", "test"].map(element).filter(\.exists).map { $0.frame.insetBy(dx: 0, dy: -30) }
            try app.performAccessibilityAudit { issue in
                if issue.auditType == .dynamicType, let frame = issue.element?.frame,
                    stopGrowing.contains(where: { $0.intersects(frame) })
                {
                    return true
                }
                // The audit compares colors anywhere inside an element. For a can, that compares its paint with its white
                // label, and any color can be the paint. It gives no element for these. ContrastTests measures the
                // real pairs, such as the words against the label, and the audit still fails for any named element.
                if issue.auditType == .contrast, issue.element == nil, !cans.isEmpty {
                    print("audit note: \(screen)\(dark ? " (dark)" : ""): contrast within a can or its surroundings")
                    return true
                }
                // XCTest records the issue itself, with a picture, but not which screen it was on.
                print(
                    "audit error: \(screen)\(dark ? " (dark)" : ""): \(issue.compactDescription), "
                        + "\(issue.detailedDescription), \(issue.element?.debugDescription ?? "no element"), "
                        + issue.debugDescription)
                return false
            }
        }

        /// With the largest text the system offers, both halves must still be playable.
        func testTheLargestText() {
            launch(
                "--skip-lesson", "--day", "1",
                "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL")
            picture("12-large-home")
            tap("read")
            XCTAssertTrue(element("can-0").waitForExistence(timeout: 60))
            tap("label-Celandine")
            tap("can-0")
            picture("13-large-read")
            goBack()
            tap("write")
            XCTAssertTrue(element("words").waitForExistence(timeout: 60))
            choose(0)
            picture("14-large-write")
            tap("test")
            XCTAssertTrue(element("vague").waitForExistence(timeout: 10))
        }
    #endif

    func testReadingDayOne() {
        launch("--skip-lesson", "--day", "1")
        tap("read")
        XCTAssertTrue(element("can-0").waitForExistence(timeout: 60))
        picture("5-read")
        // The answer to day 1, with the first two labels swapped at first.
        let answer = ["Carob", "Celandine", "Medici", "Zinc", "Xanthine", "Plum", "Chaetura", "Primuline", "Orient"]
        for (can, label) in answer.enumerated() {
            tap("label-\(label)")
            tap("can-\(can)")
        }
        tap("check")
        XCTAssertTrue(element("wrong").waitForExistence(timeout: 10))
        picture("6-wrong")
        scrollUp()
        tap("can-0")
        tap("can-1")
        tap("check")
        XCTAssertTrue(element("solved").waitForExistence(timeout: 10))
        picture("7-solved")
    }

    func testWritingAndColorNumbers() {
        launch("--skip-lesson", "--day", "2")
        press(app.buttons["Settings"].firstMatch)
        XCTAssertTrue(element("numbers").waitForExistence(timeout: 10))
        #if os(macOS)
            press(element("numbers"))
        #else
            app.switches["numbers"].switches.firstMatch.tap()
        #endif
        goBack()
        tap("write")
        XCTAssertTrue(element("words").waitForExistence(timeout: 60))
        choose(0)
        choose(1)
        picture("8-write")
        tap("test")
        XCTAssertTrue(element("vague").waitForExistence(timeout: 10))
        // Choosing more slips after a trial leaves the list where it is.
        choose(6)
        let place = element("slip-6").frame.minY
        press(element("slip-6"))
        press(element("slip-6"))
        XCTAssertEqual(element("slip-6").frame.minY, place, accuracy: 2)
        XCTAssertTrue(element("vague").exists)
    }
}
