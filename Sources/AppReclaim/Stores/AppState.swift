import Foundation
import Observation

@Observable
@MainActor
final class AppState {
    var sidebarSelection: SidebarSection? = .home
    var installedApps: [InstalledApp] = []
    var selectedApp: InstalledApp?
    var appCleanupItems: [CleanupItem] = []
    var cleanupCategories: [CleanupCategory] = []
    var selectedCategory: CleanupCategory?
    var selectedCleanupIDs = Set<UUID>()
    var selectedCategoryCleanupIDs = Set<UUID>()
    var history: [CleanupActionRecord] = []
    var statusMessage = "Ready"
    var isLoadingApplications = false
    var isLoadingCleanup = false
    var isLoadingCleanupSizes = false
    var isLoadingCategories = false
    var lastErrorMessage: String?
    var hasLoadedApplications = false
    var hasLoadedCleanupCategories = false

    private let applicationScanner = ApplicationScanner()
    private let artifactResolver = ArtifactResolver()
    private let cleanupScanner = CleanupScanner()
    private let deletionEngine = DeletionEngine()
    private let historyStore = HistoryStore()

    init() {
        history = historyStore.load()
        Task {
            await refreshApplications(scanSelection: false)
        }
    }

    var totalTrackedAppSize: Int64 {
        installedApps.reduce(0) { $0 + $1.sizeInBytes }
    }

    var totalPotentialRecovery: Int64 {
        cleanupCategories.reduce(0) { $0 + $1.totalSizeInBytes }
    }

    var recentRecoveryTotal: Int64 {
        history.prefix(10).reduce(0) { $0 + $1.bytesRecovered }
    }

    var topCleanupCategories: [CleanupCategory] {
        cleanupCategories.sorted { $0.totalSizeInBytes > $1.totalSizeInBytes }
    }

    var topInstalledApps: [InstalledApp] {
        installedApps.sorted { $0.sizeInBytes > $1.sizeInBytes }
    }

    func showApplications() {
        sidebarSelection = .applications
        if !hasLoadedApplications {
            Task { await refreshApplications(scanSelection: false) }
        }
    }

    func showCleanup() {
        sidebarSelection = .cleanup
        if !hasLoadedCleanupCategories {
            Task { await refreshCleanupCategories() }
        }
    }

    func showHistory() {
        sidebarSelection = .history
    }

    func openAppFromDashboard(_ app: InstalledApp) {
        sidebarSelection = .applications
        if !hasLoadedApplications {
            Task {
                await refreshApplications(scanSelection: false)
                if let refreshed = installedApps.first(where: { $0.bundleURL == app.bundleURL }) {
                    selectApp(refreshed)
                } else {
                    selectApp(app)
                }
            }
            return
        }

        if let refreshed = installedApps.first(where: { $0.bundleURL == app.bundleURL }) {
            selectApp(refreshed)
        } else {
            selectApp(app)
        }
    }

    func openCleanupCategoryFromDashboard(_ category: CleanupCategory) {
        sidebarSelection = .cleanup
        if !hasLoadedCleanupCategories {
            Task {
                await refreshCleanupCategories()
                if let refreshed = cleanupCategories.first(where: { $0.title == category.title }) {
                    selectCategory(refreshed)
                } else {
                    selectCategory(category)
                }
            }
            return
        }

        if let refreshed = cleanupCategories.first(where: { $0.title == category.title }) {
            selectCategory(refreshed)
        } else {
            selectCategory(category)
        }
    }

    func refreshApplications(scanSelection: Bool = true) async {
        isLoadingApplications = true
        defer { isLoadingApplications = false }

        let apps = await Task.detached(priority: .userInitiated) {
            ApplicationScanner().scanInstalledApps(includeSizes: false)
        }.value

        hasLoadedApplications = true
        installedApps = apps
        if selectedApp == nil {
            selectedApp = apps.first
        } else if let selectedApp, let refreshed = apps.first(where: { $0.bundleURL == selectedApp.bundleURL }) {
            self.selectedApp = refreshed
        }

        if scanSelection, let selectedApp {
            await self.scanSelectedApp(selectedApp)
        } else {
            appCleanupItems = []
            selectedCleanupIDs.removeAll()
        }

        statusMessage = "Found \(apps.count) installed apps."
    }

    func selectApp(_ app: InstalledApp) {
        selectedApp = app
        selectedCleanupIDs.removeAll()
        Task { await scanSelectedApp(app) }
    }

