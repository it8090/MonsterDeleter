import CoreGraphics
import Foundation
import ImageIO
import SwiftUI

struct SceneMedia {
    let directory: URL
    let targeting: CGImage
    let walk: SpriteSheet
    let point: SpriteSheet
    let kick: SpriteSheet
    let explosion: SpriteSheet
    let board: SpriteSheet
    let fly: SpriteSheet

    init(directory: URL) throws {
        self.directory = directory
        targeting = try Self.readImage(directory.appendingPathComponent("targeting.png"))
        walk = try SpriteSheet(directory.appendingPathComponent("walk.png"))
        point = try SpriteSheet(directory.appendingPathComponent("point.png"), indices: [11, 12, 13, 14])
        kick = try SpriteSheet(directory.appendingPathComponent("kick.png"))
        explosion = try SpriteSheet(directory.appendingPathComponent("explosion.png"), maxPixelSize: 1_125)
        board = try SpriteSheet(directory.appendingPathComponent("board.png"))
        fly = try SpriteSheet(directory.appendingPathComponent("fly.png"))
    }

    static func readImage(_ url: URL, maxPixelSize: Int? = nil) throws -> CGImage {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            throw SceneMediaError.invalidResource(url.lastPathComponent)
        }
        let image: CGImage?
        if let maxPixelSize {
            image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceThumbnailMaxPixelSize: maxPixelSize,
                kCGImageSourceShouldCacheImmediately: true
            ] as CFDictionary)
        } else {
            image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
        }
        guard let image else { throw SceneMediaError.invalidResource(url.lastPathComponent) }
        return image
    }
}

struct SpriteSheet {
    let frames: [CGImage]
    let aspect: CGFloat

    init(_ url: URL, indices: [Int] = Array(0..<15), maxPixelSize: Int? = nil) throws {
        let atlas = try SceneMedia.readImage(url, maxPixelSize: maxPixelSize)
        let cellWidth = atlas.width / 5
        let cellHeight = atlas.height / 3
        guard cellWidth > 0, cellHeight > 0 else {
            throw SceneMediaError.invalidResource(url.lastPathComponent)
        }
        frames = try indices.map { index in
            let cell = CGRect(x: index % 5 * cellWidth, y: index / 5 * cellHeight,
                              width: cellWidth, height: cellHeight)
            guard let frame = atlas.cropping(to: cell) else {
                throw SceneMediaError.invalidResource(url.lastPathComponent)
            }
            return frame
        }
        aspect = CGFloat(cellWidth) / CGFloat(cellHeight)
    }

    func image(elapsed: Double, loop: Bool = false) -> Image {
        let frame = max(0, Int(elapsed * SceneTiming.frameRate + 0.0001))
        let index = loop ? frame % frames.count : min(frame, frames.count - 1)
        return Image(decorative: frames[index], scale: 1, orientation: .up)
    }
}

enum SceneMediaError: LocalizedError {
    case invalidResource(String)

    var errorDescription: String? {
        switch self {
        case .invalidResource(let name): "无法加载演出素材 \(name)。请重新安装应用。"
        }
    }
}
