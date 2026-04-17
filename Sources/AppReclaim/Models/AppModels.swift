import Foundation

enum SidebarSection: Hashable {
    case home
    case applications
    case cleanup
    case history
}

enum CleanupItemKind: String, Codable, CaseIterable, Hashable {
    case appBundle = "App Bundle"
    case applicationSupport = "Application Support"
    case cache = "Cache"
    case preference = "Preference"
    case savedState = "Saved State"
    case container = "Container"
    case groupContainer = "Group Container"
    case launchItem = "Launch Item"
    case log = "Log"
    case installer = "Installer"
    case developerData = "Developer Data"
    case downloads = "Downloads"
    case archive = "Archive"
    case unknown = "Other"
}

enum CleanupRisk: String, Codable, CaseIterable, Hashable {
    case safe = "Safe"
    case review = "Review"
    case dangerous = "Dangerous"
}

struct InstalledApp: Identifiable, Hashable {
    let id: UUID
    let name: String
    let bundleIdentifier: String?
    let bundleURL: URL
    let sizeInBytes: Int64
    let lastModified: Date?
    let source: String
}

struct CleanupItem: Identifiable, Hashable {
    let id: UUID
    let url: URL
    let kind: CleanupItemKind
    let risk: CleanupRisk
    let reason: String
    let sizeInBytes: Int64
    let appName: String?
    let appBundleIdentifier: String?
    let lastModified: Date?
}

struct CleanupCategory: Identifiable, Hashable {
    let id: UUID
    let title: String
    let subtitle: String
    let description: String
    let icon: String
    let totalSizeInBytes: Int64
    let items: [CleanupItem]
}

struct CleanupActionRecord: Identifiable, Codable, Hashable {
    let id: UUID
    let timestamp: Date
    let title: String
    let bytesRecovered: Int64
    let itemCount: Int
    let details: [String]
}
