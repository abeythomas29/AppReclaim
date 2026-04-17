import AppKit
import SwiftUI

@main
struct AppReclaimApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var appState = AppState()

    var body: some Scene {
        WindowGroup("AppReclaim") {
            RootView()
                .environment(appState)
                .frame(minWidth: 1100, minHeight: 720)
        }
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Refresh Applications") {
                    Task { await appState.refreshApplications() }
                }
                .keyboardShortcut("r")

                Button("Refresh Cleanup Categories") {
                    Task { await appState.refreshCleanupCategories() }
                }
                .keyboardShortcut("r", modifiers: [.command, .shift])
            }
        }

        Settings {
            SettingsView()
                .environment(appState)
                .frame(width: 620, height: 500)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}
