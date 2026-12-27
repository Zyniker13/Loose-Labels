import Foundation
import Testing

@testable import LooseLabels

@MainActor
@Suite struct LaunchAgeCheckTests {
    @Test func finishesAfterTheAnswerAndNotBefore() async {
        let check = LaunchAgeCheck()
        #expect(!check.isFinished)
        let (answers, answer) = AsyncStream<Void>.makeStream()
        check.start {
            for await _ in answers { break }
            return true
        }
        // A skip cannot cut short a question already on screen.
        check.skip()
        await Task.yield()
        #expect(!check.isFinished)
        answer.yield()
        await check.waitUntilFinished()
        #expect(check.isFinished)
    }

    @Test func severalWindowsAskOnce() async {
        let check = LaunchAgeCheck()
        var asked = 0
        for _ in 0..<3 {
            check.start {
                asked += 1
                return true
            }
        }
        await check.waitUntilFinished()
        check.start {
            asked += 1
            return true
        }
        await Task.yield()
        #expect(asked == 1)
    }

    @Test func withNoWindowTheGameGoesOnAndTheNextActivationAsks() async {
        let check = LaunchAgeCheck()
        check.start { false }
        await check.waitUntilFinished()
        #expect(check.isFinished)
        await withCheckedContinuation { asked in
            check.start {
                asked.resume()
                return true
            }
        }
    }

    @Test func skippingReleasesEveryoneWaiting() async {
        let check = LaunchAgeCheck()
        let waiting = (0..<3).map { _ in Task { await check.waitUntilFinished() } }
        await Task.yield()
        check.skip()
        for waiter in waiting { await waiter.value }
        #expect(check.isFinished)
    }

    /// The package keeps its yes-or-no result in UserDefaults, which the privacy manifest must say.
    @Test func thePrivacyManifestDeclaresUserDefaults() throws {
        let url = try #require(Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"))
        let manifest = try #require(
            PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: Any])
        let types = try #require(manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]])
        #expect(types.contains { $0["NSPrivacyAccessedAPIType"] as? String == "NSPrivacyAccessedAPICategoryUserDefaults" })
    }
}
