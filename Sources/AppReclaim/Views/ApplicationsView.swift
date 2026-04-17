import SwiftUI

struct ApplicationsView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        VStack(spacing: 0) {
            PageHeaderView(
                eyebrow: "App Uninstall",
                title: "Review one app at a time",
                description: "Choose an application on the left, review the files AppReclaim found, and move only the items you trust to Trash."
            )

            HSplitView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Installed Applications")
                            .font(.title3.weight(.semibold))
                        Spacer()
                        if appState.isLoadingApplications {
                            ProgressView()
                                .controlSize(.small)
                        }
                    }

                    Text("Start by selecting an app. AppReclaim will search for matching support files, caches, settings, and installers.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    List(appState.installedApps, selection: Binding(
                        get: { appState.selectedApp?.id },
                        set: { selectedID in
                            guard let selectedID,
                                  let app = appState.installedApps.first(where: { $0.id == selectedID }) else { return }
                            appState.selectApp(app)
                        }
                    )) { app in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(app.name)
                                .font(.headline)
                                .lineLimit(1)
                            Text(app.sizeInBytes > 0 ? "\(app.sizeInBytes.humanReadableSize)  •  \(app.source)" : "Click to analyze  •  \(app.source)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .tag(app.id)
                    }
                    .overlay {
                        if appState.installedApps.isEmpty && !appState.isLoadingApplications {
                            ContentUnavailableView(
                                "No Applications Found",
                                systemImage: "app.dashed",
                                description: Text("Refresh the scan or grant broader access in Settings if your app folders are not showing up yet.")
                            )
                        }
                    }
                }
                .padding(20)
                .frame(minWidth: 340)

                AppCleanupDetailView()
                    .frame(minWidth: 700)
            }
        }
    }
}
