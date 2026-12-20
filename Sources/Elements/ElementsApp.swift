import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        AppUpdates.shared.check()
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
    private let formulasConstantsStore = FormulasConstantsStore()
    private let atomicStructureStore = AtomicStructureStore()
    private let moleculeStore = MoleculeBuilderStore()
    private let reactionStore = ReactionStore()
    private let spectrumStore = SpectrumStore()

    var body: some Scene {
        WindowGroup("Elements") {
            MainContentView(
                navStore: navStore,
                tableStore: tableStore,
                formulasConstantsStore: formulasConstantsStore,
                atomicStructureStore: atomicStructureStore,
                moleculeStore: moleculeStore,
                reactionStore: reactionStore,
                spectrumStore: spectrumStore
            )
        }
        .windowStyle(.hiddenTitleBar)
        .commands { UpdateCommands() }
    }
}
