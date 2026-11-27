import SwiftUI

struct DisguisePreset: Identifiable, Hashable, Codable {
    let id: String
    let displayName: String
    let englishName: String
    let subtitle: String
    let symbolName: String
    let topHex: String
    let bottomHex: String
    let accentHex: String

    static let builtIn: [DisguisePreset] = [
        DisguisePreset(
            id: "notes",
            displayName: "备忘录",
            englishName: "Notes",
            subtitle: "日常会议与工作纪要",
            symbolName: "note.text",
            topHex: "2C2C2E",
            bottomHex: "1C1C1E",
            accentHex: "E5B84B"
        ),
        DisguisePreset(
            id: "calculator",
            displayName: "计算器",
            englishName: "Calculator",
            subtitle: "系统实用工具",
            symbolName: "plus.forwardslash.minus",
            topHex: "2A2D32",
            bottomHex: "181A1E",
            accentHex: "D1D5DB"
        ),
        DisguisePreset(
            id: "terminal",
            displayName: "终端",
            englishName: "Terminal",
            subtitle: "命令行与脚本环境",
            symbolName: "terminal.fill",
            topHex: "1F2328",
            bottomHex: "0D1014",
            accentHex: "7EE787"
        ),
        DisguisePreset(
            id: "monitor",
            displayName: "活动监视器",
            englishName: "Activity Monitor",
            subtitle: "系统资源与进程监控",
            symbolName: "waveform.path.ecg",
            topHex: "1D2624",
            bottomHex: "101514",
            accentHex: "5CE1A6"
        ),
        DisguisePreset(
            id: "archive",
            displayName: "文档归档",
            englishName: "Archive",
            subtitle: "项目资料与文档库",
            symbolName: "folder.fill",
            topHex: "262B34",
            bottomHex: "15181E",
            accentHex: "8AB4F8"
        ),
        DisguisePreset(
            id: "diagnostics",
            displayName: "系统诊断",
            englishName: "Diagnostics",
            subtitle: "硬件与网络检测",
            symbolName: "wrench.and.screwdriver.fill",
            topHex: "29292E",
            bottomHex: "16161A",
            accentHex: "A1A1AA"
        ),
        DisguisePreset(
            id: "schedule",
            displayName: "日程表",
            englishName: "Schedule",
            subtitle: "团队排期与日历",
            symbolName: "calendar",
            topHex: "2B2629",
            bottomHex: "171517",
            accentHex: "F28B82"
        ),
        DisguisePreset(
            id: "console",
            displayName: "日志控制台",
            englishName: "Console",
            subtitle: "运行日志与调试输出",
            symbolName: "doc.text.magnifyingglass",
            topHex: "222429",
            bottomHex: "121316",
            accentHex: "C4B5FD"
        ),
        DisguisePreset(
            id: "disk",
            displayName: "磁盘工具",
            englishName: "Disk Utility",
            subtitle: "存储卷宗与备份管理",
            symbolName: "externaldrive.fill",
            topHex: "1E262B",
            bottomHex: "111518",
            accentHex: "67E8F9"
        )
    ]

    static func preset(for id: String) -> DisguisePreset? {
        builtIn.first { $0.id == id }
    }
}
