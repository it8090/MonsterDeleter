import AVFoundation
import Foundation

@MainActor
final class SceneAudio {
    private let music: AVAudioPlayer
    private let voice: AVAudioPlayer
    private let impact: AVAudioPlayer

    init(directory: URL) throws {
        music = try AVAudioPlayer(contentsOf: directory.appendingPathComponent("music.mp3"))
        voice = try AVAudioPlayer(contentsOf: directory.appendingPathComponent("voice.m4a"))
        impact = try AVAudioPlayer(contentsOf: directory.appendingPathComponent("impact.m4a"))
        music.numberOfLoops = -1
        music.volume = 0.5
        voice.volume = 1
        impact.volume = 0.3
    }

    func startMusic() { play(music) }
    func speak() { play(voice) }
    func strike() { play(impact) }

    func stop() {
        for track in [music, voice, impact] { track.stop() }
    }

    private func play(_ track: AVAudioPlayer) {
        track.currentTime = 0
        track.play()
    }
}
