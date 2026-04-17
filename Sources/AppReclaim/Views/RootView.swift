import SwiftUI

struct RootView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        NavigationSplitView {
            SidebarView()
        } detail: {
            Group {
                switch appState.sidebarSelection ?? .home {
                case .home:
                    HomeView()
                case .applications:
                    ApplicationsView()
                case .cleanup:
                    CleanupCategoriesView()
                case .history:
                    HistoryView()
                }
            }
        }
        .navigationSplitViewStyle(.balanced)
        .toolbar {
            ToolbarItemGroup {
                Button {
                    appState.sidebarSelection = .home
                } label: {
                    Label("Home", systemImage: "house")
                }
                .help("Return to the AppReclaim dashboard.")

                Button {
                    appState.showApplications()
                } label: {
                    Label("Review Apps", systemImage: "app.badge")
                }
                .help("Open the Applications view to inspect one app and its related files.")

                Button {
                    appState.showCleanup()
                } label: {
                    Label("Recover Space", systemImage: "externaldrive.badge.plus")
                }
                .help("Open Space Recovery to review caches, installers, logs, and other reclaimable storage.")

                Button {
                    Task { await appState.refreshApplications(scanSelection: false) }
                } label: {
                    Label("Refresh Apps", systemImage: "arrow.clockwise")
                }
                .help("Refresh the installed apps list without rescanning every app in detail.")

                Button {
                    Task { await appState.refreshCleanupCategories() }
                } label: {
                    Label("Refresh Cleanup", systemImage: "internaldrive")
                }
                .help("Run a cleanup scan to refresh storage-recovery categories.")
            }
        }
        .overlay(alignment: .bottomLeading) {
            Text(appState.statusMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.regularMaterial, in: Capsule())
                .padding()
        }
        .alert("Cleanup Error", isPresented: .constant(appState.lastErrorMessage != nil), actions: {
            Button("OK") { appState.lastErrorMessage = nil }
        }, message: {
            Text(appState.lastErrorMessage ?? "")
        })
    }
}
