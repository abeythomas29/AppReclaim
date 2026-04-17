import Foundation

struct ApplicationScanner {
    func scanInstalledApps(includeSizes: Bool = false) -> [InstalledApp] {
        let roots = [
            URL(fileURLWithPath: "/Applications"),
            FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications")
        ]

        let apps = roots.flatMap { scanApps(in: $0, includeSizes: includeSizes) }
        return apps.sorted { lhs, rhs in
            lhs.name.localizedCaseInsensitiveCompare(rhs.name) == .orderedAscending
        }
    }

    func measuredSize(for app: InstalledApp) -> InstalledApp {
        InstalledApp(
            id: app.id,
            name: app.name,
            bundleIdentifier: app.bundleIdentifier,
            bundleURL: app.bundleURL,
            sizeInBytes: FileSystemHelpers.itemSize(at: app.bundleURL),
            lastModified: app.lastModified,
            source: app.source
        )
    }

    private func scanApps(in directory: URL, includeSizes: Bool) -> [InstalledApp] {
        guard let contents = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        return contents.compactMap { candidate in
            guard candidate.pathExtension == "app" else { return nil }

            let bundle = Bundle(url: candidate)
            let info = bundle?.infoDictionary ?? [:]
            let appName = info["CFBundleDisplayName"] as? String
                ?? info["CFBundleName"] as? String
                ?? candidate.deletingPathExtension().lastPathComponent

            return InstalledApp(
                id: UUID(),
                name: appName,
                bundleIdentifier: bundle?.bundleIdentifier,
                bundleURL: candidate,
                sizeInBytes: includeSizes ? FileSystemHelpers.itemSize(at: candidate) : 0,
                lastModified: FileSystemHelpers.modificationDate(for: candidate),
                source: directory.path
            )
        }
    }
}
