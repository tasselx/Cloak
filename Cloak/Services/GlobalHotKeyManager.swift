import Carbon
import Foundation

final class GlobalHotKeyManager {
    static let shared = GlobalHotKeyManager()

    private var cloakHotKeyRef: EventHotKeyRef?
    private var hideWindowsHotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var onToggleCloak: (() -> Void)?
    private var onHideWindows: (() -> Void)?

    private init() {}

    /// Registers global hotkeys without requiring Accessibility permission:
    /// - Control + Option + Command + C: Toggle Cloak / Restore All
    /// - Control + Option + Command + H: Quick Hide Managed App Windows
    func register(onToggleCloak: @escaping () -> Void, onHideWindows: @escaping () -> Void) {
        unregister()
        self.onToggleCloak = onToggleCloak
        self.onHideWindows = onHideWindows

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let userData, let event else { return noErr }
                var hotKeyID = EventHotKeyID()
                let err = GetEventParameter(
                    event,
                    EventParamName(kEventParamDirectObject),
                    EventParamType(typeEventHotKeyID),
                    nil,
                    MemoryLayout<EventHotKeyID>.size,
                    nil,
                    &hotKeyID
                )
                guard err == noErr else { return noErr }

                let manager = Unmanaged<GlobalHotKeyManager>.fromOpaque(userData).takeUnretainedValue()
                DispatchQueue.main.async {
                    if hotKeyID.id == 1 {
                        manager.onToggleCloak?()
                    } else if hotKeyID.id == 2 {
                        manager.onHideWindows?()
                    }
                }
                return noErr
            },
            1,
            &eventType,
            selfPtr,
            &eventHandlerRef
        )

        guard status == noErr else { return }

        let modifiers = UInt32(controlKey | optionKey | cmdKey)

        let cloakID = EventHotKeyID(signature: OSType(0x434C4F4B), id: 1) // 'CLOK'
        RegisterEventHotKey(UInt32(kVK_ANSI_C), modifiers, cloakID, GetApplicationEventTarget(), 0, &cloakHotKeyRef)

        let hideID = EventHotKeyID(signature: OSType(0x434C4F4B), id: 2)
        RegisterEventHotKey(UInt32(kVK_ANSI_H), modifiers, hideID, GetApplicationEventTarget(), 0, &hideWindowsHotKeyRef)
    }

    func unregister() {
        if let cloakHotKeyRef {
            UnregisterEventHotKey(cloakHotKeyRef)
            self.cloakHotKeyRef = nil
        }
        if let hideWindowsHotKeyRef {
            UnregisterEventHotKey(hideWindowsHotKeyRef)
            self.hideWindowsHotKeyRef = nil
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
        onToggleCloak = nil
        onHideWindows = nil
    }
}
