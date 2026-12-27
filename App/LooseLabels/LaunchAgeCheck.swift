import AgeCheck
import Observation
import SwiftUI

#if os(macOS)
    import AppKit
    import Security
#else
    import UIKit
#endif

/// Where the launch age check stands. State app store age laws have every app ask Apple, at launch, for the player's
/// age range. Anything that puts up its own alert or sheet at launch first waits for the check, because Apple's sheet
/// cannot appear while another one is opening or closing.
///
/// The check finishes on every path, and the age range never reaches the game: the only thing to read here is whether
/// the check is over.
@MainActor @Observable
final class LaunchAgeCheck {
    /// The app's one check. Every window shares it, so a player is asked at most once per launch.
    static let shared = LaunchAgeCheck()

    /// True once the check is over for this launch, whatever the answer was.
    private(set) var isFinished = false

    private enum Stage { case waiting, asking, asked }
    @ObservationIgnored private var stage = Stage.waiting
    @ObservationIgnored private var waiters: [CheckedContinuation<Void, Never>] = []

    /// Asks once per launch. `ask` returns false when it had no window to ask from: the game goes on, and the next call
    /// asks again. The question outlives the view that started it, so closing a window does not lose the answer.
    func start(_ ask: @escaping @MainActor () async -> Bool) {
        guard stage == .waiting else { return }
        stage = .asking
        Task {
            stage = await ask() ? .asked : .waiting
            finish()
        }
    }

    /// Finishes without asking, where Apple's check cannot run.
    func skip() {
        guard stage == .waiting else { return }
        finish()
    }

    /// Returns once the check is over, or at once when it already is.
    func waitUntilFinished() async {
        if isFinished { return }
        await withCheckedContinuation { waiters.append($0) }
    }

    private func finish() {
        guard !isFinished else { return }
        isFinished = true
        let waiting = waiters
        waiters = []
        for waiter in waiting { waiter.resume() }
    }
}

extension View {
    /// Runs the launch age check once this window is on screen. Apply it inside the root view's body, not around the
    /// root view: SwiftUI names a window after the type of its content, and a renamed window is not restored on a Mac.
    func launchAgeCheck() -> some View { modifier(LaunchAgeCheckModifier()) }
}

/// The game has no servers, accounts, or age-limited content, so the rule is `.none` and every player keeps full access
/// whatever the answer. Players whose App Store country is the United States are asked even where Apple says no check is
/// required, because some state laws reach further than Apple's answer does.
private struct LaunchAgeCheckModifier: ViewModifier {
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.onChange(of: scenePhase, initial: true) { _, phase in
            if !Self.canAsk {
                LaunchAgeCheck.shared.skip()
            } else if phase == .active {
                LaunchAgeCheck.shared.start(Self.ask)
            }
        }
    }

    private static func ask() async -> Bool {
        guard let anchor else { return false }
        _ = await AgeCheck(rule: .none, askWhereNotRequired: .everywhere).run(from: anchor)
        return true
    }

    #if os(macOS)
        /// Apple answers only an app signed with the Declared Age Range entitlement, which local and test builds are not.
        private static let canAsk: Bool = {
            guard let task = SecTaskCreateFromSelf(nil) else { return false }
            let entitlement = "com.apple.developer.declared-age-range" as CFString
            return SecTaskCopyValueForEntitlement(task, entitlement, nil) as? Bool == true
        }()

        private static var anchor: NSWindow? {
            let app = NSApplication.shared
            return app.keyWindow ?? app.windows.first { $0.isVisible && $0.canBecomeKey }
        }
    #else
        /// The simulator has no App Store account to answer for, and its builds carry no entitlements.
        private static var canAsk: Bool {
            #if targetEnvironment(simulator)
                return false
            #else
                return true
            #endif
        }

        private static var anchor: UIViewController? {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
            var top = scene?.keyWindow?.rootViewController
            while let presented = top?.presentedViewController { top = presented }
            return top
        }
    #endif
}
