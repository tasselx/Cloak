import AppKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: CloakStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("偏好与扩展能力")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(CloakTheme.primaryText)
                    Text("Cloak（隐衣）采用无损签名安全策略，所有伪装与隐私遮罩均可一键还原。")
                        .font(.system(size: 12.5))
                        .foregroundStyle(CloakTheme.secondaryText)
                }

                // Core Preferences
                settingsGroup(title: "核心伪装与快捷键") {
                    settingToggleRow(
                        icon: "arrow.clockwise.circle",
                        title: "伪装或恢复后自动清理缓存并刷新 Dock",
                        subtitle: "自动清理 com.apple.dock.iconcache 并重启 Dock，使图标与名称变更立即生效",
                        isOn: Binding(
                            get: { store.settings.autoRefreshDock },
                            set: { val in store.updateSettings { $0.autoRefreshDock = val } }
                        )
                    )
                    insetDivider

                    settingToggleRow(
                        icon: "command",
                        title: "启用全局快捷键",
                        subtitle: "在任意应用中瞬时切换视觉伪装或速隐受管窗口（无需辅助功能权限）",
                        badges: ["⌃⌥⌘C 隐匿/恢复", "⌃⌥⌘H 速隐窗口"],
                        isOn: Binding(
                            get: { store.settings.globalHotKeyEnabled },
                            set: { val in store.updateSettings { $0.globalHotKeyEnabled = val } }
                        )
                    )
                    insetDivider

                    settingToggleRow(
                        icon: "bolt.shield",
                        title: "应用启动时自动伪装",
                        subtitle: "当列表中的受管应用重新启动时，自动为其套上已配置的伪装外观",
                        isOn: Binding(
                            get: { store.settings.autoCloakOnAppLaunch },
                            set: { val in store.updateSettings { $0.autoCloakOnAppLaunch = val } }
                        )
                    )
                    insetDivider

                    settingToggleRow(
                        icon: "arrow.uturn.backward.circle",
                        title: "退出 Cloak 时自动恢复所有应用",
                        subtitle: "关闭后退出 Cloak 仍保持伪装状态，下次打开可继续一键还原",
                        isOn: Binding(
                            get: { store.settings.restoreAllOnQuit },
                            set: { val in store.updateSettings { $0.restoreAllOnQuit = val } }
                        )
                    )
                }

                // Menu Bar Icon Hiding
                settingsGroup(title: "菜单栏图标隐藏") {
                    settingToggleRow(
                        icon: "menubar.rectangle",
                        title: "在系统菜单栏显示 Cloak 控制图标与分隔线",
                        subtitle: "按住 ⌘ 将要隐藏的图标拖到「│」左侧，左键点击眼睛图标即可一键收起/展开",
                        isOn: Binding(
                            get: { store.settings.menuBarShieldEnabled },
                            set: { val in
                                store.updateSettings {
                                    $0.menuBarShieldEnabled = val
                                    if !val { $0.menuBarIconsHidden = false }
                                }
                            }
                        )
                    )
                    insetDivider

                    settingToggleRow(
                        icon: "briefcase",
                        title: "工作模式自动隐藏菜单栏图标",
                        subtitle: "切换工作模式时自动收起左侧菜单栏图标，切回个人模式时自动展开",
                        isOn: Binding(
                            get: { store.settings.syncMenuBarWithWorkMode },
                            set: { val in store.updateSettings { $0.syncMenuBarWithWorkMode = val } }
                        )
                    )
                }

                // Notification Privacy Protection
                settingsGroup(title: "通知隐私保护") {
                    settingToggleRow(
                        icon: "bell.slash",
                        title: "工作模式自动开启右上角通知防窥遮罩",
                        subtitle: "切换工作模式时自动覆盖系统右上角通知弹窗区，避免旁人窥视消息预览",
                        isOn: Binding(
                            get: { store.settings.syncNotificationPrivacyWithWorkMode },
                            set: { val in store.updateSettings { $0.syncNotificationPrivacyWithWorkMode = val } }
                        )
                    )
                    insetDivider

                    settingToggleRow(
                        icon: "eye",
                        title: "鼠标悬停通知遮罩时临时透视",
                        subtitle: "移入右上角遮罩区域时自动淡化，方便本人快速查看通知内容",
                        isOn: Binding(
                            get: { store.settings.notificationShieldHoverToPeek },
                            set: { val in store.updateSettings { $0.notificationShieldHoverToPeek = val } }
                        )
                    )
                    insetDivider

                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .center, spacing: 12) {
                            iconBadge("moon.stars")

                            VStack(alignment: .leading, spacing: 3) {
                                Text("联动 macOS 专注模式（可选快捷指令）")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(CloakTheme.primaryText)
                                Text("填写你创建的快捷指令名称，在开启/关闭通知保护时自动触发系统勿扰模式")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(CloakTheme.mutedText)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Button {
                                NotificationPrivacyService.shared.openSystemFocusSettings()
                            } label: {
                                Label("打开专注模式设置", systemImage: "arrow.up.forward.app")
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }

                        HStack(spacing: 12) {
                            shortcutInputField(
                                label: "开启勿扰时运行",
                                placeholder: "例如：开启勿扰",
                                text: Binding(
                                    get: { store.settings.focusOnShortcutName },
                                    set: { val in store.updateSettings { $0.focusOnShortcutName = val } }
                                )
                            )

                            shortcutInputField(
                                label: "关闭勿扰时运行",
                                placeholder: "例如：关闭勿扰",
                                text: Binding(
                                    get: { store.settings.focusOffShortcutName },
                                    set: { val in store.updateSettings { $0.focusOffShortcutName = val } }
                                )
                            )
                        }
                        .padding(.leading, 42)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }

                // Completed Visual Privacy Suite
                settingsGroup(title: "视觉隐私套件能力清单") {
                    statusRow(icon: "app.badge.checkmark", title: "Dock 图标与名称无损伪装", status: "已就绪")
                    insetDivider
                    statusRow(icon: "menubar.rectangle", title: "菜单栏图标一键隐藏与分隔控制", status: "已就绪")
                    insetDivider
                    statusRow(icon: "bell.slash", title: "右上角通知隐私防窥遮罩与专注模式联动", status: "已就绪")
                    insetDivider
                    statusRow(icon: "rectangle.dashed", title: "应用窗口快速隐藏 & 启动自动伪装", status: "已就绪")
                    insetDivider
                    statusRow(icon: "shield.lefthalf.filled", title: "工作模式 / 个人模式 & 全局快捷键", status: "已就绪")
                }

                // Local Data Path
                HStack(spacing: 12) {
                    iconBadge("folder")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("本地状态与原始名称备份")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(CloakTheme.primaryText)
                        Text("~/Library/Application Support/Cloak")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(CloakTheme.mutedText)
                    }
                    Spacer()
                    Button {
                        NSWorkspace.shared.activateFileViewerSelecting([PersistenceStore.shared.iconsDirectory.deletingLastPathComponent()])
                    } label: {
                        Label("在访达中显示", systemImage: "folder")
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 13)
                .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(CloakTheme.hairline))
            }
            .padding(24)
        }
        .background(CloakTheme.canvas)
    }

    // MARK: - Components

    private func settingsGroup<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(CloakTheme.secondaryText)
                .padding(.leading, 4)

            VStack(spacing: 0) {
                content()
            }
            .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(CloakTheme.hairline, lineWidth: 1)
            )
        }
    }

    private var insetDivider: some View {
        Rectangle()
            .fill(CloakTheme.hairline)
            .frame(height: 1)
            .padding(.leading, 58)
            .padding(.trailing, 16)
    }

    private func iconBadge(_ symbolName: String) -> some View {
        Image(systemName: symbolName)
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(CloakTheme.secondaryText)
            .frame(width: 30, height: 30)
            .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
            )
    }

    private func settingToggleRow(
        icon: String,
        title: String,
        subtitle: String,
        badges: [String] = [],
        isOn: Binding<Bool>
    ) -> some View {
        HStack(alignment: .center, spacing: 12) {
            iconBadge(icon)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(CloakTheme.primaryText)

                    ForEach(badges, id: \.self) { badge in
                        Text(badge)
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(CloakTheme.secondaryText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 4))
                    }
                }

                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(CloakTheme.mutedText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Toggle("", isOn: isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
    }

    private func shortcutInputField(label: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(CloakTheme.secondaryText)
            TextField(placeholder, text: text)
                .textFieldStyle(.plain)
                .font(.system(size: 12))
                .foregroundStyle(CloakTheme.primaryText)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(CloakTheme.canvas, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(CloakTheme.hairline))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func statusRow(icon: String, title: String, status: String) -> some View {
        HStack(spacing: 12) {
            iconBadge(icon)
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(CloakTheme.primaryText)
            Spacer()
            HStack(spacing: 5) {
                Circle()
                    .fill(CloakTheme.activeGreen)
                    .frame(width: 6, height: 6)
                Text(status)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(CloakTheme.activeGreen)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(CloakTheme.activeGreen.opacity(0.12), in: Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }
}
