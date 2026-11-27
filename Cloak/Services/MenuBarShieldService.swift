import AppKit
import Foundation

@MainActor
final class MenuBarShieldService: NSObject {
    static let shared = MenuBarShieldService()

    private var controlItem: NSStatusItem?
    private var curtainItem: NSStatusItem?

    private var isEnabled: Bool = false
    private var isHidingIcons: Bool = false

    var onToggleHideIcons: (() -> Void)?
    var onToggleWorkMode: (() -> Void)?
    var onToggleNotificationShield: (() -> Void)?
    var onHideManagedWindows: (() -> Void)?
    var onOpenMainWindow: (() -> Void)?
    var isWorkModeProvider: (() -> Bool)?
    var isNotificationShieldActiveProvider: (() -> Bool)?

    private override init() {
        super.init()
    }

    func apply(enabled: Bool, hidingIcons: Bool) {
        self.isEnabled = enabled
        self.isHidingIcons = hidingIcons

        guard enabled else {
            teardown()
            return
        }

        ensureStatusItems()
        updateAppearance()
    }

    func teardown() {
        if let curtainItem {
            NSStatusBar.system.removeStatusItem(curtainItem)
            self.curtainItem = nil
        }
        if let controlItem {
            NSStatusBar.system.removeStatusItem(controlItem)
            self.controlItem = nil
        }
    }

    // MARK: - Private

    private func ensureStatusItems() {
        // Order matters: create control item first (right), then curtain item (left)
        if controlItem == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            item.autosaveName = "com.cloakapp.Cloak.control"
            if let button = item.button {
                button.target = self
                button.action = #selector(handleControlClick(_:))
                button.sendAction(on: [.leftMouseUp, .rightMouseUp])
                button.toolTip = "Cloak 隐衣 · 左键隐藏/展开菜单栏图标，右键打开快捷菜单"
            }
            self.controlItem = item
        }

        if curtainItem == nil {
            let item = NSStatusBar.system.statusItem(withLength: 18)
            item.autosaveName = "com.cloakapp.Cloak.curtain"
            if let button = item.button {
                button.target = self
                button.action = #selector(handleCurtainClick)
                button.toolTip = "按住 ⌘ 将需要隐藏的菜单栏图标拖到此分隔线左侧"
            }
            self.curtainItem = item
        }
    }

    private func updateAppearance() {
        if let controlButton = controlItem?.button {
            let symbolName = isHidingIcons ? "eye.slash.fill" : "eye"
            let config = NSImage.SymbolConfiguration(pointSize: 13, weight: .medium)
            let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Cloak")?
                .withSymbolConfiguration(config)
            image?.isTemplate = true
            controlButton.image = image
            controlButton.appearsDisabled = false
        }

        if let curtainItem, let curtainButton = curtainItem.button {
            if isHidingIcons {
                // Expanding the status item length pushes all menu bar icons to its left off-screen
                curtainItem.length = 10_000
                curtainButton.title = ""
                curtainButton.image = nil
            } else {
                curtainItem.length = 18
                curtainButton.image = nil
                curtainButton.title = "│"
                curtainButton.font = NSFont.systemFont(ofSize: 13, weight: .ultraLight)
                curtainButton.alphaValue = 0.55
            }
        }
    }

    @objc private func handleControlClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            onToggleHideIcons?()
            return
        }

        if event.type == .rightMouseUp || event.modifierFlags.contains(.control) {
            showContextMenu(relativeTo: sender)
        } else {
            onToggleHideIcons?()
        }
    }

    @objc private func handleCurtainClick() {
        onToggleHideIcons?()
    }

    private func showContextMenu(relativeTo button: NSStatusBarButton) {
        let menu = NSMenu()

        let isWorkMode = isWorkModeProvider?() ?? false
        let modeItem = NSMenuItem(
            title: isWorkMode ? "切换至个人模式（一键恢复）" : "切换至工作模式（一键伪装）",
            action: #selector(menuToggleWorkMode),
            keyEquivalent: ""
        )
        modeItem.target = self
        modeItem.image = NSImage(systemSymbolName: isWorkMode ? "eye" : "eye.slash.fill", accessibilityDescription: nil)
        menu.addItem(modeItem)

        let hideMenuBarItem = NSMenuItem(
            title: isHidingIcons ? "展开被隐藏的菜单栏图标" : "隐藏左侧菜单栏图标",
            action: #selector(menuToggleMenuBar),
            keyEquivalent: ""
        )
        hideMenuBarItem.target = self
        hideMenuBarItem.image = NSImage(systemSymbolName: "menubar.rectangle", accessibilityDescription: nil)
        menu.addItem(hideMenuBarItem)

        let isNotifActive = isNotificationShieldActiveProvider?() ?? false
        let notifItem = NSMenuItem(
            title: isNotifActive ? "关闭通知防窥遮罩" : "开启通知防窥遮罩",
            action: #selector(menuToggleNotificationShield),
            keyEquivalent: ""
        )
        notifItem.target = self
        notifItem.image = NSImage(systemSymbolName: isNotifActive ? "bell" : "bell.slash", accessibilityDescription: nil)
        menu.addItem(notifItem)

        let hideWindowsItem = NSMenuItem(
            title: "快速隐藏受管应用窗口 (⌃⌥⌘H)",
            action: #selector(menuHideWindows),
            keyEquivalent: ""
        )
        hideWindowsItem.target = self
        hideWindowsItem.image = NSImage(systemSymbolName: "rectangle.dashed", accessibilityDescription: nil)
        menu.addItem(hideWindowsItem)

        menu.addItem(.separator())

        let openItem = NSMenuItem(
            title: "打开 Cloak 主窗口",
            action: #selector(menuOpenMainWindow),
            keyEquivalent: ""
        )
        openItem.target = self
        openItem.image = NSImage(systemSymbolName: "macwindow", accessibilityDescription: nil)
        menu.addItem(openItem)

        let quitItem = NSMenuItem(
            title: "退出 Cloak",
            action: #selector(menuQuit),
            keyEquivalent: "q"
        )
        quitItem.target = self
        quitItem.image = NSImage(systemSymbolName: "power", accessibilityDescription: nil)
        menu.addItem(quitItem)

        controlItem?.menu = menu
        button.performClick(nil)
        controlItem?.menu = nil
    }

    @objc private func menuToggleWorkMode() { onToggleWorkMode?() }
    @objc private func menuToggleMenuBar() { onToggleHideIcons?() }
    @objc private func menuToggleNotificationShield() { onToggleNotificationShield?() }
    @objc private func menuHideWindows() { onHideManagedWindows?() }
    @objc private func menuOpenMainWindow() { onOpenMainWindow?() }
    @objc private func menuQuit() { NSApp.terminate(nil) }
}
