import Foundation

enum PrivacyMode: String, Codable, CaseIterable, Identifiable {
    case personal
    case work

    var id: String { rawValue }

    var title: String {
        switch self {
        case .personal: return "个人模式"
        case .work: return "工作模式"
        }
    }

    var englishTitle: String {
        switch self {
        case .personal: return "Personal Mode"
        case .work: return "Work Mode"
        }
    }

    var subtitle: String {
        switch self {
        case .personal: return "所有应用保持原始图标与名称"
        case .work: return "一键启用视觉伪装，隐藏真实身份"
        }
    }

    var symbolName: String {
        switch self {
        case .personal: return "eye"
        case .work: return "eye.slash.fill"
        }
    }
}

enum SidebarSection: String, CaseIterable, Identifiable {
    case apps = "伪装列表"
    case presets = "伪装预设"
    case modes = "隐私模式"
    case settings = "偏好与扩展"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .apps: return "square.stack.3d.up"
        case .presets: return "theatermasks"
        case .modes: return "shield.lefthalf.filled"
        case .settings: return "slider.horizontal.3"
        }
    }
}

struct CloakSettings: Codable, Equatable {
    var autoRefreshDock: Bool = true
    var autoCloakOnAppLaunch: Bool = false
    var restoreAllOnQuit: Bool = false
    var globalHotKeyEnabled: Bool = true
    var activeMode: PrivacyMode = .personal

    // Menu Bar Icon Hiding
    var menuBarShieldEnabled: Bool = true
    var menuBarIconsHidden: Bool = false
    var syncMenuBarWithWorkMode: Bool = true

    // Notification Privacy Protection
    var notificationPrivacyEnabled: Bool = false
    var syncNotificationPrivacyWithWorkMode: Bool = true
    var notificationShieldHoverToPeek: Bool = true
    var focusOnShortcutName: String = ""
    var focusOffShortcutName: String = ""

    enum CodingKeys: String, CodingKey {
        case autoRefreshDock
        case autoCloakOnAppLaunch
        case restoreAllOnQuit
        case globalHotKeyEnabled
        case activeMode
        case menuBarShieldEnabled
        case menuBarIconsHidden
        case syncMenuBarWithWorkMode
        case notificationPrivacyEnabled
        case syncNotificationPrivacyWithWorkMode
        case notificationShieldHoverToPeek
        case focusOnShortcutName
        case focusOffShortcutName
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        autoRefreshDock = try c.decodeIfPresent(Bool.self, forKey: .autoRefreshDock) ?? true
        autoCloakOnAppLaunch = try c.decodeIfPresent(Bool.self, forKey: .autoCloakOnAppLaunch) ?? false
        restoreAllOnQuit = try c.decodeIfPresent(Bool.self, forKey: .restoreAllOnQuit) ?? false
        globalHotKeyEnabled = try c.decodeIfPresent(Bool.self, forKey: .globalHotKeyEnabled) ?? true
        activeMode = try c.decodeIfPresent(PrivacyMode.self, forKey: .activeMode) ?? .personal
        menuBarShieldEnabled = try c.decodeIfPresent(Bool.self, forKey: .menuBarShieldEnabled) ?? true
        menuBarIconsHidden = try c.decodeIfPresent(Bool.self, forKey: .menuBarIconsHidden) ?? false
        syncMenuBarWithWorkMode = try c.decodeIfPresent(Bool.self, forKey: .syncMenuBarWithWorkMode) ?? true
        notificationPrivacyEnabled = try c.decodeIfPresent(Bool.self, forKey: .notificationPrivacyEnabled) ?? false
        syncNotificationPrivacyWithWorkMode = try c.decodeIfPresent(Bool.self, forKey: .syncNotificationPrivacyWithWorkMode) ?? true
        notificationShieldHoverToPeek = try c.decodeIfPresent(Bool.self, forKey: .notificationShieldHoverToPeek) ?? true
        focusOnShortcutName = try c.decodeIfPresent(String.self, forKey: .focusOnShortcutName) ?? ""
        focusOffShortcutName = try c.decodeIfPresent(String.self, forKey: .focusOffShortcutName) ?? ""
    }
}

struct PersistedState: Codable {
    var items: [CloakedAppItem] = []
    var settings: CloakSettings = CloakSettings()
}
