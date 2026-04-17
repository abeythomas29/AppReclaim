import SwiftUI

struct SettingsView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Form {
            Section("Access") {
                Text("For the most complete scans, grant AppReclaim Full Disk Access in System Settings > Privacy & Security. The app will still work without it, but some containers, caches, and system-adjacent folders may be skipped.")
                Text("AppReclaim always uses a trash-first cleanup flow so removed items can still be recovered before you empty the Trash.")
            }

            Section("Safety Rules") {
                Label("App bundles and user support folders default to review mode.", systemImage: "checkmark.shield")
                Label("Caches, logs, and old installer files default to safe mode.", systemImage: "externaldrive.badge.checkmark")
                Label("High-risk developer or shared data stays in review mode.", systemImage: "exclamationmark.triangle")
            }

            Section("Current Snapshot") {
                LabeledContent("Installed apps", value: "\(appState.installedApps.count)")
                LabeledContent("Cleanup categories", value: "\(appState.cleanupCategories.count)")
                LabeledContent("History entries", value: "\(appState.history.count)")
            }
        }
        .formStyle(.grouped)
        .padding()
    }
}
