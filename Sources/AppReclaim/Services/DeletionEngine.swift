import AppKit
import Foundation

struct DeletionResult {
    let movedPaths: [String]
    let totalBytes: Int64
}

enum DeletionEngineError: LocalizedError {
    case failedToMove(path: String, reason: String)

    var errorDescription: String? {
        switch self {
        case let .failedToMove(path, reason):
            return "\(URL(fileURLWithPath: path).lastPathComponent) could not be moved to Trash. \(reason)"
        }
    }
}

struct DeletionEngine {
    func moveToTrash(items: [CleanupItem]) throws -> DeletionResult {
        var movedPaths: [String] = []
        var totalBytes: Int64 = 0

        for item in items {
            guard FileManager.default.fileExists(atPath: item.url.path) else { continue }

            if item.url.pathExtension == "app" {
                terminateRunningAppIfNeeded(at: item.url)
            }

            do {
                let finalPath = try trashUsingFileManager(item.url)
                movedPaths.append(finalPath)
                totalBytes += item.sizeInBytes
                continue
            } catch {
                do {
                    try trashUsingFinder(item.url)
                    movedPaths.append(item.url.path)
                    totalBytes += item.sizeInBytes
                    continue
                } catch {
                    do {
                        let finalPath = try trashUsingAdministratorPrivileges(item.url)
                        movedPaths.append(finalPath)
                        totalBytes += item.sizeInBytes
                        continue
                    } catch {
                        let reason = (error as NSError).localizedDescription
                        throw DeletionEngineError.failedToMove(path: item.url.path, reason: reason)
                    }
                }
            }
        }

        return DeletionResult(movedPaths: movedPaths, totalBytes: totalBytes)
    }

    private func trashUsingFileManager(_ url: URL) throws -> String {
        var resultingURL: NSURL?
        try FileManager.default.trashItem(at: url, resultingItemURL: &resultingURL)
        return resultingURL?.path ?? url.path
    }

    private func terminateRunningAppIfNeeded(at appURL: URL) {
        guard let bundleIdentifier = Bundle(url: appURL)?.bundleIdentifier else { return }

        let runningApps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)
        guard !runningApps.isEmpty else { return }

        for app in runningApps {
            app.terminate()
        }

        let deadline = Date().addingTimeInterval(5)
        while Date() < deadline {
            let stillRunning = NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier)
            if stillRunning.isEmpty {
                return
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }

        for app in NSRunningApplication.runningApplications(withBundleIdentifier: bundleIdentifier) {
            app.forceTerminate()
        }
    }

    private func trashUsingFinder(_ url: URL) throws {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = [
            "-e",
            "tell application \"Finder\" to delete POSIX file \(appleScriptString(url.path))"
        ]

        let errorPipe = Pipe()
        process.standardError = errorPipe
        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let data = errorPipe.fileHandleForReading.readDataToEndOfFile()
            let message = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            throw DeletionEngineError.failedToMove(
                path: url.path,
                reason: message?.isEmpty == false ? message! : "Finder could not move the item."
            )
        }
    }

    private func trashUsingAdministratorPrivileges(_ url: URL) throws -> String {
        let userTrash = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".Trash")
        let destination = uniqueTrashDestination(for: url, trashDirectory: userTrash)
        let shellCommand = [
            "mkdir -p", shellQuoted(userTrash.path), "&&",
            "mv", shellQuoted(url.path), shellQuoted(destination.path)
        ].joined(separator: " ")

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = [
            "-e",
            "do shell script \(appleScriptString(shellCommand)) with administrator privileges"
        ]

        let outputPipe = Pipe()
        let errorPipe = Pipe()
        process.standardOutput = outputPipe
        process.standardError = errorPipe
        try process.run()
        process.waitUntilExit()

        guard process.terminationStatus == 0 else {
            let data = errorPipe.fileHandleForReading.readDataToEndOfFile()
            let message = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
            throw DeletionEngineError.failedToMove(
                path: url.path,
                reason: message?.isEmpty == false ? message! : "Administrator-authorized move to Trash failed."
            )
        }

        return destination.path
    }

    private func uniqueTrashDestination(for url: URL, trashDirectory: URL) -> URL {
        let fm = FileManager.default
        let baseName = url.deletingPathExtension().lastPathComponent
        let pathExtension = url.pathExtension
        var candidate = trashDirectory.appendingPathComponent(url.lastPathComponent)
        var counter = 1

        while fm.fileExists(atPath: candidate.path) {
            let name = "\(baseName) \(counter)"
            let filename = pathExtension.isEmpty ? name : "\(name).\(pathExtension)"
            candidate = trashDirectory.appendingPathComponent(filename)
            counter += 1
        }

        return candidate
    }

    private func shellQuoted(_ value: String) -> String {
        "'\(value.replacingOccurrences(of: "'", with: "'\\''"))'"
    }

    private func appleScriptString(_ value: String) -> String {
        let escaped = value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"\(escaped)\""
    }
}
