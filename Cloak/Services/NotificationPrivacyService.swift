import AppKit
import SwiftUI

@MainActor
final class NotificationPrivacyService {
    static let shared = NotificationPrivacyService()

    private var shieldPanel: NSPanel?
    private var screenObserver: NSObjectProtocol?
    private var isShieldActive: Bool = false
    private var hoverToPeek: Bool = true
    var onDismissRequested: (() -> Void)?

    private init() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.repositionPanel()
            }
        }
    }

    func apply(enabled: Bool, hoverToPeek: Bool, focusShortcutName: String? = nil) {
        let stateChanged = (enabled != isShieldActive)
        self.isShieldActive = enabled
        self.hoverToPeek = hoverToPeek

        if enabled {
            showShieldPanel()
        } else {
            hideShieldPanel()
        }

        if stateChanged, let shortcut = focusShortcutName?.trimmingCharacters(in: .whitespacesAndNewlines), !shortcut.isEmpty {
            runMacOSShortcut(named: shortcut)
        }
    }

    func openSystemNotificationSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Notifications-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    func openSystemFocusSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Focus-Settings.extension") {
            NSWorkspace.shared.open(url)
        }
    }

    func runMacOSShortcut(named name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        DispatchQueue.global(qos: .userInitiated).async {
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/shortcuts")
            task.arguments = ["run", trimmed]
            try? task.run()
        }
    }

    // MARK: - Floating Privacy Shield Panel

    private func showShieldPanel() {
        if shieldPanel == nil {
            let panel = NSPanel(
                contentRect: targetFrame(),
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.hasShadow = true
            panel.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.maximumWindow)) - 1)
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            panel.hidesOnDeactivate = false
            panel.isMovableByWindowBackground = false
            self.shieldPanel = panel
        }

        guard let panel = shieldPanel else { return }

        let hosting = NSHostingView(
            rootView: NotificationShieldOverlayView(
                hoverToPeek: hoverToPeek,
                onDisable: { [weak self] in
                    self?.onDismissRequested?()
                }
            )
        )
        panel.contentView = hosting
        panel.setFrame(targetFrame(), display: true)
        panel.orderFrontRegardless()
    }

    private func hideShieldPanel() {
        shieldPanel?.orderOut(nil)
    }

    private func repositionPanel() {
        guard isShieldActive, let panel = shieldPanel else { return }
        panel.setFrame(targetFrame(), display: true)
    }

    private func targetFrame() -> NSRect {
        let screen = NSScreen.main ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let width: CGFloat = 368
        let height: CGFloat = 104
        let marginRight: CGFloat = 14
        let marginTop: CGFloat = 12

        let x = visible.maxX - width - marginRight
        let y = visible.maxY - height - marginTop
        return NSRect(x: x, y: y, width: width, height: height)
    }
}

private struct NotificationShieldOverlayView: View {
    let hoverToPeek: Bool
    let onDisable: () -> Void

    @State private var isHovering = false

    var body: some View {
        HStack(spacing: 12) {
            CloakLogoMark(size: 32, isActive: true)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("通知防窥遮罩已启用")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(CloakTheme.primaryText)
                    Circle()
                        .fill(CloakTheme.activeGreen)
                        .frame(width: 6, height: 6)
                }
                Text(hoverToPeek ? "右上角弹窗内容已遮挡 · 移入鼠标可临时透视" : "右上角通知横幅内容已完全遮挡")
                    .font(.system(size: 11))
                    .foregroundStyle(CloakTheme.secondaryText)
            }

            Spacer()

            Button(action: onDisable) {
                Image(systemName: "xmark")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(CloakTheme.secondaryText)
                    .frame(width: 22, height: 22)
                    .background(Color.white.opacity(0.08), in: Circle())
            }
            .buttonStyle(.plain)
            .help("关闭通知防窥遮罩")
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(hex: "121317").opacity(0.96))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(Color.white.opacity(0.14), lineWidth: 1)
        )
        .opacity(hoverToPeek && isHovering ? 0.14 : 1.0)
        .animation(.easeInOut(duration: 0.18), value: isHovering)
        .onHover { hovering in
            isHovering = hovering
        }
    }
}
