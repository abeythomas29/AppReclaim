import SwiftUI

struct CleanupCategoriesView: View {
    @Environment(AppState.self) private var appState
    @State private var showConfirmation = false

    var body: some View {
        VStack(spacing: 0) {
            PageHeaderView(
                eyebrow: "Space Recovery",
                title: "Recover storage with guided cleanup",
                description: "These categories group the most common reclaimable files so users can understand where space is going before deleting anything."
            )

            HSplitView {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Cleanup Categories")
                            .font(.title3.weight(.semibold))
                        Spacer()
                        if appState.isLoadingCategories {
                            ProgressView()
                                .controlSize(.small)
                        }
                    }

                    Text("Pick a category to review the safest space wins first, then inspect the selected paths before moving them to Trash.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    List(appState.cleanupCategories, selection: Binding(
                        get: { appState.selectedCategory?.id },
                        set: { selectedID in
                            guard let selectedID,
                                  let category = appState.cleanupCategories.first(where: { $0.id == selectedID }) else { return }
                            appState.selectCategory(category)
                        }
                    )) { category in
                        VStack(alignment: .leading, spacing: 4) {
                            Label(category.title, systemImage: category.icon)
                                .font(.headline)
                            Text("\(category.totalSizeInBytes.humanReadableSize)  •  \(category.items.count) items")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .tag(category.id)
                    }
                    .overlay {
                        if appState.cleanupCategories.isEmpty {
                            ContentUnavailableView(
                                "No Cleanup Categories Yet",
                                systemImage: "externaldrive.badge.questionmark",
                                description: Text("Run a cleanup scan again after using the Mac for a while, or grant deeper disk access for broader results.")
                            )
                        }
                    }
                }
                .padding(20)
                .frame(minWidth: 340)

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if let category = appState.selectedCategory {
                            Text(category.title)
                                .font(.largeTitle)
                                .bold()
                            Text(category.description)
                                .foregroundStyle(.secondary)

                            HStack {
                                summaryChip(title: "Potential Recovery", value: category.totalSizeInBytes.humanReadableSize)
                                summaryChip(title: "Items", value: "\(category.items.count)")
                                summaryChip(title: "Selected", value: selectedBytes.humanReadableSize)
                            }

                            Text("Use Select Safe Items for the lowest-risk cleanup pass. Review items are still useful, but they deserve a quick manual check before removal.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            HStack {
                                Button("Select Safe Items") {
                                    appState.selectedCategoryCleanupIDs = Set(category.items.filter { $0.risk == .safe }.map(\.id))
                                }
                                Spacer()
                                Button("Move Selected to Trash", role: .destructive) {
                                    showConfirmation = true
                                }
                                .buttonStyle(.borderedProminent)
                            }

                            ForEach(category.items) { item in
                                CleanupItemRow(
                                    item: item,
                                    isSelected: appState.selectedCategoryCleanupIDs.contains(item.id),
                                    toggle: { isSelected in
                                        if isSelected {
                                            appState.selectedCategoryCleanupIDs.insert(item.id)
                                        } else {
                                            appState.selectedCategoryCleanupIDs.remove(item.id)
                                        }
                                    }
                                )
                            }
                        } else {
                            ContentUnavailableView("No Cleanup Category", systemImage: "trash.slash", description: Text("Refresh the cleanup scan to populate reclaimable storage categories."))
                        }
                    }
                    .padding(24)
                }
                .frame(minWidth: 700)
            }
        }
        .confirmationDialog("Move selected items to Trash?", isPresented: $showConfirmation, titleVisibility: .visible) {
            Button("Move to Trash", role: .destructive) {
                Task { await appState.performCategoryCleanup() }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("AppReclaim will move the selected reclaimable items to Trash so you can restore them if necessary.")
        }
    }

    private var selectedBytes: Int64 {
        guard let category = appState.selectedCategory else { return 0 }
        return category.items
            .filter { appState.selectedCategoryCleanupIDs.contains($0.id) }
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
