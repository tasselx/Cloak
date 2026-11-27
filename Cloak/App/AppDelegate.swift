import AppKit
import Foundation

final class AppDelegate: NSObject, NSApplicationDelegate {
    weak var store: CloakStore?

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let store {
            MainActor.assumeIsolated {
                store.handleApplicationWillTerminate()
            }
        }
        GlobalHotKeyManager.shared.unregister()
    }
}
