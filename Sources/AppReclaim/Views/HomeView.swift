import SwiftUI

struct HomeView: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                hero

                LazyVGrid(columns: [
                    GridItem(.flexible(minimum: 220), spacing: 16),
                    GridItem(.flexible(minimum: 220), spacing: 16),
                    GridItem(.flexible(minimum: 220), spacing: 16)
                ], spacing: 16) {
                    StatCard(
                        title: "Installed Apps",
                        value: "\(appState.installedApps.count)",
                        caption: "Scanned across your Applications folders",
                        icon: "app.connected.to.app.below.fill",
                        action: appState.showApplications
                    )
                    StatCard(
                        title: "Potential Recovery",
                        value: appState.totalPotentialRecovery.humanReadableSize,
                        caption: "Current space AppReclaim can help review",
                        icon: "internaldrive.fill",
                        action: appState.showCleanup
                    )
                    StatCard(
                        title: "Recovered So Far",
                        value: appState.recentRecoveryTotal.humanReadableSize,
                        caption: "From your recent cleanup history",
                        icon: "sparkles",
                        action: appState.showHistory
                    )
                }

                Text("Start Here")
                    .font(.title2.weight(.semibold))

                HStack(alignment: .top, spacing: 16) {
                    ActionCard(
                        title: "Review an App",
                        description: "Find an app and inspect its leftover files before uninstalling it.",
                        buttonTitle: "Open Applications",
                        icon: "app.badge",
                        tint: .teal,
                        action: appState.showApplications
                    )
                    ActionCard(
                        title: "Recover Space",
                        description: "See the biggest cleanup categories first, like caches, installers, and developer data.",
                        buttonTitle: "Open Space Recovery",
                        icon: "externaldrive.badge.plus",
                        tint: .green,
                        action: appState.showCleanup
                    )
                    ActionCard(
                        title: "Check Recent Activity",
                        description: "Review what has already been moved to Trash and how much storage was recovered.",
                        buttonTitle: "Open History",
                        icon: "clock.arrow.circlepath",
                        tint: .orange,
                        action: appState.showHistory
                    )
                }

                HStack(alignment: .top, spacing: 16) {
                    infoPanel(
                        title: "How AppReclaim Works",
                        items: [
                            "1. Scan installed apps and cleanup categories.",
                            "2. Review suggested files with Safe and Review labels.",
                            "3. Move selected items to Trash so they can still be recovered."
                        ]
                    )
                    infoPanel(
                        title: "Safety First",
                        items: [
                            "Nothing is permanently deleted by default.",
                            "Paths are shown before removal so users can inspect them.",
                            "Review items stay visible for manual confirmation."
                        ]
                    )
                }

                HStack(alignment: .top, spacing: 16) {
                    candidatePanel
                    categoryPanel
                }
            }
            .padding(28)
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("AppReclaim")
                .font(.system(size: 34, weight: .bold, design: .rounded))
            Text("Uninstall apps cleanly and recover wasted disk space without guessing what is safe to remove.")
                .font(.title3)
                .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button("Review Apps") { appState.showApplications() }
                    .buttonStyle(.borderedProminent)
                Button("Recover Space") { appState.showCleanup() }
                    .buttonStyle(.bordered)
                Button("Refresh Scans") {
                    Task {
                        await appState.refreshApplications(scanSelection: false)
                        await appState.refreshCleanupCategories()
                    }
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [Color.teal.opacity(0.18), Color.green.opacity(0.12)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24)
        )
    }

    private var candidatePanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Largest Installed Apps")
                .font(.title3.weight(.semibold))
            Text("Good candidates to review when you're trying to reclaim space.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if appState.topInstalledApps.isEmpty {
                Text("App scan results will appear here.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(appState.topInstalledApps.prefix(5)) { app in
                    Button {
                        appState.openAppFromDashboard(app)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(app.name)
                                    .font(.headline)
                                Text(app.source)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text(app.sizeInBytes.humanReadableSize)
                                .font(.headline)
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .contentShape(Rectangle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    private var categoryPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Top Cleanup Categories")
                .font(.title3.weight(.semibold))
            Text("These are the current biggest storage opportunities AppReclaim has found.")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if appState.topCleanupCategories.isEmpty {
                Text("Cleanup scan results will appear here.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(appState.topCleanupCategories.prefix(5)) { category in
                    Button {
                        appState.openCleanupCategoryFromDashboard(category)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(category.title)
                                    .font(.headline)
                                Text(category.subtitle)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(category.totalSizeInBytes.humanReadableSize)
                                .font(.headline)
                        }
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.plain)
                    .contentShape(Rectangle())
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    private func infoPanel(title: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.title3.weight(.semibold))
            ForEach(items, id: \.self) { item in
                Text(item)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
}
