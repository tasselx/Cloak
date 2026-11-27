import AppKit
import Foundation

final class PersistenceStore {
    static let shared = PersistenceStore()

    private let fileManager = FileManager.default
    private let baseDirectory: URL
    private let stateURL: URL
    let iconsDirectory: URL

    private init() {
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Application Support")
        self.baseDirectory = appSupport.appendingPathComponent("Cloak", isDirectory: true)
        self.stateURL = baseDirectory.appendingPathComponent("state.json")
        self.iconsDirectory = baseDirectory.appendingPathComponent("Icons", isDirectory: true)

        try? fileManager.createDirectory(at: baseDirectory, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: iconsDirectory, withIntermediateDirectories: true)
    }

    func loadState() -> PersistedState {
        guard fileManager.fileExists(atPath: stateURL.path),
              let data = try? Data(contentsOf: stateURL),
              let decoded = try? JSONDecoder().decode(PersistedState.self, from: data) else {
            return PersistedState()
        }
        return decoded
    }

    func saveState(_ state: PersistedState) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(state) else { return }
        try? data.write(to: stateURL, options: [.atomic])
    }

    func saveCustomIcon(_ image: NSImage, for itemID: UUID) -> String? {
        let filename = "\(itemID.uuidString).png"
        let destination = iconsDirectory.appendingPathComponent(filename)

        let targetSize = NSSize(width: 512, height: 512)
        let rendered = NSImage(size: targetSize)
        rendered.lockFocus()
        NSGraphicsContext.current?.imageInterpolation = .high
        image.draw(
            in: NSRect(origin: .zero, size: targetSize),
            from: NSRect(origin: .zero, size: image.size),
            operation: .copy,
            fraction: 1.0
        )
        rendered.unlockFocus()

        guard let tiff = rendered.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            return nil
        }

        do {
            try pngData.write(to: destination, options: [.atomic])
            return filename
        } catch {
            return nil
        }
    }

    func loadCustomIcon(filename: String?) -> NSImage? {
        guard let filename, !filename.isEmpty else { return nil }
        let url = iconsDirectory.appendingPathComponent(filename)
        return NSImage(contentsOf: url)
    }

    func removeCustomIcon(filename: String?) {
        guard let filename, !filename.isEmpty else { return }
        let url = iconsDirectory.appendingPathComponent(filename)
        try? fileManager.removeItem(at: url)
    }
}
