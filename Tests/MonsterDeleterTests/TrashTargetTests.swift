import AppKit
import Foundation
import Testing
@testable import MonsterDeleter

struct TrashTargetTests {
    private let manager = FileManager.default

    @Test func requiresOneLocalItem() throws {
        let path = URL(fileURLWithPath: "/tmp/test-file")
        #expect(throws: TrashError.selectOne) { try TrashTarget(selection: []) }
        #expect(throws: TrashError.selectOne) { try TrashTarget(selection: [path, path]) }
        let webpage = try #require(URL(string: "https://example.com/"))
        #expect(throws: TrashError.notAFile) { try TrashTarget(selection: [webpage]) }
    }

    @Test func rejectsRootAndHome() {
        #expect(throws: TrashError.protectedLocation) { try TrashTarget(selection: [URL(fileURLWithPath: "/")]) }
        #expect(throws: TrashError.protectedLocation) { try TrashTarget(selection: [manager.homeDirectoryForCurrentUser]) }
    }

    @Test func leavesAReplacementAtTheSamePathUntouched() throws {
        try withTemporaryDirectory { directory in
            let file = directory.appendingPathComponent("target.txt")
            let original = directory.appendingPathComponent("original.txt")
            try Data("original".utf8).write(to: file)
            let target = try TrashTarget(selection: [file])
            try manager.moveItem(at: file, to: original)
            try Data("replacement".utf8).write(to: file)

            #expect(throws: TrashError.changed) { try target.moveToTrash() }
            #expect(try Data(contentsOf: file) == Data("replacement".utf8))
            #expect(try Data(contentsOf: original) == Data("original".utf8))
        }
    }

    @Test func trashesAFileWithoutLosingItsContents() throws {
        try withTemporaryDirectory { directory in
            let file = directory.appendingPathComponent("怪兽文件-\(UUID().uuidString).txt")
            let contents = Data("recoverable".utf8)
            try contents.write(to: file)

            let target = try TrashTarget(selection: [file])
            #expect(target.name == file.lastPathComponent)
            #expect(!target.isDirectory)
            let destination = try #require(try target.moveToTrash())
            #expect(!manager.fileExists(atPath: file.path))
            #expect(throws: TrashError.protectedLocation) { try TrashTarget(selection: [destination]) }
            try manager.moveItem(at: destination, to: file)
            #expect(try Data(contentsOf: file) == contents)
        }
    }

    @Test func trashesAFolderAndItsContentsTogether() throws {
        try withTemporaryDirectory { directory in
            let folder = directory.appendingPathComponent("怪兽文件夹-\(UUID().uuidString)", isDirectory: true)
            let file = folder.appendingPathComponent("nested.txt")
            try manager.createDirectory(at: folder, withIntermediateDirectories: false)
            try Data("nested".utf8).write(to: file)

            let target = try TrashTarget(selection: [folder])
            #expect(target.isDirectory)
            let destination = try #require(try target.moveToTrash())
            #expect(!manager.fileExists(atPath: folder.path))
            try manager.moveItem(at: destination, to: folder)
            #expect(try Data(contentsOf: file) == Data("nested".utf8))
        }
    }

    @Test func trashesASymbolicLinkAndLeavesItsDestination() throws {
        try withTemporaryDirectory { directory in
            let link = directory.appendingPathComponent("怪兽链接-\(UUID().uuidString)")
            let file = directory.appendingPathComponent("keep.txt")
            try Data("keep".utf8).write(to: file)
            try manager.createSymbolicLink(at: link, withDestinationURL: file)

            let target = try TrashTarget(selection: [link])
            #expect(target.name == link.lastPathComponent)
            let destination = try #require(try target.moveToTrash())
            #expect(!manager.fileExists(atPath: link.path))
            #expect(try Data(contentsOf: file) == Data("keep".utf8))
            try manager.moveItem(at: destination, to: link)
            #expect(try manager.destinationOfSymbolicLink(atPath: link.path) == file.path)
        }
    }

    private func withTemporaryDirectory(body: (URL) throws -> Void) throws {
        let directory = manager.temporaryDirectory.appendingPathComponent("MonsterDeleterTests-\(UUID().uuidString)")
        try manager.createDirectory(at: directory, withIntermediateDirectories: false)
        defer { try? manager.removeItem(at: directory) }
        try body(directory)
    }
}

@MainActor
struct FinderSelectionTests {
    @Test func readsFileURLsFromFinder() {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let url = URL(fileURLWithPath: "/tmp/双字 测试.txt")
        #expect(board.writeObjects([url as NSURL]))
        #expect(FinderSelection.read(from: board) == [url])
    }

    @Test func acceptsLegacyFinderPaths() {
        let board = NSPasteboard.withUniqueName()
        defer { board.releaseGlobally() }
        let type = NSPasteboard.PasteboardType("NSFilenamesPboardType")
        board.declareTypes([type], owner: nil)
        let paths = ["/tmp/文件夹 测试", "/tmp/另一个.txt"]
        #expect(board.setPropertyList(paths, forType: type))
        #expect(FinderSelection.read(from: board).map(\.path) == paths)
    }
}
