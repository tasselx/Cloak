import SwiftUI

struct MainWindowView: View {
    @ObservedObject var store: CloakStore

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider().overlay(CloakTheme.hairline)
            detailWorkspace
        }
        .background(CloakTheme.canvas)
        .frame(minWidth: 880, minHeight: 580)
        .sheet(isPresented: $store.showingAddSheet) {
            AddAppSheet(store: store)
        }
        .sheet(item: $store.editingItem) { item in
            EditDisguiseSheet(store: store, item: item)
        }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 18) {
            // Brand Header
            HStack(spacing: 11) {
                CloakLogoMark(size: 34, isActive: store.isAnyCloaked)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("Cloak")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(CloakTheme.primaryText)
                        Text("隐衣")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(CloakTheme.secondaryText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1.5)
                            .background(Color.white.opacity(0.07), in: Capsule())
                    }
                    Text("Hide in plain sight.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(CloakTheme.mutedText)
                }
            }
            .padding(.top, 6)

            // Master Cloak Switch Card
            MasterCloakCard(store: store)

            // Navigation
            VStack(spacing: 4) {
                ForEach(SidebarSection.allCases) { section in
                    let selected = store.selectedSection == section
                    Button {
                        store.selectedSection = section
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: section.symbolName)
                                .font(.system(size: 13, weight: .medium))
                                .frame(width: 18)
                            Text(section.rawValue)
                                .font(.system(size: 13, weight: selected ? .semibold : .regular))
                            Spacer()
                            if section == .apps && !store.items.isEmpty {
                                Text("\(store.items.count)")
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(CloakTheme.mutedText)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .foregroundStyle(selected ? CloakTheme.primaryText : CloakTheme.secondaryText)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(selected ? Color.white.opacity(0.09) : Color.clear)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            Spacer()

            // Footer Mode Indicator
            HStack(spacing: 8) {
                Image(systemName: store.settings.activeMode.symbolName)
                    .font(.system(size: 11))
                    .foregroundStyle(store.settings.activeMode == .work ? CloakTheme.activeGreen : CloakTheme.mutedText)
                Text(store.settings.activeMode.title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(CloakTheme.secondaryText)
                Spacer()
                Text("v0.1")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(CloakTheme.mutedText)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 8))
        }
        .padding(16)
        .frame(width: 238)
        .background(CloakTheme.sidebar)
    }

    // MARK: - Detail Workspace

    private var detailWorkspace: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch store.selectedSection {
                case .apps:
                    appsWorkspace
                case .presets:
                    PresetsView(store: store)
                case .modes:
                    ModesView(store: store)
                case .settings:
                    SettingsView(store: store)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if let banner = store.statusBanner {
                HStack(spacing: 8) {
                    Image(systemName: "shield.checkered")
                        .font(.system(size: 12))
                        .foregroundStyle(CloakTheme.activeGreen)
                    Text(banner)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(CloakTheme.primaryText)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(.ultraThinMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                .shadow(color: Color.black.opacity(0.45), radius: 14, y: 6)
                .padding(.bottom, 18)
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }

    private var appsWorkspace: some View {
        VStack(spacing: 0) {
            // Top Toolbar
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("应用伪装列表")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(CloakTheme.primaryText)
                    Text("无损替换应用图标与 Dock 名称，随时一键恢复原始状态")
                        .font(.system(size: 12))
                        .foregroundStyle(CloakTheme.secondaryText)
                }

                Spacer()

                // Search
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11.5))
                        .foregroundStyle(CloakTheme.mutedText)
                    TextField("搜索应用…", text: $store.searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12.5))
                        .frame(width: 140)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(CloakTheme.hairline))

                Button {
                    store.showingAddSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                            .font(.system(size: 11.5, weight: .semibold))
                        Text("添加应用")
                            .font(.system(size: 12.5, weight: .semibold))
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6.5)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 8))
                    .foregroundStyle(Color.black)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            .padding(.bottom, 16)

            Divider().overlay(CloakTheme.hairline)

            if store.items.isEmpty {
                emptyState
            } else if store.filteredItems.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 28))
                        .foregroundStyle(CloakTheme.mutedText)
                    Text("没有匹配「\(store.searchText)」的应用")
                        .font(.system(size: 13))
                        .foregroundStyle(CloakTheme.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(store.filteredItems) { item in
                            AppRuleRow(
                                item: item,
                                onToggle: { store.toggleCloak(for: item) },
                                onEdit: { store.editingItem = item },
                                onHideWindow: {
                                    DisguiseEngine.shared.hideRunningApp(bundleID: item.bundleIdentifier)
                                },
                                onRelaunch: {
                                    DisguiseEngine.shared.relaunchApp(bundleID: item.bundleIdentifier, appPath: item.activePath)
                                },
                                onRemove: { store.removeItem(item) }
                            )
                        }
                    }
                    .padding(24)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            CloakLogoMark(size: 62, isActive: false)

            VStack(spacing: 6) {
                Text("藏于众目之下")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(CloakTheme.primaryText)
                Text("添加你想保护的 macOS 应用，一键为其披上极简办公外观，随时无损还原。")
                    .font(.system(size: 12.5))
                    .foregroundStyle(CloakTheme.secondaryText)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 380)
            }

            HStack(spacing: 10) {
                Button {
                    store.showingAddSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                        Text("从已安装应用添加")
                    }
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 9))
                    .foregroundStyle(Color.black)
                }
                .buttonStyle(.plain)

                Button {
                    store.addAppFromOpenPanel()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "folder")
                        Text("从访达选取 .app")
                    }
                    .font(.system(size: 13, weight: .medium))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 9)
                    .background(CloakTheme.surface, in: RoundedRectangle(cornerRadius: 9))
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(CloakTheme.hairlineStrong))
                    .foregroundStyle(CloakTheme.primaryText)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
