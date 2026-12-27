import LabelsCore
import SwiftUI

@main
struct LooseLabelsApp: App {
    @State private var store = Store(launch: LaunchOptions(CommandLine.arguments))

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
                .tint(Color.accentColor)
                #if os(macOS)
                    .frame(minWidth: 760, minHeight: 560)
                #endif
        }
        #if os(macOS)
            .defaultSize(width: 1080, height: 720)
        #endif
    }
}

/// Switches for the UI tests and screenshots.
struct LaunchOptions {
    /// Play as if today were this day.
    var day: Int?
    /// Keep progress in memory, starting from nothing.
    var fresh = false
    /// Treat the lesson as finished.
    var skipLesson = false
    /// A telegram that arrived by link.
    var telegram: String?
    var dark = false

    init(_ arguments: [String] = []) {
        fresh = arguments.contains("--fresh")
        skipLesson = arguments.contains("--skip-lesson")
        dark = arguments.contains("--dark")
        func value(after name: String) -> String? {
            guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
            return arguments[index + 1]
        }
        day = value(after: "--day").flatMap { Int($0) }
        telegram = value(after: "--telegram")
    }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @State private var path: [Route] = []

    var body: some View {
        Group {
            if store.lessonDone {
                NavigationStack(path: $path) {
                    HomeView(path: $path)
                        // Without its own identity, a screen that replaces one of the same kind keeps the old shelf.
                        .navigationDestination(for: Route.self) { screen($0).id($0) }
                }
            } else {
                LessonView { store.finishLesson() }
            }
        }
        // A friend's telegram may be what brought a new player here. It waits until the lesson is over.
        .onOpenURL(perform: open)
        .launchAgeCheck()
        .preferredColorScheme(store.isDark ? .dark : nil)
    }

    @ViewBuilder private func screen(_ route: Route) -> some View {
        switch route {
        case .read(let slot): ReadScreen(slot: slot, path: $path)
        case .write(let slot): WriteScreen(slot: slot, path: $path)
        case .archive: ArchiveView(path: $path)
        case .lesson: LessonView { path.removeLast() }
        case .settings: SettingsView()
        }
    }

    /// `looselabels://telegram/XXXX-XXXX-XXXX`
    private func open(_ url: URL) {
        guard url.scheme == "looselabels", url.host() == "telegram" else { return }
        store.incomingCode = url.lastPathComponent
        path = []
    }
}

/// Which puzzle a screen plays.
enum Slot: Hashable, Codable {
    case day(Int)
    /// A shelf made to write to a friend about, or to practice on.
    case extra(UInt32)
    case telegram(TelegramCode)
}

enum Route: Hashable {
    case read(Slot)
    case write(Slot)
    case archive
    case lesson
    case settings
}
