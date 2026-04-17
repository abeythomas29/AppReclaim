import SwiftUI

struct AppCleanupDetailView: View {
    @Environment(AppState.self) private var appState
    @State private var showConfirmation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let app = appState.selectedApp {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(app.name)
                            .font(.largeTitle)
                            .bold()
                        Text(app.bundleIdentifier ?? "No bundle identifier found")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        HStack {
                            summaryChip(title: "App Size", value: app.sizeInBytes.humanReadableSize)
                            summaryChip(title: "Related Items", value: "\(appState.appCleanupItems.count)")
                            summaryChip(title: "Selected", value: selectedBytes.humanReadableSize)
                        }

                        Text("Review the suggested files below. Items marked Safe are usually recoverable clutter, while Review items deserve a quick path check before you remove them.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Button("Select Safe Items") {
                            appState.selectedCleanupIDs = Set(appState.appCleanupItems.filter { $0.risk == .safe || $0.kind == .appBundle || $0.kind == .installer }.map(\.id))
                        }
                        Button("Reveal App in Finder") {
                            NSWorkspace.shared.activateFileViewerSelecting([app.bundleURL])
                        }
                        Spacer()
                        Button("Move Selected to Trash", role: .destructive) {
                            showConfirmation = true
                        }
                        .buttonStyle(.borderedProminent)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Uninstall Review")
                            .font(.title2)
                            .bold()

                        if appState.isLoadingCleanup {
                            ProgressView("Scanning related files...")
                                .padding(.vertical, 24)
                        } else if appState.appCleanupItems.isEmpty {
                            ContentUnavailableView(
                                "No Related Files Found",
                                systemImage: "checkmark.circle",
                                description: Text("This app looks clean so far. Try rescanning later or grant Full Disk Access for deeper results.")
                            )
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                        } else {
                            ForEach(appState.appCleanupItems) { item in
                                CleanupItemRow(
                                    item: item,
                                    isSelected: appState.selectedCleanupIDs.contains(item.id),
                                    toggle: { isSelected in
                                        if isSelected {
                                            appState.selectedCleanupIDs.insert(item.id)
                                        } else {
                                            appState.selectedCleanupIDs.remove(item.id)
                                        }
                                    }
                                )
                            }
                        }
                    }
                } else {
                    ContentUnavailableView("No App Selected", systemImage: "app.dashed", description: Text("Choose an application from the list to review its uninstallable files and safe cleanup suggestions."))
                }
            }
            .padding(24)
        }
        .confirmationDialog("Move selected items to Trash?", isPresented: $showConfirmation, titleVisibility: .visible) {
            Button("Move to Trash", role: .destructive) {
                Task { await appState.performAppCleanup() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("AppReclaim will move the selected app bundle and matched support files to Trash so they can be restored if needed.")
        }
    }

    private var selectedBytes: Int64 {
        appState.appCleanupItems
            .filter { appState.selectedCleanupIDs.contains($0.id) }
            .reduce(0) { $0 + $1.sizeInBytes }
    }

    private func summaryChip(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}
