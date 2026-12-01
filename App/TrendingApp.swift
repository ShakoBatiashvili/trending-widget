import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    // The app only exists to carry the widget and to show the full list; closing the window quits it.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct TrendingApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        Window("GitHub Trending", id: "main") {
            ContentView()
        }
        .defaultSize(width: 560, height: 680)
        .windowResizability(.contentMinSize)
    }
}
