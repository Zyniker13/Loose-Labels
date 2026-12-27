#if os(iOS)
    import XCTest

    /// Takes the App Store screenshots. Only `scripts/test-app.sh store-iphone` and `store-ipad` run it.
    @MainActor
    final class StorePictures: XCTestCase {
        private var app: XCUIApplication!

        override func setUp() async throws {
            continueAfterFailure = false
        }

        private func launch(_ arguments: String...) {
            app = XCUIApplication()
            app.launchArguments = ["--fresh", "--skip-lesson"] + arguments
            app.launch()
        }

        private func element(_ identifier: String) -> XCUIElement {
            app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        }

        private func tap(_ identifier: String) {
            let target = element(identifier)
            XCTAssertTrue(target.waitForExistence(timeout: 60), "\(identifier) is missing")
            target.tap()
        }

        private func picture(_ name: String) {
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = name
            shot.lifetime = .keepAlways
            add(shot)
        }

        func testReading() {
            launch("--day", "1")
            tap("read")
            let answer = ["Celandine", "Carob", "Medici", "Zinc", "Xanthine", "Plum", "Chaetura", "Primuline", "Orient"]
            for can in [1, 4, 5, 7] {
                tap("label-\(answer[can])")
                tap("can-\(can)")
            }
            picture("1-read")
            for can in [0, 2, 3, 6, 8] {
                tap("label-\(answer[can])")
                tap("can-\(can)")
            }
            tap("check")
            XCTAssertTrue(element("solved").waitForExistence(timeout: 10))
            picture("2-solved")
        }

        func testWriting() {
            launch("--day", "2")
            tap("write")
            for slip in 0..<3 { tap("slip-\(slip)") }
            picture("3-write")
            tap("test")
            XCTAssertTrue(element("vague").waitForExistence(timeout: 10))
            picture("4-vague")
        }

        func testHome() {
            launch("--day", "1")
            XCTAssertTrue(element("read").waitForExistence(timeout: 30))
            picture("5-home")
        }
    }
#endif
