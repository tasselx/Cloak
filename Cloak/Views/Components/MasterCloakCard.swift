import SwiftUI

struct MasterCloakCard: View {
    @ObservedObject var store: CloakStore

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Circle()
                    .fill(store.isAnyCloaked ? CloakTheme.activeGreen : CloakTheme.mutedText)
                    .frame(width: 8, height: 8)
                    .shadow(color: store.isAnyCloaked ? CloakTheme.activeGreen.opacity(0.6) : .clear, radius: 4)

                Text(store.isAnyCloaked ? "隐匿保护中" : "原始显形状态")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(CloakTheme.primaryText)

                Spacer()

                Text("\(store.cloakedCount)/\(store.items.count)")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundStyle(CloakTheme.secondaryText)
            }

            Button {
                store.toggleAll()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: store.isAnyCloaked ? "eye" : "eye.slash.fill")
                        .font(.system(size: 12, weight: .semibold))
                    Text(store.isAnyCloaked ? "一键恢复原状" : "一键全部伪装")
                        .font(.system(size: 12.5, weight: .semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(store.isAnyCloaked ? Color.white.opacity(0.10) : Color.white)
                )
                .foregroundStyle(store.isAnyCloaked ? CloakTheme.primaryText : Color.black)
            }
            .buttonStyle(.plain)
            .disabled(store.items.isEmpty || store.isBusy)
            .opacity(store.items.isEmpty ? 0.45 : 1.0)

            HStack {
                Text("全局快捷键")
                    .font(.system(size: 10.5))
                    .foregroundStyle(CloakTheme.mutedText)
                Spacer()
                Text(store.settings.globalHotKeyEnabled ? "⌃⌥⌘C" : "已关闭")
                    .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(CloakTheme.secondaryText)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 4))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(CloakTheme.surface)
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(
                            store.isAnyCloaked ? CloakTheme.activeGreen.opacity(0.28) : CloakTheme.hairline,
                            lineWidth: 1
                        )
                )
        )
    }
}
