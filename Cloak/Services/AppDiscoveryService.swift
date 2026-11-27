import AppKit
import Foundation

struct InstalledAppInfo: Identifiable, Hashable {
    var id: String { path }
    let name: String
    let bundleIdentifier: String
    let path: String
    let isSystemProtected: Bool
    let isPinnedInDock: Bool
    let isRunning: Bool
    let dockLabel: String?
}

enum AppDiscoveryService {
    /// Scans all apps currently mounted on Dock: pinned (`persistent-apps`) in Dock order + running `.regular` apps.
    static func scanDockApps() -> [InstalledAppInfo] {
        let selfBundleID = Bundle.main.bundleIdentifier ?? "com.cloakapp.Cloak"
        let excludedBundleIDs: Set<String> = [selfBundleID, "com.apple.finder"]

        let runningApps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
        let runningBundleIDs = Set(runningApps.compactMap(\.bundleIdentifier))

        var results: [InstalledAppInfo] = []
        var seenPaths = Set<String>()

        // 1. Pinned Dock apps (preserving left-to-right Dock order)
        for entry in DockService.shared.persistentDockApps() {
            let normalized = URL(fileURLWithPath: entry.path).standardizedFileURL.path
            guard !seenPaths.contains(normalized) else { continue }
            if let info = inspectApp(
                at: normalized,
                isPinnedInDock: true,
                isRunning: runningBundleIDs.contains(entry.bundleIdentifier),
                dockLabel: entry.label
            ), !excludedBundleIDs.contains(info.bundleIdentifier) {
                seenPaths.insert(normalized)
                results.append(info)
            }
        }

        // 2. Currently running Dock apps not pinned in persistent-apps
        for app in runningApps {
            guard let bundleURL = app.bundleURL else { continue }
            let normalized = bundleURL.standardizedFileURL.path
            guard !seenPaths.contains(normalized) else { continue }
            if let info = inspectApp(
                at: normalized,
                isPinnedInDock: false,
                isRunning: true,
                dockLabel: nil
            ), !excludedBundleIDs.contains(info.bundleIdentifier) {
                seenPaths.insert(normalized)
                results.append(info)
            }
        }

        return results
    }

    static func scanInstalledApps() -> [InstalledAppInfo] {
        let fm = FileManager.default
        let searchDirs = [
            "/Applications",
            (NSHomeDirectory() as NSString).appendingPathComponent("Applications")
        ]

        let pinnedPaths = Set(DockService.shared.persistentDockApps().map {
            URL(fileURLWithPath: $0.path).standardizedFileURL.path
        })
        let runningBundleIDs = Set(
            NSWorkspace.shared.runningApplications
                .filter { $0.activationPolicy == .regular }
                .compactMap(\.bundleIdentifier)
        )

        var results: [InstalledAppInfo] = []
        var seenPaths = Set<String>()
        let selfBundleID = Bundle.main.bundleIdentifier ?? "com.cloakapp.Cloak"

        for dir in searchDirs {
            guard let contents = try? fm.contentsOfDirectory(atPath: dir) else { continue }
            for entry in contents where entry.hasSuffix(".app") {
                let fullPath = URL(fileURLWithPath: (dir as NSString).appendingPathComponent(entry)).standardizedFileURL.path
                guard !seenPaths.contains(fullPath) else { continue }
                seenPaths.insert(fullPath)

                if let info = inspectApp(
                    at: fullPath,
                    isPinnedInDock: pinnedPaths.contains(fullPath),
                    isRunning: nil,
                    dockLabel: nil,
                    runningBundleIDs: runningBundleIDs
                ), info.bundleIdentifier != selfBundleID {
                    results.append(info)
                }
            }
        }

        return results.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    static func inspectApp(
        at path: String,
        isPinnedInDock: Bool? = nil,
        isRunning: Bool? = nil,
        dockLabel: String? = nil,
        runningBundleIDs: Set<String>? = nil
    ) -> InstalledAppInfo? {
        let url = URL(fileURLWithPath: path).standardizedFileURL
        guard url.pathExtension.lowercased() == "app" else { return nil }

        let bundle = Bundle(url: url)
        let bundleID = bundle?.bundleIdentifier ?? ""
        let rawName = (bundle?.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (bundle?.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? url.deletingPathExtension().lastPathComponent
        let isProtected = url.path.hasPrefix("/System/")
        let pinned = isPinnedInDock ?? DockService.shared.isPinnedInDock(bundleID: bundleID, appPath: url.path)
        let running: Bool
        if let isRunning {
            running = isRunning
        } else if let runningBundleIDs {
            running = !bundleID.isEmpty && runningBundleIDs.contains(bundleID)
        } else {
            running = DisguiseEngine.shared.isAppRunning(bundleID: bundleID)
        }

        return InstalledAppInfo(
            name: rawName,
            bundleIdentifier: bundleID,
            path: url.path,
            isSystemProtected: isProtected,
            isPinnedInDock: pinned,
            isRunning: running,
            dockLabel: dockLabel
        )
    }
}
