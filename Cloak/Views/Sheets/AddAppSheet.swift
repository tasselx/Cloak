import AppKit
import SwiftUI

struct AddAppSheet: View {
    enum SourceTab: String, CaseIterable, Identifiable {
        case dock = "Dock 挂载"
        case running = "正在运行"
        case all = "全部应用"

        var id: String { rawValue }
    }

    @ObservedObject var store: CloakStore
    @Environment(\.dismiss) private var dismiss

    @State private var selectedTab: SourceTab = .dock
    @State private var dockApps: [InstalledAppInfo] = []
    @State private var installedApps: [InstalledAppInfo] = []
    @State private var searchQuery = ""
    @State private var isLoading = true

    private var activeList: [InstalledAppInfo] {
        switch selectedTab {
        case .dock:
            return dockApps
        case .running:
            return dockApps.filter(\.isRunning)
        case .all:
            return installedApps
        }
    }

    private var filteredApps: [InstalledAppInfo] {
        let trimmed = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return activeList }
        return activeList.filter {
            $0.name.localizedCaseInsensitiveContains(trimmed)
                || ($0.dockLabel?.localizedCaseInsensitiveContains(trimmed) ?? false)
                || $0.bundleIdentifier.localizedCaseInsensitiveContains(trimmed)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("添加需要保护的应用")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(CloakTheme.primaryText)
                    Text("已自动扫描当前 Dock 常驻与正在运行的应用，支持一键加入伪装列表")
                        .font(.system(size: 11.5))
                        .foregroundStyle(CloakTheme.secondaryText)
                }
                Spacer()
                Button {
                    Task { await reloadApps() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("重新扫描 Dock 与本地应用")

                Button("完成") {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding(18)

            // Source Tabs + Search
            VStack(spacing: 10) {
                HStack(spacing: 6) {
                    ForEach(SourceTab.allCases) { tab in
                        let isSelected = selectedTab == tab
                        Button {
                            selectedTab = tab
                        } label: {
                            HStack(spacing: 5) {
                                Text(tab.rawValue)
                                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                                Text("\(count(for: tab))")
                                    .font(.system(size: 10.5, design: .monospaced))
                                    .foregroundStyle(isSelected ? Color.black.opacity(0.65) : CloakTheme.mutedText)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(isSelected ? Color.white : CloakTheme.surface)
                            )
                            .foregroundStyle(isSelected ? Color.black : CloakTheme.secondaryText)
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .strokeBorder(isSelected ? Color.clear : CloakTheme.hairline)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(CloakTheme.mutedText)
                    TextField("搜索应用名称、Dock 标签或 Bundle ID…", text: $searchQuery)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(CloakTheme.hairline))
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 12)

            Divider().overlay(CloakTheme.hairline)

            // List
            if isLoading {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("正在扫描 Dock 挂载与本地应用…")
                        .font(.system(size: 12))
                        .foregroundStyle(CloakTheme.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filteredApps.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "app.dashed")
                        .font(.system(size: 28))
                        .foregroundStyle(CloakTheme.mutedText)
                    Text("未找到匹配的应用")
                        .font(.system(size: 13))
                        .foregroundStyle(CloakTheme.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 6) {
                        ForEach(filteredApps) { app in
                            let alreadyAdded = store.items.contains { $0.originalPath == app.path }
                            HStack(spacing: 12) {
                                Image(nsImage: IconRenderer.currentAppIcon(at: app.path))
                                    .resizable()
                                    .interpolation(.high)
                                    .frame(width: 32, height: 32)
                                    .opacity(app.isSystemProtected ? 0.6 : 1.0)

                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(app.dockLabel ?? app.name)
                                            .font(.system(size: 13, weight: .medium))
                                            .foregroundStyle(app.isSystemProtected ? CloakTheme.secondaryText : CloakTheme.primaryText)
                                            .lineLimit(1)

                                        if app.isPinnedInDock {
                                            Text("Dock 常驻")
                                                .font(.system(size: 9.5, weight: .medium))
                                                .foregroundStyle(CloakTheme.secondaryText)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1.5)
                                                .background(Color.white.opacity(0.08), in: Capsule())
                                        }

                                        if app.isRunning {
                                            HStack(spacing: 3) {
                                                Circle()
                                                    .fill(CloakTheme.activeGreen)
                                                    .frame(width: 5, height: 5)
                                                Text("运行中")
                                                    .font(.system(size: 9.5, weight: .medium))
                                            }
                                            .foregroundStyle(CloakTheme.activeGreen)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 1.5)
                                            .background(CloakTheme.activeGreen.opacity(0.12), in: Capsule())
                                        }

                                        if app.isSystemProtected {
                                            Text("SIP 保护")
                                                .font(.system(size: 9.5, weight: .medium))
                                                .foregroundStyle(CloakTheme.warningAmber)
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1.5)
                                                .background(CloakTheme.warningAmber.opacity(0.12), in: Capsule())
                                        }
                                    }
                                    Text(app.bundleIdentifier.isEmpty ? app.path : app.bundleIdentifier)
                                        .font(.system(size: 11))
                                        .foregroundStyle(CloakTheme.mutedText)
                                        .lineLimit(1)
                                }

                                Spacer()

                                if alreadyAdded {
                                    Label("已添加", systemImage: "checkmark")
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(CloakTheme.activeGreen)
                                } else if app.isSystemProtected {
                                    Text("不可改图标")
                                        .font(.system(size: 11))
                                        .foregroundStyle(CloakTheme.mutedText)
                                } else {
                                    Button("添加") {
                                        store.addApp(app)
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(CloakTheme.hairline))
                        }
                    }
                    .padding(18)
                }
            }

            Divider().overlay(CloakTheme.hairline)

            HStack {
                Button {
                    dismiss()
                    store.addAppFromOpenPanel()
                } label: {
                    Label("从访达选择其他应用…", systemImage: "folder")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                .foregroundStyle(CloakTheme.secondaryText)

                Spacer()

                Text("Dock 挂载 \(dockApps.count) 个 · 本地共 \(installedApps.count) 个")
                    .font(.system(size: 11))
                    .foregroundStyle(CloakTheme.mutedText)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
        }
        .frame(width: 580, height: 540)
        .background(CloakTheme.canvas)
        .task {
            await reloadApps()
        }
    }

    private func count(for tab: SourceTab) -> Int {
        switch tab {
        case .dock: return dockApps.count
        case .running: return dockApps.filter(\.isRunning).count
        case .all: return installedApps.count
        }
    }

    private func reloadApps() async {
        isLoading = true
        let scanned = await Task.detached(priority: .userInitiated) {
            (AppDiscoveryService.scanDockApps(), AppDiscoveryService.scanInstalledApps())
        }.value
        dockApps = scanned.0
        installedApps = scanned.1
        isLoading = false
    }
}
