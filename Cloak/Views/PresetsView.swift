import SwiftUI

struct PresetsView: View {
    @ObservedObject var store: CloakStore

    private let columns = [
        GridItem(.adaptive(minimum: 180, maximum: 230), spacing: 14)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("伪装预设库")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(CloakTheme.primaryText)
                    Text("采用 macOS 原生极简视觉语言设计的隐匿身份，无需外部素材即可一键启用。")
                        .font(.system(size: 12.5))
                        .foregroundStyle(CloakTheme.secondaryText)
                }

                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(DisguisePreset.builtIn) { preset in
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 12) {
                                Image(nsImage: IconRenderer.renderPresetIcon(preset, size: 128))
                                    .resizable()
                                    .interpolation(.high)
                                    .frame(width: 48, height: 48)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(preset.displayName)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(CloakTheme.primaryText)
                                    Text(preset.englishName)
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundStyle(CloakTheme.mutedText)
                                }
                            }

                            Text(preset.subtitle)
                                .font(.system(size: 11.5))
                                .foregroundStyle(CloakTheme.secondaryText)
                                .lineLimit(2)

                            Divider().overlay(CloakTheme.hairline)

                            HStack(spacing: 5) {
                                let count = store.items.filter { $0.presetID == preset.id }.count
                                Image(systemName: count > 0 ? "checkmark.circle.fill" : "sparkles")
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(count > 0 ? CloakTheme.activeGreen : CloakTheme.mutedText)
                                Text(count > 0 ? "已用于 \(count) 个应用" : "可用预设")
                                    .font(.system(size: 11))
                                    .foregroundStyle(count > 0 ? CloakTheme.activeGreen : CloakTheme.mutedText)
                                Spacer()
                            }
                        }
                        .padding(14)
                        .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(CloakTheme.hairline, lineWidth: 1)
                        )
                    }
                }
            }
            .padding(24)
        }
        .background(CloakTheme.canvas)
    }
}
