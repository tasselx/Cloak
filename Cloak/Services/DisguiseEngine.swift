import AppKit
import Foundation

struct DisguiseOperationResult {
    var updatedItem: CloakedAppItem
    var success: Bool
    var message: String
}

final class DisguiseEngine {
    static let shared = DisguiseEngine()

    private let workspace = NSWorkspace.shared
    private let dockService = DockService.shared

    private init() {}

    func cloak(item: CloakedAppItem, refreshDock: Bool = true) -> DisguiseOperationResult {
        var mutable = item
        let path = mutable.activePath

        guard FileManager.default.fileExists(atPath: path) else {
            mutable.lastError = "未找到应用文件，请确认应用路径是否已移动。"
            return DisguiseOperationResult(updatedItem: mutable, success: false, message: mutable.lastError!)
        }

        if mutable.isSystemProtected {
            mutable.lastError = "系统内置应用受 macOS SIP 保护，无法直接替换图标。"
            return DisguiseOperationResult(updatedItem: mutable, success: false, message: mutable.lastError!)
        }

        // 1. Apply disguise icon (signature-safe custom Icon\r resource)
        let disguiseIcon = IconRenderer.resolveDisguiseIcon(for: mutable, size: 512)
        let iconApplied = workspace.setIcon(disguiseIcon, forFile: path, options: [])

        if !iconApplied {
            mutable.lastError = "图标写入失败，可能缺少该应用的写入权限。"
            return DisguiseOperationResult(updatedItem: mutable, success: false, message: mutable.lastError!)
        }

        touchBundle(at: path)
        reregisterBundle(at: path)

        // 2. Apply Dock label disguise (signature-safe com.apple.dock.plist update)
        let trimmedName = mutable.disguiseName.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveName = trimmedName.isEmpty ? mutable.originalName : trimmedName
        let dockResult = dockService.setDockLabel(
            bundleID: mutable.bundleIdentifier,
            appPath: path,
            newLabel: effectiveName
        )
        if dockResult.updated, mutable.originalDockLabel == nil {
            mutable.originalDockLabel = dockResult.previousLabel ?? mutable.originalName
        }

        let running = isAppRunning(bundleID: mutable.bundleIdentifier)

        // 3. Optionally hide running app windows immediately
        if mutable.hideWindowWhenCloaked {
            hideRunningApp(bundleID: mutable.bundleIdentifier)
        }

        mutable.isCloaked = true
        mutable.lastError = nil

        if refreshDock {
            dockService.refreshDock()
        }

        let summary: String
        if running {
            summary = "已伪装「\(mutable.originalName)」图标与名称；该应用正在运行，重启应用可刷新运行中 Dock 图标"
        } else if dockResult.updated {
            summary = "已伪装「\(mutable.originalName)」图标及 Dock 名称为「\(effectiveName)」"
        } else {
            summary = "已伪装「\(mutable.originalName)」图标（未固定在 Dock 时仅替换应用图标）"
        }

        return DisguiseOperationResult(updatedItem: mutable, success: true, message: summary)
    }

    func restore(item: CloakedAppItem, refreshDock: Bool = true) -> DisguiseOperationResult {
        var mutable = item
        let path = mutable.activePath

        guard FileManager.default.fileExists(atPath: path) else {
            mutable.isCloaked = false
            mutable.lastError = "应用文件不存在，已重置本地记录。"
            return DisguiseOperationResult(updatedItem: mutable, success: false, message: mutable.lastError!)
        }

        if mutable.isSystemProtected {
            mutable.isCloaked = false
            mutable.lastError = nil
            return DisguiseOperationResult(updatedItem: mutable, success: true, message: "系统应用无需恢复。")
        }

        // 1. Clear custom icon to restore original .icns
        let restoredIcon = workspace.setIcon(nil, forFile: path, options: [])
        touchBundle(at: path)
        reregisterBundle(at: path)

        // 2. Restore original Dock label if recorded
        let labelToRestore = mutable.originalDockLabel ?? mutable.originalName
        _ = dockService.restoreDockLabel(
            bundleID: mutable.bundleIdentifier,
            appPath: path,
            originalLabel: labelToRestore
        )

        mutable.isCloaked = false
        mutable.lastError = restoredIcon ? nil : "图标恢复可能未完全生效，请检查文件权限。"

        if refreshDock {
            dockService.refreshDock()
        }

        return DisguiseOperationResult(
            updatedItem: mutable,
            success: restoredIcon,
            message: restoredIcon ? "已恢复「\(mutable.originalName)」原始外观" : (mutable.lastError ?? "恢复失败")
        )
    }

    func hideRunningApp(bundleID: String) {
        guard !bundleID.isEmpty else { return }
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        for app in running {
            app.hide()
        }
    }

    func isAppRunning(bundleID: String) -> Bool {
        guard !bundleID.isEmpty else { return false }
        return !NSRunningApplication.runningApplications(withBundleIdentifier: bundleID).isEmpty
    }

    func relaunchApp(bundleID: String, appPath: String) {
        let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
        for app in running {
            app.terminate()
        }

        let url = URL(fileURLWithPath: appPath)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            let config = NSWorkspace.OpenConfiguration()
            config.activates = false
            NSWorkspace.shared.openApplication(at: url, configuration: config)
        }
    }

    private func touchBundle(at path: String) {
        try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: path)
    }

    private func reregisterBundle(at path: String) {
        let lsregisterPath = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
        guard FileManager.default.isExecutableFile(atPath: lsregisterPath) else { return }
        let task = Process()
        task.executableURL = URL(fileURLWithPath: lsregisterPath)
        task.arguments = ["-f", path]
        try? task.run()
        task.waitUntilExit()
    }
}
