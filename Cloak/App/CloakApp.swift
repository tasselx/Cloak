import SwiftUI

@main
struct CloakApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var store = CloakStore()

    var body: some Scene {
        WindowGroup("Cloak · 隐衣") {
            MainWindowView(store: store)
                .preferredColorScheme(.dark)
                .onAppear {
                    appDelegate.store = store
                }
        }
        .defaultSize(width: 960, height: 640)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("添加应用…") {
                    store.showingAddSheet = true
                }
                .keyboardShortcut("n", modifiers: .command)
            }

            CommandMenu("隐衣") {
                Button(store.isAnyCloaked ? "一键恢复原状" : "一键全部伪装") {
                    store.toggleAll()
                }
                .keyboardShortcut("c", modifiers: [.control, .option, .command])

                Divider()

                Button("工作模式（启用伪装）") {
                    store.switchMode(to: .work)
                }
                Button("个人模式（恢复原状）") {
                    store.switchMode(to: .personal)
                }

                Divider()

                Button(store.settings.menuBarIconsHidden ? "展开菜单栏图标" : "隐藏菜单栏图标") {
                    store.toggleMenuBarIcons()
                }
                Button(store.settings.notificationPrivacyEnabled ? "关闭通知防窥遮罩" : "开启通知防窥遮罩") {
                    store.toggleNotificationPrivacy()
                }

                Divider()

                Button("快速隐藏受管应用窗口") {
                    store.hideAllManagedWindows()
                }
                .keyboardShortcut("h", modifiers: [.control, .option, .command])

                Button("刷新 Dock") {
                    store.refreshDockManually()
                }
            }
        }
    }
}
