import Foundation

struct DockPersistentEntry {
    let label: String
    let bundleIdentifier: String
    let path: String
}

final class DockService {
    static let shared = DockService()

    private let dockPlistURL: URL

    private init() {
        self.dockPlistURL = URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent("Library/Preferences/com.apple.dock.plist")
    }

    /// Returns all apps pinned in Dock (`persistent-apps`) in their exact Dock order.
    func persistentDockApps() -> [DockPersistentEntry] {
        guard let plist = readDockPlist(),
              let persistentApps = plist["persistent-apps"] as? [[String: Any]] else {
            return []
        }

        var entries: [DockPersistentEntry] = []
        for entry in persistentApps {
            guard let tileData = entry["tile-data"] as? [String: Any],
                  let fileData = tileData["file-data"] as? [String: Any],
                  let urlString = fileData["_CFURLString"] as? String,
                  let url = URL(string: urlString) else {
                continue
            }
            let cleanPath = url.standardizedFileURL.path
            guard FileManager.default.fileExists(atPath: cleanPath) else { continue }
            let label = (tileData["file-label"] as? String) ?? url.deletingPathExtension().lastPathComponent
            let bundleID = (tileData["bundle-identifier"] as? String) ?? ""
            entries.append(DockPersistentEntry(label: label, bundleIdentifier: bundleID, path: cleanPath))
        }
        return entries
    }

    func isPinnedInDock(bundleID: String, appPath: String) -> Bool {
        guard let plist = readDockPlist(),
              let persistentApps = plist["persistent-apps"] as? [[String: Any]] else {
            return false
        }
        return findTileIndex(in: persistentApps, bundleID: bundleID, appPath: appPath) != nil
    }

    @discardableResult
    func setDockLabel(bundleID: String, appPath: String, newLabel: String) -> (updated: Bool, previousLabel: String?) {
        guard var plist = readDockPlist(),
              var persistentApps = plist["persistent-apps"] as? [[String: Any]],
              let idx = findTileIndex(in: persistentApps, bundleID: bundleID, appPath: appPath),
              var tile = persistentApps[idx] as? [String: Any],
              var tileData = tile["tile-data"] as? [String: Any] else {
            return (false, nil)
        }

        let previousLabel = tileData["file-label"] as? String
        tileData["file-label"] = newLabel
        tile["tile-data"] = tileData
        persistentApps[idx] = tile
        plist["persistent-apps"] = persistentApps

        let success = writeDockPlist(plist)
        return (success, previousLabel)
    }

    @discardableResult
    func restoreDockLabel(bundleID: String, appPath: String, originalLabel: String) -> Bool {
        setDockLabel(bundleID: bundleID, appPath: appPath, newLabel: originalLabel).updated
    }

    func refreshDock() {
        clearDockIconCache()

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        task.arguments = ["Dock"]
        try? task.run()
        task.waitUntilExit()
    }

    /// Removes the user's Dock icon cache so Dock reloads updated custom bundle icons immediately.
    func clearDockIconCache() {
        guard let cacheDir = darwinUserCacheDirectory() else { return }
        let fm = FileManager.default
        let dockIconCache = cacheDir.appendingPathComponent("com.apple.dock.iconcache")
        if fm.fileExists(atPath: dockIconCache.path) {
            try? fm.removeItem(at: dockIconCache)
        }
    }

    private func darwinUserCacheDirectory() -> URL? {
        let length = confstr(_CS_DARWIN_USER_CACHE_DIR, nil, 0)
        guard length > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: length)
        let written = confstr(_CS_DARWIN_USER_CACHE_DIR, &buffer, length)
        guard written > 0 else { return nil }
        let path = String(cString: buffer)
        return URL(fileURLWithPath: path, isDirectory: true)
    }

    // MARK: - Helpers

    private func readDockPlist() -> [String: Any]? {
        guard let data = try? Data(contentsOf: dockPlistURL),
              let object = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let dict = object as? [String: Any] else {
            return nil
        }
        return dict
    }

    private func writeDockPlist(_ dict: [String: Any]) -> Bool {
        guard let data = try? PropertyListSerialization.data(fromPropertyList: dict, format: .binary, options: 0) else {
            return false
        }
        do {
            try data.write(to: dockPlistURL, options: [.atomic])
            return true
        } catch {
            return false
        }
    }

    private func findTileIndex(in apps: [[String: Any]], bundleID: String, appPath: String) -> Int? {
        let normalizedTarget = normalizePath(appPath)

        for (index, entry) in apps.enumerated() {
            guard let tileData = entry["tile-data"] as? [String: Any] else { continue }

            if let entryBundleID = tileData["bundle-identifier"] as? String,
               !bundleID.isEmpty,
               entryBundleID.caseInsensitiveCompare(bundleID) == .orderedSame {
                return index
            }

            if let fileData = tileData["file-data"] as? [String: Any],
               let urlString = fileData["_CFURLString"] as? String,
               let url = URL(string: urlString) {
                if normalizePath(url.path) == normalizedTarget {
                    return index
                }
            }
        }
        return nil
    }

    private func normalizePath(_ path: String) -> String {
        URL(fileURLWithPath: path).standardizedFileURL.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
    }
}
