import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

@main
struct ElementsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    private let navStore = AppNavigationStore()
    private let tableStore = PeriodicTableStore()
    private let moleculeStore = MoleculeBuilderStore()

    var body: some Scene {
        WindowGroup("Elements") {
            MainContentView(
                navStore: navStore,
                tableStore: tableStore,
                moleculeStore: moleculeStore
            )
        }
        .windowStyle(.hiddenTitleBar)
    }
}
