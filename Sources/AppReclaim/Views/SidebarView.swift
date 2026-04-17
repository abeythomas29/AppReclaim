import SwiftUI

struct SidebarView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        List(selection: Binding(
            get: { appState.sidebarSelection },
            set: { appState.sidebarSelection = $0 }
        )) {
            Label("Home", systemImage: "house")
                .tag(SidebarSection.home)
            Label("Applications", systemImage: "app.badge")
                .tag(SidebarSection.applications)
            Label("Space Recovery", systemImage: "externaldrive.badge.plus")
                .tag(SidebarSection.cleanup)
            Label("History", systemImage: "clock.arrow.circlepath")
                .tag(SidebarSection.history)
        }
        .listStyle(.sidebar)
        .navigationTitle("AppReclaim")
    }
}
