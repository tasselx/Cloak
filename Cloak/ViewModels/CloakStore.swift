import AppKit
import Combine
import Foundation
import SwiftUI

@MainActor
final class CloakStore: ObservableObject {
    @Published var items: [CloakedAppItem] = []
    @Published var settings: CloakSettings = CloakSettings()
    @Published var selectedSection: SidebarSection = .apps
    @Published var searchText: String = ""
    @Published var statusBanner: String?
    @Published var isBusy: Bool = false
    @Published var showingAddSheet: Bool = false
    @Published var editingItem: CloakedAppItem?

    private let store = PersistenceStore.shared
    private let engine = DisguiseEngine.shared
    private let dockService = DockService.shared
    private let menuBarShield = MenuBarShieldService.shared
    private let notificationPrivacy = NotificationPrivacyService.shared
    private var launchObserver: NSObjectProtocol?
    private var bannerWorkItem: DispatchWorkItem?

    init() {
        let state = store.loadState()
        self.items = state.items
        self.settings = state.settings
        configureHotKey()
        configureLaunchObserver()
        configurePrivacyServices()
    }

    deinit {
        if let launchObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(launchObserver)
        }
    }

    // MARK: - Computed

    var cloakedCount: Int {
        items.filter(\.isCloaked).count
    }

    var isAnyCloaked: Bool {
        cloakedCount > 0
    }

    var isAllCloaked: Bool {
        !items.isEmpty && items.allSatisfy(\.isCloaked)
    }

    var filteredItems: [CloakedAppItem] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return items }
        return items.filter {
            $0.originalName.localizedCaseInsensitiveContains(trimmed)
                || $0.disguiseName.localizedCaseInsensitiveContains(trimmed)
                || $0.bundleIdentifier.localizedCaseInsensitiveContains(trimmed)
        }
    }

    // MARK: - CRUD

    func addApp(_ info: InstalledAppInfo, preset: DisguisePreset? = nil) {
        if items.contains(where: { $0.originalPath == info.path }) {
            showBanner("「\(info.name)」已在伪装列表中")
            return
        }

        let chosenPreset = preset ?? DisguisePreset.builtIn[items.count % DisguisePreset.builtIn.count]
        let newItem = CloakedAppItem(
            bundleIdentifier: info.bundleIdentifier,
            originalPath: info.path,
            originalName: info.name,
            disguiseName: chosenPreset.displayName,
            presetID: chosenPreset.id
        )
        items.append(newItem)
        persist()
        showBanner("已添加「\(info.name)」，默认伪装为「\(chosenPreset.displayName)」")
    }

    func addAppFromOpenPanel() {
        let panel = NSOpenPanel()
        panel.title = "选择要伪装的 macOS 应用"
        panel.allowedContentTypes = [.applicationBundle]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.directoryURL = URL(fileURLWithPath: "/Applications")

        if panel.runModal() == .OK {
            for url in panel.urls {
                if let info = AppDiscoveryService.inspectApp(at: url.path) {
                    addApp(info)
                }
            }
        }
    }

    func updateItem(_ updated: CloakedAppItem) {
        guard let idx = items.firstIndex(where: { $0.id == updated.id }) else { return }
        let wasCloaked = items[idx].isCloaked
        items[idx] = updated
        persist()

        if wasCloaked {
            let result = engine.cloak(item: updated, refreshDock: settings.autoRefreshDock)
            items[idx] = result.updatedItem
            persist()
            showBanner(result.message)
        } else {
            showBanner("已更新「\(updated.originalName)」的伪装配置")
        }
    }

    func removeItem(_ item: CloakedAppItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        if item.isCloaked {
            _ = engine.restore(item: item, refreshDock: settings.autoRefreshDock)
        }
        store.removeCustomIcon(filename: item.customIconFilename)
        items.remove(at: idx)
        persist()
        showBanner("已移除「\(item.originalName)」")
    }

    // MARK: - Disguise Actions

    func toggleCloak(for item: CloakedAppItem) {
        guard let idx = items.firstIndex(where: { $0.id == item.id }) else { return }
        isBusy = true
        defer { isBusy = false }

        let result: DisguiseOperationResult
        if item.isCloaked {
            result = engine.restore(item: item, refreshDock: settings.autoRefreshDock)
        } else {
            result = engine.cloak(item: item, refreshDock: settings.autoRefreshDock)
        }

        items[idx] = result.updatedItem
        syncActiveModeFromItems()
        persist()
        showBanner(result.message)
    }

    func cloakAll() {
        guard !items.isEmpty else {
            showBanner("请先添加至少一个需要保护的应用")
            return
        }
        isBusy = true
        defer { isBusy = false }

        var successCount = 0
        var failCount = 0

        for idx in items.indices {
            let result = engine.cloak(item: items[idx], refreshDock: false)
            items[idx] = result.updatedItem
            if result.success {
                successCount += 1
            } else {
                failCount += 1
            }
        }

        if settings.autoRefreshDock && successCount > 0 {
            dockService.refreshDock()
        }

        settings.activeMode = .work
        if settings.syncMenuBarWithWorkMode && settings.menuBarShieldEnabled {
            settings.menuBarIconsHidden = true
            menuBarShield.apply(enabled: true, hidingIcons: true)
        }
        if settings.syncNotificationPrivacyWithWorkMode {
            settings.notificationPrivacyEnabled = true
            notificationPrivacy.apply(
                enabled: true,
                hoverToPeek: settings.notificationShieldHoverToPeek,
                focusShortcutName: settings.focusOnShortcutName
            )
        }
        persist()

        if failCount == 0 {
            showBanner("隐衣已生效：\(successCount) 个应用已完成视觉伪装")
        } else {
            showBanner("已完成 \(successCount) 个伪装，\(failCount) 个失败（请查看单项提示）")
        }
    }

    func restoreAll() {
        isBusy = true
        defer { isBusy = false }

        var restoredCount = 0
        for idx in items.indices where items[idx].isCloaked {
            let result = engine.restore(item: items[idx], refreshDock: false)
            items[idx] = result.updatedItem
            if result.success {
                restoredCount += 1
            }
        }

        if settings.autoRefreshDock && restoredCount > 0 {
            dockService.refreshDock()
        }

        settings.activeMode = .personal
        if settings.syncMenuBarWithWorkMode {
            settings.menuBarIconsHidden = false
            menuBarShield.apply(enabled: settings.menuBarShieldEnabled, hidingIcons: false)
        }
        if settings.syncNotificationPrivacyWithWorkMode {
            settings.notificationPrivacyEnabled = false
            notificationPrivacy.apply(
                enabled: false,
                hoverToPeek: settings.notificationShieldHoverToPeek,
                focusShortcutName: settings.focusOffShortcutName
            )
        }
        persist()
        showBanner(restoredCount > 0 ? "已一键恢复 \(restoredCount) 个应用的原始图标与名称" : "已切换回个人模式，视觉隐私遮罩已关闭")
    }

    func toggleAll() {
        if isAnyCloaked {
            restoreAll()
        } else {
            cloakAll()
        }
    }

    func switchMode(to mode: PrivacyMode) {
        switch mode {
        case .work:
            cloakAll()
        case .personal:
            restoreAll()
        }
    }

    func hideAllManagedWindows() {
        var hiddenCount = 0
        for item in items where engine.isAppRunning(bundleID: item.bundleIdentifier) {
            engine.hideRunningApp(bundleID: item.bundleIdentifier)
            hiddenCount += 1
        }
        showBanner(hiddenCount > 0 ? "已快速隐藏 \(hiddenCount) 个正在运行的应用窗口" : "当前没有正在运行的受管应用")
    }

    func refreshDockManually() {
        dockService.refreshDock()
        showBanner("已刷新 Dock 与图标缓存")
    }

    // MARK: - Menu Bar & Notification Privacy

    func toggleMenuBarIcons() {
        setMenuBarIconsHidden(!settings.menuBarIconsHidden)
    }

    func setMenuBarIconsHidden(_ hidden: Bool) {
        if hidden && !settings.menuBarShieldEnabled {
            settings.menuBarShieldEnabled = true
        }
        settings.menuBarIconsHidden = hidden
        menuBarShield.apply(enabled: settings.menuBarShieldEnabled, hidingIcons: hidden)
        persist()
        showBanner(hidden ? "已隐藏分隔线左侧的菜单栏图标" : "已展开被隐藏的菜单栏图标")
    }

    func toggleNotificationPrivacy() {
        setNotificationPrivacy(!settings.notificationPrivacyEnabled)
    }

    func setNotificationPrivacy(_ enabled: Bool) {
        settings.notificationPrivacyEnabled = enabled
        let shortcut = enabled ? settings.focusOnShortcutName : settings.focusOffShortcutName
        notificationPrivacy.apply(
            enabled: enabled,
            hoverToPeek: settings.notificationShieldHoverToPeek,
            focusShortcutName: shortcut
        )
        persist()
        showBanner(enabled ? "已开启右上角通知防窥遮罩" : "已关闭通知防窥遮罩")
    }

    // MARK: - Settings

    func updateSettings(_ mutate: (inout CloakSettings) -> Void) {
        mutate(&settings)
        configureHotKey()
        menuBarShield.apply(enabled: settings.menuBarShieldEnabled, hidingIcons: settings.menuBarIconsHidden)
        notificationPrivacy.apply(
            enabled: settings.notificationPrivacyEnabled,
            hoverToPeek: settings.notificationShieldHoverToPeek
        )
        persist()
    }

    func handleApplicationWillTerminate() {
        if settings.restoreAllOnQuit && isAnyCloaked {
            restoreAll()
        }
        menuBarShield.teardown()
        notificationPrivacy.apply(enabled: false, hoverToPeek: false)
    }

    // MARK: - Private

    private func syncActiveModeFromItems() {
        if items.allSatisfy({ !$0.isCloaked }) {
            settings.activeMode = .personal
        } else if !items.isEmpty && items.allSatisfy(\.isCloaked) {
            settings.activeMode = .work
        }
    }

    private func persist() {
        store.saveState(PersistedState(items: items, settings: settings))
    }

    private func showBanner(_ message: String) {
        bannerWorkItem?.cancel()
        withAnimation(.easeOut(duration: 0.2)) {
            statusBanner = message
        }
        let work = DispatchWorkItem { [weak self] in
            withAnimation(.easeIn(duration: 0.25)) {
                self?.statusBanner = nil
            }
        }
        bannerWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.0, execute: work)
    }

    private func configureHotKey() {
        if settings.globalHotKeyEnabled {
            GlobalHotKeyManager.shared.register(
                onToggleCloak: { [weak self] in
                    Task { @MainActor in
                        self?.toggleAll()
                    }
                },
                onHideWindows: { [weak self] in
                    Task { @MainActor in
                        self?.hideAllManagedWindows()
                    }
                }
            )
        } else {
            GlobalHotKeyManager.shared.unregister()
        }
    }

    private func configurePrivacyServices() {
        menuBarShield.onToggleHideIcons = { [weak self] in
            self?.toggleMenuBarIcons()
        }
        menuBarShield.onToggleWorkMode = { [weak self] in
            self?.toggleAll()
        }
        menuBarShield.onToggleNotificationShield = { [weak self] in
            self?.toggleNotificationPrivacy()
        }
        menuBarShield.onHideManagedWindows = { [weak self] in
            self?.hideAllManagedWindows()
        }
        menuBarShield.onOpenMainWindow = {
            NSApp.activate(ignoringOtherApps: true)
            NSApp.windows.first(where: { $0.canBecomeMain })?.makeKeyAndOrderFront(nil)
        }
        menuBarShield.isWorkModeProvider = { [weak self] in
            self?.settings.activeMode == .work
        }
        menuBarShield.isNotificationShieldActiveProvider = { [weak self] in
            self?.settings.notificationPrivacyEnabled ?? false
        }

        notificationPrivacy.onDismissRequested = { [weak self] in
            self?.setNotificationPrivacy(false)
        }

        menuBarShield.apply(
            enabled: settings.menuBarShieldEnabled,
            hidingIcons: settings.menuBarIconsHidden
        )
        notificationPrivacy.apply(
            enabled: settings.notificationPrivacyEnabled,
            hoverToPeek: settings.notificationShieldHoverToPeek
        )
    }

    private func configureLaunchObserver() {
        launchObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  let bundleID = app.bundleIdentifier else {
                return
            }
            Task { @MainActor [weak self] in
                guard let self, self.settings.autoCloakOnAppLaunch else { return }
                guard let idx = self.items.firstIndex(where: { $0.bundleIdentifier == bundleID }) else { return }
                if !self.items[idx].isCloaked {
                    let result = self.engine.cloak(item: self.items[idx], refreshDock: self.settings.autoRefreshDock)
                    self.items[idx] = result.updatedItem
                    self.persist()
                    self.showBanner("启动自动伪装：\(result.message)")
                }
            }
        }
    }
}
