import AppKit
import SwiftUI

struct AppRuleRow: View {
    let item: CloakedAppItem
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onHideWindow: () -> Void
    let onRelaunch: () -> Void
    let onRemove: () -> Void

    @State private var isHovering = false

    private var isPinnedInDock: Bool {
        DockService.shared.isPinnedInDock(bundleID: item.bundleIdentifier, appPath: item.activePath)
    }

    private var isRunning: Bool {
        DisguiseEngine.shared.isAppRunning(bundleID: item.bundleIdentifier)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 14) {
                // Original App Side
                HStack(spacing: 10) {
                    Image(nsImage: IconRenderer.currentAppIcon(at: item.activePath))
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 38, height: 38)
                        .opacity(item.isCloaked ? 0.72 : 1.0)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(item.originalName)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(CloakTheme.primaryText)
                                .lineLimit(1)

                            if isRunning {
                                Circle()
                                    .fill(CloakTheme.activeGreen)
                                    .frame(width: 6, height: 6)
                                    .help("应用正在运行")
                            }

                            if isPinnedInDock {
                                Text("Dock")
                                    .font(.system(size: 9.5, weight: .medium))
                                    .foregroundStyle(CloakTheme.secondaryText)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1.5)
                                    .background(Color.white.opacity(0.07), in: Capsule())
                            }
                        }

                        Text(item.originalPath)
                            .font(.system(size: 11))
                            .foregroundStyle(CloakTheme.mutedText)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
                .frame(minWidth: 210, maxWidth: .infinity, alignment: .leading)

                // Transition Indicator
                Image(systemName: "arrow.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(item.isCloaked ? CloakTheme.activeGreen : CloakTheme.mutedText)

                // Disguised Identity Side
                HStack(spacing: 10) {
                    Image(nsImage: IconRenderer.resolveDisguiseIcon(for: item, size: 128))
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 38, height: 38)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(item.disguiseName)
                                .font(.system(size: 13.5, weight: .medium))
                                .foregroundStyle(item.isCloaked ? CloakTheme.primaryText : CloakTheme.secondaryText)
                                .lineLimit(1)

                            if item.isCloaked {
                                Text("已伪装")
                                    .font(.system(size: 9.5, weight: .semibold))
                                    .foregroundStyle(CloakTheme.activeGreen)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 1.5)
                                    .background(CloakTheme.activeGreen.opacity(0.14), in: Capsule())
                            }
                        }

                        Text(presetLabel)
                            .font(.system(size: 11))
                            .foregroundStyle(CloakTheme.mutedText)
                            .lineLimit(1)
                    }
                }
                .frame(width: 185, alignment: .leading)

                // Actions
                HStack(spacing: 8) {
                    if isRunning {
                        Button(action: onRelaunch) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 12))
                                .foregroundStyle(CloakTheme.secondaryText)
                                .frame(width: 26, height: 26)
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                        .help("重启该应用以刷新运行中的 Dock 图标")

                        Button(action: onHideWindow) {
                            Image(systemName: "rectangle.dashed")
                                .font(.system(size: 12.5))
                                .foregroundStyle(CloakTheme.secondaryText)
                                .frame(width: 26, height: 26)
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
                        }
                        .buttonStyle(.plain)
                        .help("快速隐藏该应用窗口")
                    }

                    Button(action: onEdit) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 12.5))
                            .foregroundStyle(CloakTheme.secondaryText)
                            .frame(width: 26, height: 26)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .help("编辑伪装图标与名称")

                    Toggle(isOn: Binding(
                        get: { item.isCloaked },
                        set: { _ in onToggle() }
                    )) {
                        EmptyView()
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .disabled(item.isSystemProtected)

                    Button(action: onRemove) {
                        Image(systemName: "trash")
                            .font(.system(size: 12))
                            .foregroundStyle(isHovering ? Color.red.opacity(0.85) : CloakTheme.mutedText)
                            .frame(width: 26, height: 26)
                    }
                    .buttonStyle(.plain)
                    .help("从列表移除（将自动恢复原状）")
                }
            }

            if item.isSystemProtected {
                HStack(spacing: 6) {
                    Image(systemName: "lock.shield")
                        .font(.system(size: 11))
                    Text("系统内置应用受 macOS SIP 保护，无法直接写入自定义图标。")
                        .font(.system(size: 11))
                }
                .foregroundStyle(CloakTheme.warningAmber)
                .padding(.top, 2)
            } else if let error = item.lastError {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 11))
                    Text(error)
                        .font(.system(size: 11))
                }
                .foregroundStyle(CloakTheme.warningAmber)
                .padding(.top, 2)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isHovering ? CloakTheme.surfaceElevated : CloakTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(
                            item.isCloaked ? CloakTheme.activeGreen.opacity(0.24) : CloakTheme.hairline,
                            lineWidth: 1
                        )
                )
        )
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.14)) {
                isHovering = hovering
            }
        }
    }

    private var presetLabel: String {
        if item.presetID == "custom" {
            return "自定义图标"
        }
        if let preset = DisguisePreset.preset(for: item.presetID) {
            return "预设 · \(preset.englishName)"
        }
        return "预设伪装"
    }
}
