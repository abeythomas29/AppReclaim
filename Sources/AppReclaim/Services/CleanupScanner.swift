import Foundation

struct CleanupScanner {
    func scanCategories() -> [CleanupCategory] {
        let home = FileManager.default.homeDirectoryForCurrentUser

        let downloadsItems = scanDownloads(at: home.appendingPathComponent("Downloads"))
        let cacheItems = scanLargeDirectories(
            in: home.appendingPathComponent("Library/Caches"),
            titleMatch: nil,
            kind: .cache,
            risk: .safe,
            reason: "Large cache folder that usually can be rebuilt by apps."
        )
        let developerItems = scanDeveloperData(home: home)
        let logItems = scanLargeDirectories(
            in: home.appendingPathComponent("Library/Logs"),
            titleMatch: nil,
            kind: .log,
            risk: .safe,
            reason: "Large log folder that is generally low-risk to clear."
        )
        let orphanItems = scanOrphanApplicationSupport(home: home)

        return [
            makeCategory(
                title: "Installers in Downloads",
                subtitle: "Old DMGs, PKGs, and ZIP installers",
                description: "Setup files are frequently left behind after app installation and can reclaim space quickly.",
                icon: "square.and.arrow.down.on.square",
                items: downloadsItems
            ),
            makeCategory(
                title: "Large App Caches",
                subtitle: "Reclaim rebuildable app cache data",
                description: "These folders often grow silently and are among the safest cleanup wins.",
                icon: "internaldrive",
                items: cacheItems
            ),
            makeCategory(
                title: "Developer Storage",
                subtitle: "Xcode, simulators, and build artifacts",
                description: "Developer machines often lose the most space to DerivedData, Archives, and simulator support files.",
                icon: "hammer",
                items: developerItems
            ),
            makeCategory(
                title: "Large Logs",
                subtitle: "Old logs and crash traces",
                description: "Large log folders rarely need to remain forever and can be cleaned conservatively.",
                icon: "doc.text.magnifyingglass",
                items: logItems
            ),
            makeCategory(
                title: "Potential Orphans",
                subtitle: "Support folders whose apps are no longer installed",
                description: "These look like app leftovers that no longer have a matching installed application bundle.",
                icon: "shippingbox",
                items: orphanItems
            )
        ]
        .filter { !$0.items.isEmpty }
    }

    private func scanDownloads(at url: URL) -> [CleanupItem] {
        let files = FileSystemHelpers.files(at: url, matching: ["dmg", "pkg", "zip"])
        return files.compactMap { file in
            let modified = FileSystemHelpers.modificationDate(for: file)
            let isOld = modified.map { Date().timeIntervalSince($0) > 14 * 24 * 60 * 60 } ?? true
            guard isOld else { return nil }

            return CleanupItem(
                id: UUID(),
                url: file,
                kind: .downloads,
                risk: .safe,
                reason: "Installer file in Downloads older than two weeks.",
                sizeInBytes: FileSystemHelpers.itemSize(at: file),
                appName: nil,
                appBundleIdentifier: nil,
                lastModified: modified
            )
        }
        .sorted { $0.sizeInBytes > $1.sizeInBytes }
    }

    private func scanLargeDirectories(
        in url: URL,
        titleMatch: String?,
        kind: CleanupItemKind,
        risk: CleanupRisk,
        reason: String
    ) -> [CleanupItem] {
        FileSystemHelpers.subdirectories(at: url).compactMap { folder in
            guard titleMatch == nil || folder.lastPathComponent.localizedCaseInsensitiveContains(titleMatch!) else {
                return nil
            }
            let size = FileSystemHelpers.itemSize(at: folder)
            guard size > 250_000_000 else { return nil }
            return CleanupItem(
                id: UUID(),
                url: folder,
                kind: kind,
                risk: risk,
                reason: reason,
                sizeInBytes: size,
                appName: nil,
                appBundleIdentifier: nil,
                lastModified: FileSystemHelpers.modificationDate(for: folder)
            )
        }
        .sorted { $0.sizeInBytes > $1.sizeInBytes }
    }

    private func scanDeveloperData(home: URL) -> [CleanupItem] {
        let targets: [(URL, String)] = [
            (home.appendingPathComponent("Library/Developer/Xcode/DerivedData"), "Xcode DerivedData can be rebuilt safely."),
            (home.appendingPathComponent("Library/Developer/Xcode/Archives"), "Old Xcode archives can consume many gigabytes."),
            (home.appendingPathComponent("Library/Developer/CoreSimulator/Devices"), "Simulator device data is large and should be reviewed carefully."),
            (home.appendingPathComponent(".swiftpm"), "Swift Package caches and metadata can grow over time.")
        ]

        return targets.compactMap { location, reason in
            let size = FileSystemHelpers.itemSize(at: location)
            guard size > 200_000_000 else { return nil }
            return CleanupItem(
                id: UUID(),
                url: location,
                kind: .developerData,
                risk: location.lastPathComponent == "Devices" ? .review : .safe,
                reason: reason,
                sizeInBytes: size,
                appName: nil,
                appBundleIdentifier: nil,
                lastModified: FileSystemHelpers.modificationDate(for: location)
            )
        }
        .sorted { $0.sizeInBytes > $1.sizeInBytes }
    }

    private func scanOrphanApplicationSupport(home: URL) -> [CleanupItem] {
        let appNames = Set(ApplicationScanner().scanInstalledApps().map { $0.name.lowercased() })
        let supportURL = home.appendingPathComponent("Library/Application Support")

        return FileSystemHelpers.subdirectories(at: supportURL).compactMap { folder in
            let name = folder.lastPathComponent.lowercased()
            guard !appNames.contains(name) else { return nil }
            let size = FileSystemHelpers.itemSize(at: folder)
            guard size > 300_000_000 else { return nil }
            return CleanupItem(
                id: UUID(),
                url: folder,
                kind: .applicationSupport,
                risk: .review,
                reason: "Large support folder without a direct match in current Applications folders.",
                sizeInBytes: size,
                appName: nil,
                appBundleIdentifier: nil,
                lastModified: FileSystemHelpers.modificationDate(for: folder)
            )
        }
        .sorted { $0.sizeInBytes > $1.sizeInBytes }
    }

    private func makeCategory(
        title: String,
        subtitle: String,
        description: String,
        icon: String,
        items: [CleanupItem]
    ) -> CleanupCategory {
        CleanupCategory(
            id: UUID(),
            title: title,
            subtitle: subtitle,
            description: description,
            icon: icon,
            totalSizeInBytes: items.reduce(0) { $0 + $1.sizeInBytes },
            items: items
        )
    }
}
