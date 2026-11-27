import Foundation

struct CloakedAppItem: Identifiable, Codable, Equatable {
    let id: UUID
    var bundleIdentifier: String
    var originalPath: String
    var currentPath: String
    var originalName: String
    var originalDockLabel: String?
    var disguiseName: String
    var presetID: String
    var customIconFilename: String?
    var isCloaked: Bool
    var hideWindowWhenCloaked: Bool
    var lastError: String?

    init(
        id: UUID = UUID(),
        bundleIdentifier: String,
        originalPath: String,
        originalName: String,
        disguiseName: String = "备忘录",
        presetID: String = "notes",
        customIconFilename: String? = nil,
        isCloaked: Bool = false,
        hideWindowWhenCloaked: Bool = false
    ) {
        self.id = id
        self.bundleIdentifier = bundleIdentifier
        self.originalPath = originalPath
        self.currentPath = originalPath
        self.originalName = originalName
        self.originalDockLabel = nil
        self.disguiseName = disguiseName
        self.presetID = presetID
        self.customIconFilename = customIconFilename
        self.isCloaked = isCloaked
        self.hideWindowWhenCloaked = hideWindowWhenCloaked
        self.lastError = nil
    }

    var isSystemProtected: Bool {
        originalPath.hasPrefix("/System/")
    }

    var appExistsOnDisk: Bool {
        FileManager.default.fileExists(atPath: currentPath) || FileManager.default.fileExists(atPath: originalPath)
    }

    var activePath: String {
        if FileManager.default.fileExists(atPath: currentPath) {
            return currentPath
        }
        return originalPath
    }
}
