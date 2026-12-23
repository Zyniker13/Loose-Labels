import XCTest

/// Plays the lesson and one day from start to finish, keeping a picture of each screen.
@MainActor
final class PlayTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(_ arguments: String...) {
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

    func testTheLessonFromStartToFinish() {
        launch()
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
        XCTAssertTrue(element("read").waitForExistence(timeout: 10))
        picture("4-home")
    }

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
            app.typeKey("[", modifierFlags: .command)
            if !element("write").waitForExistence(timeout: 3) { press(app.buttons["Back"].firstMatch) }
        #else
            app.switches["numbers"].switches.firstMatch.tap()
            press(app.navigationBars.buttons.firstMatch)
        #endif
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
