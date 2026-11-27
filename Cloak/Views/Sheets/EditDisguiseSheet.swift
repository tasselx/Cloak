import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct EditDisguiseSheet: View {
    @ObservedObject var store: CloakStore
    let originalItem: CloakedAppItem
    @Environment(\.dismiss) private var dismiss

    @State private var draft: CloakedAppItem
    @State private var customPreview: NSImage?

    init(store: CloakStore, item: CloakedAppItem) {
        self.store = store
        self.originalItem = item
        _draft = State(initialValue: item)
        _customPreview = State(initialValue: PersistenceStore.shared.loadCustomIcon(filename: item.customIconFilename))
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("自定义伪装外观")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(CloakTheme.primaryText)
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("保存配置") {
                    store.updateItem(draft)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
            .padding(18)

            Divider().overlay(CloakTheme.hairline)

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Before / After visual comparison card
                    HStack(spacing: 24) {
                        VStack(spacing: 8) {
                            Image(nsImage: IconRenderer.currentAppIcon(at: draft.activePath))
                                .resizable()
                                .interpolation(.high)
                                .frame(width: 56, height: 56)
                            Text(draft.originalName)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(CloakTheme.secondaryText)
                            Text("原始应用")
                                .font(.system(size: 10))
                                .foregroundStyle(CloakTheme.mutedText)
                        }
                        .frame(maxWidth: .infinity)

                        Image(systemName: "arrow.right")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(CloakTheme.secondaryText)

                        VStack(spacing: 8) {
                            Image(nsImage: resolvedPreviewIcon)
                                .resizable()
                                .interpolation(.high)
                                .frame(width: 56, height: 56)
                            Text(draft.disguiseName.isEmpty ? draft.originalName : draft.disguiseName)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(CloakTheme.primaryText)
                            Text("伪装后外观")
                                .font(.system(size: 10))
                                .foregroundStyle(CloakTheme.activeGreen)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(16)
                    .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(CloakTheme.hairline))

                    // Disguise Name
                    VStack(alignment: .leading, spacing: 8) {
                        Text("伪装名称（用于 Dock 悬停显示）")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(CloakTheme.secondaryText)
                        TextField("例如：备忘录、计算器、系统诊断", text: $draft.disguiseName)
                            .textFieldStyle(.plain)
                            .font(.system(size: 13.5))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(CloakTheme.hairlineStrong))
                    }

                    // Built-in Presets Grid
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("内置极简伪装图标")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(CloakTheme.secondaryText)
                            Spacer()
                            Button {
                                importCustomIcon()
                            } label: {
                                Label("导入自定义图片 / 借用应用图标", systemImage: "photo.badge.plus")
                                    .font(.system(size: 11.5))
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                            ForEach(DisguisePreset.builtIn) { preset in
                                let isSelected = draft.presetID == preset.id
                                Button {
                                    draft.presetID = preset.id
                                    if draft.disguiseName.isEmpty || DisguisePreset.builtIn.contains(where: { $0.displayName == draft.disguiseName }) {
                                        draft.disguiseName = preset.displayName
                                    }
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(nsImage: IconRenderer.renderPresetIcon(preset, size: 128))
                                            .resizable()
                                            .interpolation(.high)
                                            .frame(width: 44, height: 44)
                                        Text(preset.displayName)
                                            .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                                            .foregroundStyle(isSelected ? CloakTheme.primaryText : CloakTheme.secondaryText)
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 10)
                                            .fill(isSelected ? CloakTheme.surfaceElevated : CloakTheme.surface)
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .strokeBorder(
                                                isSelected ? Color.white.opacity(0.45) : CloakTheme.hairline,
                                                lineWidth: isSelected ? 1.5 : 1
                                            )
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Extra privacy behavior
                    VStack(alignment: .leading, spacing: 10) {
                        Text("隐私联动行为")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(CloakTheme.secondaryText)

                        HStack(alignment: .center, spacing: 12) {
                            Image(systemName: "rectangle.dashed")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(CloakTheme.secondaryText)
                                .frame(width: 30, height: 30)
                                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text("伪装时自动隐藏应用窗口")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(CloakTheme.primaryText)
                                Text("开启伪装瞬间通过 macOS 原生指令隐藏正在运行的应用窗口")
                                    .font(.system(size: 11))
                                    .foregroundStyle(CloakTheme.mutedText)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)

                            Toggle("", isOn: $draft.hideWindowWhenCloaked)
                                .labelsHidden()
                                .toggleStyle(.switch)
                                .controlSize(.small)
                        }
                        .padding(12)
                        .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 10))
                        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(CloakTheme.hairline))
                    }
                }
                .padding(18)
            }
        }
        .frame(width: 540, height: 560)
        .background(CloakTheme.canvas)
    }

    private var resolvedPreviewIcon: NSImage {
        if draft.presetID == "custom", let customPreview {
            return customPreview
        }
        let preset = DisguisePreset.preset(for: draft.presetID) ?? DisguisePreset.builtIn[0]
        return IconRenderer.renderPresetIcon(preset, size: 128)
    }

    private func importCustomIcon() {
        let panel = NSOpenPanel()
        panel.title = "选择自定义图标图片，或选择一个 .app 借用其图标"
        panel.allowedContentTypes = [.png, .jpeg, .icns, .tiff, .applicationBundle]
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK, let url = panel.url else { return }

        let image: NSImage?
        if url.pathExtension.lowercased() == "app" {
            image = NSWorkspace.shared.icon(forFile: url.path)
        } else {
            image = NSImage(contentsOf: url)
        }

        guard let validImage = image,
              let savedFilename = PersistenceStore.shared.saveCustomIcon(validImage, for: draft.id) else {
            return
        }

        draft.presetID = "custom"
        draft.customIconFilename = savedFilename
        customPreview = validImage
    }
}
