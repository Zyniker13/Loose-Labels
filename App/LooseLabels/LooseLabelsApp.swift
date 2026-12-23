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

    init(_ arguments: [String] = []) {
        fresh = arguments.contains("--fresh")
        skipLesson = arguments.contains("--skip-lesson")
        if let index = arguments.firstIndex(of: "--day"), index + 1 < arguments.count {
            day = Int(arguments[index + 1])
        }
    }
}

struct RootView: View {
    @Environment(Store.self) private var store
    @State private var path: [Route] = []

    var body: some View {
        if store.lessonDone {
            NavigationStack(path: $path) {
                HomeView(path: $path)
                    .navigationDestination(for: Route.self, destination: screen)
            }
            .onOpenURL(perform: open)
        } else {
            LessonView { store.finishLesson() }
        }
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