    func scanSelectedApp(_ app: InstalledApp) async {
        isLoadingCleanup = true

        async let measuredAppTask: InstalledApp = Task.detached(priority: .userInitiated) {
            ApplicationScanner().measuredSize(for: app)
        }.value

        async let itemsTask: [CleanupItem] = Task.detached(priority: .userInitiated) {
            ArtifactResolver().relatedItems(for: app, includeSizes: false)
        }.value

        let measuredApp = await measuredAppTask
        let lightweightItems = await itemsTask

        selectedApp = measuredApp
        if let index = installedApps.firstIndex(where: { $0.id == measuredApp.id }) {
            installedApps[index] = measuredApp
        }

        appCleanupItems = lightweightItems
        selectedCleanupIDs = Set(lightweightItems.filter { $0.risk != .dangerous }.map(\.id))
        isLoadingCleanup = false

        guard !lightweightItems.isEmpty else {
            isLoadingCleanupSizes = false
            statusMessage = "Found no related items for \(measuredApp.name)."
            return
        }

        isLoadingCleanupSizes = true
        statusMessage = "Loaded \(lightweightItems.count) related items for \(measuredApp.name). Calculating sizes..."

        let selectedAppID = measuredApp.id
        Task {
            let sizedItems = await Task.detached(priority: .utility) {
                ArtifactResolver().measuredItems(from: lightweightItems)
            }.value

            guard self.selectedApp?.id == selectedAppID else { return }

            self.appCleanupItems = sizedItems.sorted { $0.sizeInBytes > $1.sizeInBytes }
            self.selectedCleanupIDs = Set(sizedItems.filter { $0.risk != .dangerous }.map(\.id))
            self.isLoadingCleanupSizes = false
            self.statusMessage = "Found \(sizedItems.count) related items for \(measuredApp.name)."
        }
    }

    func refreshCleanupCategories() async {
        isLoadingCategories = true
        defer { isLoadingCategories = false }

        let categories = await Task.detached(priority: .userInitiated) {
            CleanupScanner().scanCategories()
        }.value

        hasLoadedCleanupCategories = true
        cleanupCategories = categories
        if selectedCategory == nil {
            selectedCategory = categories.first
        } else if let selectedCategory, let refreshed = categories.first(where: { $0.title == selectedCategory.title }) {
            self.selectedCategory = refreshed
        }

        if let selectedCategory {
            selectedCategoryCleanupIDs = Set(selectedCategory.items.filter { $0.risk != .dangerous }.map(\.id))
        }

        statusMessage = categories.isEmpty
            ? "No cleanup categories found yet."
            : "Found \(categories.count) cleanup categories with \(totalPotentialRecovery.humanReadableSize) of potential recovery."
    }

    func selectCategory(_ category: CleanupCategory) {
        selectedCategory = category
        selectedCategoryCleanupIDs = Set(category.items.filter { $0.risk != .dangerous }.map(\.id))
    }

    func performAppCleanup() async {
        let items = appCleanupItems.filter { selectedCleanupIDs.contains($0.id) }
        await moveToTrash(items: items, title: selectedApp.map { "Uninstalled \($0.name)" } ?? "Removed selected items")
    }

    func performCategoryCleanup() async {
        guard let selectedCategory else { return }
        let items = selectedCategory.items.filter { selectedCategoryCleanupIDs.contains($0.id) }
        await moveToTrash(items: items, title: "Cleaned \(selectedCategory.title)")
    }

    private func moveToTrash(items: [CleanupItem], title: String) async {
        guard !items.isEmpty else {
            statusMessage = "Nothing selected for cleanup."
            return
        }

        do {
            let result = try await Task.detached(priority: .userInitiated) {
                try DeletionEngine().moveToTrash(items: items)
            }.value

            let record = CleanupActionRecord(
                id: UUID(),
                timestamp: Date(),
                title: title,
                bytesRecovered: result.totalBytes,
                itemCount: result.movedPaths.count,
                details: result.movedPaths
            )
            history.insert(record, at: 0)
            historyStore.save(history)
            statusMessage = "Moved \(result.movedPaths.count) items to Trash and recovered \(result.totalBytes.humanReadableSize)."

            await refreshApplications()
            await refreshCleanupCategories()
        } catch {
            lastErrorMessage = error.localizedDescription
            statusMessage = "Cleanup failed: \(error.localizedDescription)"
        }
    }
}
