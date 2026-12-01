import AppKit

@MainActor
final class ImpactSound {
    private var player: NSSound?

    func play() {
        if player == nil { player = NSSound(data: Self.wave()) }
        player?.stop()
        player?.play()
    }

    private static func wave() -> Data {
        let rate: UInt32 = 22_050
        let samples = Int(Double(rate) * 0.36)
        let byteCount = UInt32(samples * 2)
        var wave = Data("RIFF".utf8)
        wave.appendLittleEndian(36 + byteCount)
        wave.append(contentsOf: "WAVEfmt ".utf8)
        wave.appendLittleEndian(UInt32(16))
        wave.appendLittleEndian(UInt16(1))
        wave.appendLittleEndian(UInt16(1))
        wave.appendLittleEndian(rate)
        wave.appendLittleEndian(rate * 2)
        wave.appendLittleEndian(UInt16(2))
        wave.appendLittleEndian(UInt16(16))
        wave.append(contentsOf: "data".utf8)
        wave.appendLittleEndian(byteCount)

        var random: UInt32 = 8_017
        var softNoise = 0.0
        for sample in 0..<samples {
            let t = Double(sample) / Double(rate)
            random = random &* 1_664_525 &+ 1_013_904_223
            softNoise = 0.55 * softNoise + 0.45 * (Double(random) / Double(UInt32.max) * 2 - 1)
            let thump = sin(2 * .pi * (97 * t - 100 * t * t)) * exp(-13 * t)
            let snap = softNoise * exp(-34 * t)
            let envelope = min(t / 0.003, 1) * min((0.36 - t) / 0.025, 1)
            wave.appendLittleEndian(Int16((thump * 0.56 + snap * 0.38) * envelope * 25_000))
        }
        return wave
    }
}

private extension Data {
    mutating func appendLittleEndian<T: FixedWidthInteger>(_ value: T) {
        var encoded = value.littleEndian
        Swift.withUnsafeBytes(of: &encoded) { append(contentsOf: $0) }
    }
}
