import SwiftUI

@main
struct UtilitiesApp: App {
    @NSApplicationDelegateAdaptor private var appDelegate: AppDelegate
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1200, height: 800)
        .commands {
            SidebarCommands()
            TextEditingCommands()
            ToolsCommands(settings: .shared)

            // Replace the default About menu item
            CommandGroup(replacing: .appInfo) {
                Button("About Utilities") {
                    openWindow(id: "about")
                }
            }
        }

        // Settings window (⌘,)
        Settings {
            SettingsView()
        }

        // About window
        Window("About Utilities", id: "about") {
            AboutView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultPosition(.center)
    }
}

/// Handles the app events that SwiftUI doesn't offer
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillTerminate(_ notification: Notification) {
        SavedToolState.shared.writePendingChanges()
    }
}
