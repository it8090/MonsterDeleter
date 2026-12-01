import CoreGraphics
import Foundation
import Testing
@testable import MonsterDeleter

struct SceneTests {
    @Test func followsOriginalFrameTiming() {
        let timing = SceneTiming(reducedMotion: false)
        #expect(SceneTiming.frameRate == 8)
        #expect(timing.enter == 5.5)
        #expect(timing.impact * SceneTiming.frameRate == 5)
        #expect(timing.kick * SceneTiming.frameRate == 15)
        #expect(timing.exit == 5.75)
    }

    @Test func keepsTheChoicesVisibleAtTheScreenEdges() {
        let screen = CGSize(width: 1_280, height: 720)
        let left = SceneGeometry(viewport: screen, anchor: CGPoint(x: 15, y: 710), actorWidth: 140)
        #expect(left.mirrored)
        #expect(left.walking(progress: 0).minX >= screen.width)
        #expect(left.choices.y <= screen.height - 26)

        let right = SceneGeometry(viewport: screen, anchor: CGPoint(x: 1_200, y: 15), actorWidth: 140)
        #expect(!right.mirrored)
        #expect(right.walking(progress: 0).maxX == 0)
        #expect(right.walking(progress: 1) == right.actor)
        #expect(right.bubble.y >= 19)
        #expect(right.flying(progress: 1).minX > screen.width)
    }

    @MainActor @Test func loadsTheOriginalAnimationAndAudioResources() throws {
        let directory = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Support/Media")
        let media = try SceneMedia(directory: directory)
        #expect(media.targeting.width == 1_375)
        #expect(media.point.frames.count == 4)
        for sheet in [media.walk, media.kick, media.explosion, media.board, media.fly] {
            #expect(sheet.frames.count == 15)
        }
        #expect(media.explosion.frames.first?.height == 300)
        _ = try SceneAudio(directory: directory)
    }
}
