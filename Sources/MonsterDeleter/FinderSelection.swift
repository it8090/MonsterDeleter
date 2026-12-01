import AppKit

enum FinderSelection {
    static func read(from pasteboard: NSPasteboard) -> [URL] {
        let urls = pasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true])
            as? [URL] ?? []
        if !urls.isEmpty { return urls }

        let paths = pasteboard.propertyList(forType: NSPasteboard.PasteboardType("NSFilenamesPboardType"))
            as? [String] ?? []
        return paths.filter { $0.hasPrefix("/") }.map { URL(fileURLWithPath: $0) }
    }
}
