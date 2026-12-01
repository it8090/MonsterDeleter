import Foundation

struct TrashTarget: Sendable {
    let url: URL
    let isDirectory: Bool
    private let identity: Identity

    var name: String { url.lastPathComponent }

    init(selection: [URL]) throws {
        guard selection.count == 1, let selected = selection.first else {
            throw TrashError.selectOne
        }
        guard selected.isFileURL, selected.path.hasPrefix("/") else {
            throw TrashError.notAFile
        }
        guard selected.path != "/", ![".", ".."].contains(selected.lastPathComponent) else {
            throw TrashError.protectedLocation
        }

        // Resolve the containing directory while keeping the selected symlink itself intact.
        let parent = selected.deletingLastPathComponent().resolvingSymlinksInPath()
        let url = parent.appendingPathComponent(selected.lastPathComponent, isDirectory: false)
        let manager = FileManager.default
        let home = manager.homeDirectoryForCurrentUser.resolvingSymlinksInPath()
        let volume = try? parent.resourceValues(forKeys: [.volumeURLKey]).volume
        let trash = try? manager.url(for: .trashDirectory, in: .userDomainMask,
                                     appropriateFor: parent, create: false)
        guard url.path != home.path, url.path != volume?.path,
              !Self.isInside(url, directory: home.appendingPathComponent(".Trash")),
              !Self.isInside(url, directory: trash) else {
            throw TrashError.protectedLocation
        }

        let attributes = try manager.attributesOfItem(atPath: url.path)
        self.url = url
        self.isDirectory = attributes[.type] as? FileAttributeType == .typeDirectory
        self.identity = try Identity(attributes: attributes)
    }

    @discardableResult
    func moveToTrash() throws -> URL? {
        let manager = FileManager.default
        let currentIdentity = try Identity(attributes: manager.attributesOfItem(atPath: url.path))
        guard currentIdentity == identity else { throw TrashError.changed }

        var destination: NSURL?
        try manager.trashItem(at: url, resultingItemURL: &destination)
        return destination as URL?
    }

    private static func isInside(_ url: URL, directory: URL?) -> Bool {
        guard let directory else { return false }
        let components = directory.resolvingSymlinksInPath().pathComponents
        return url.pathComponents.starts(with: components)
    }

    private struct Identity: Equatable, Sendable {
        let device: UInt64
        let inode: UInt64
        let creation: Date?

        init(attributes: [FileAttributeKey: Any]) throws {
            guard let device = attributes[.systemNumber] as? NSNumber,
                  let inode = attributes[.systemFileNumber] as? NSNumber else {
                throw TrashError.unreadable
            }
            self.device = device.uint64Value
            self.inode = inode.uint64Value
            self.creation = attributes[.creationDate] as? Date
        }
    }
}

enum TrashError: LocalizedError, Equatable {
    case selectOne
    case notAFile
    case protectedLocation
    case unreadable
    case changed

    var errorDescription: String? {
        switch self {
        case .selectOne: "请选择一个文件或文件夹。"
        case .notAFile: "请选择 Mac 上的文件或文件夹。"
        case .protectedLocation: "这个位置受保护，无法移到废纸篓。"
        case .unreadable: "无法识别这个项目，请重新选取。"
        case .changed: "原位置的项目已经被替换，请重新选取。"
        }
    }
}
