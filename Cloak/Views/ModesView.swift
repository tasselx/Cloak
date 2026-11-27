import SwiftUI

struct ModesView: View {
    @ObservedObject var store: CloakStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("隐私场景模式")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(CloakTheme.primaryText)
                    Text("在办公投屏与个人使用之间瞬时切换，Hide in plain sight.")
                        .font(.system(size: 12.5))
                        .foregroundStyle(CloakTheme.secondaryText)
                }

                // Work Mode vs Personal Mode
                HStack(spacing: 14) {
                    ForEach(PrivacyMode.allCases) { mode in
                        let isActive = store.settings.activeMode == mode
                        Button {
                            store.switchMode(to: mode)
                        } label: {
                            VStack(alignment: .leading, spacing: 14) {
                                HStack {
                                    Image(systemName: mode.symbolName)
                                        .font(.system(size: 18, weight: .medium))
                                        .foregroundStyle(isActive ? CloakTheme.primaryText : CloakTheme.secondaryText)
                                        .frame(width: 36, height: 36)
                                        .background(
                                            Color.white.opacity(isActive ? 0.12 : 0.05),
                                            in: RoundedRectangle(cornerRadius: 9)
                                        )

                                    Spacer()

                                    if isActive {
                                        Text("当前模式")
                                            .font(.system(size: 10.5, weight: .semibold))
                                            .foregroundStyle(CloakTheme.activeGreen)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(CloakTheme.activeGreen.opacity(0.14), in: Capsule())
                                    }
                                }

                                VStack(alignment: .leading, spacing: 4) {
                                    Text(mode.title)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundStyle(CloakTheme.primaryText)
                                    Text(mode.englishTitle)
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(CloakTheme.mutedText)
                                }

                                Text(mode.subtitle)
                                    .font(.system(size: 12))
                                    .foregroundStyle(CloakTheme.secondaryText)
                                    .multilineTextAlignment(.leading)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(18)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(isActive ? CloakTheme.surfaceElevated : CloakTheme.surface)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(
                                        isActive ? Color.white.opacity(0.32) : CloakTheme.hairline,
                                        lineWidth: isActive ? 1.5 : 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Live Visual Privacy Shields
                VStack(alignment: .leading, spacing: 12) {
                    Text("实时视觉防窥盾")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(CloakTheme.secondaryText)

                    HStack(spacing: 12) {
                        shieldCard(
                            icon: store.settings.menuBarIconsHidden ? "menubar.rectangle" : "menubar.arrow.up.rectangle",
                            title: "菜单栏图标隐藏",
                            subtitle: "按住 ⌘ 将敏感应用图标拖至顶部「│」分隔线左侧，一键推入隐藏区",
                            isActive: store.settings.menuBarIconsHidden,
                            buttonLabel: store.settings.menuBarIconsHidden ? "展开菜单栏图标" : "立即隐藏图标"
                        ) {
                            store.toggleMenuBarIcons()
                        }

                        shieldCard(
                            icon: store.settings.notificationPrivacyEnabled ? "bell.slash.fill" : "bell.badge",
                            title: "通知隐私保护",
                            subtitle: "在屏幕右上角启用深色防窥遮罩，防止投屏或旁人窥见弹窗内容",
                            isActive: store.settings.notificationPrivacyEnabled,
                            buttonLabel: store.settings.notificationPrivacyEnabled ? "关闭防窥遮罩" : "开启防窥遮罩"
                        ) {
                            store.toggleNotificationPrivacy()
                        }
                    }
                }

                // Quick Tactical Actions
                VStack(alignment: .leading, spacing: 12) {
                    Text("即时隐私动作")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(CloakTheme.secondaryText)

                    HStack(spacing: 12) {
                        actionCard(
                            icon: "rectangle.dashed",
                            title: "快速隐藏受管应用窗口",
                            subtitle: "立即隐藏列表中所有正在运行的应用窗口（全局快捷键 ⌃⌥⌘H）",
                            buttonIcon: "eye.slash",
                            buttonLabel: "立即隐藏"
                        ) {
                            store.hideAllManagedWindows()
                        }

                        actionCard(
                            icon: "arrow.clockwise",
                            title: "强制刷新 Dock 与图标缓存",
                            subtitle: "清理系统 com.apple.dock.iconcache 并重启 Dock 刷新显示",
                            buttonIcon: "arrow.clockwise",
                            buttonLabel: "刷新 Dock"
                        ) {
                            store.refreshDockManually()
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(CloakTheme.canvas)
    }

    private func shieldCard(
        icon: String,
        title: String,
        subtitle: String,
        isActive: Bool,
        buttonLabel: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(isActive ? CloakTheme.activeGreen : CloakTheme.primaryText)
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(CloakTheme.primaryText)
                Spacer()
                if isActive {
                    Text("保护中")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(CloakTheme.activeGreen)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(CloakTheme.activeGreen.opacity(0.14), in: Capsule())
                }
            }
            Text(subtitle)
                .font(.system(size: 11.5))
                .foregroundStyle(CloakTheme.mutedText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button(action: action) {
                HStack(spacing: 6) {
                    Image(systemName: isActive ? "eye" : icon)
                        .font(.system(size: 11, weight: .semibold))
                    Text(buttonLabel)
                        .font(.system(size: 12, weight: .medium))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(isActive ? Color.white.opacity(0.10) : Color.white)
                )
                .foregroundStyle(isActive ? CloakTheme.primaryText : Color.black)
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(isActive ? CloakTheme.activeGreen.opacity(0.32) : CloakTheme.hairline)
        )
    }

    private func actionCard(
        icon: String,
        title: String,
        subtitle: String,
        buttonIcon: String,
        buttonLabel: String,
        action: @escaping () -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundStyle(CloakTheme.primaryText)
                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(CloakTheme.primaryText)
            }
            Text(subtitle)
                .font(.system(size: 11.5))
                .foregroundStyle(CloakTheme.mutedText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button(action: action) {
                Label(buttonLabel, systemImage: buttonIcon)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(CloakTheme.hairline))
    }
}
