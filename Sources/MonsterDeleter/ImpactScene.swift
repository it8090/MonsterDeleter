import SwiftUI

struct Playback {
    enum Phase {
        case approach
        case moving
        case moved(Date)
    }

    let target: TrashTarget
    let startedAt = Date.now
    let reduceMotion: Bool
    var phase = Phase.approach

    var approachDuration: Double { reduceMotion ? 0.55 : 1.95 }
    var outroDuration: Double { reduceMotion ? 0.55 : 1.12 }
    var canCancel: Bool {
        if case .approach = phase { return true }
        return false
    }
}

struct ImpactScene: View {
    let session: Session
    let cancel: () -> Void

    var body: some View {
        if let playback = session.playback {
            ZStack {
                Color.black.opacity(0.57)
                    .ignoresSafeArea()

                VStack(spacing: 10) {
                    Text(title(for: playback.phase))
                        .font(.system(size: 29, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.ivory)
                        .accessibilityAddTraits(.isHeader)

                    Text(playback.target.name)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Palette.textMuted)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .frame(maxWidth: 500)

                    TimelineView(.animation(minimumInterval: 1.0 / 60)) { timeline in
                        Canvas { context, size in
                            draw(in: context, size: size, date: timeline.date, playback: playback)
                        }
                    }
                    .frame(maxWidth: 608)
                    .frame(height: 258)
                    .accessibilityHidden(true)

                    if playback.canCancel {
                        Button("取消", action: cancel)
                            .buttonStyle(MonsterButtonStyle(prominent: false))
                            .keyboardShortcut(.cancelAction)
                    } else {
                        Color.clear.frame(height: 42).accessibilityHidden(true)
                    }
                }
                .padding(29)
                .frame(maxWidth: 670)
                .background(Palette.ink.gradient, in: RoundedRectangle(cornerRadius: 26))
                .overlay(RoundedRectangle(cornerRadius: 26).strokeBorder(Palette.mint.opacity(0.22)))
                .shadow(color: .black.opacity(0.28), radius: 32, y: 14)
                .padding(24)
            }
            .preferredColorScheme(.dark)
        }
    }

    private func title(for phase: Playback.Phase) -> String {
        switch phase {
        case .approach: "怪兽出击"
        case .moving: "正在移到废纸篓"
        case .moved: "已移到废纸篓"
        }
    }

    private func draw(in context: GraphicsContext, size: CGSize, date: Date, playback: Playback) {
        let width = size.width
        let height = size.height
        let ground = height * 0.81
        let pace = min(1, max(0, date.timeIntervalSince(playback.startedAt) / playback.approachDuration))
        let after: Double? = if case let .moved(when) = playback.phase {
            min(1, max(0, date.timeIntervalSince(when) / playback.outroDuration))
        } else { nil }

        let focus = CGPoint(x: width * 0.675, y: ground - 52)
        let arena = CGRect(x: 0, y: 8, width: width, height: height - 12)
        context.fill(Path(roundedRect: arena, cornerRadius: 17), with: .radialGradient(
            Gradient(colors: [Color(red: 0.15, green: 0.30, blue: 0.28), Palette.deep]),
            center: focus, startRadius: 0, endRadius: width * 0.60))
        context.stroke(Path(roundedRect: arena.insetBy(dx: 0.5, dy: 0.5), cornerRadius: 17),
                       with: .color(Palette.mint.opacity(0.13)))

        context.stroke(Path { line in
            line.move(to: CGPoint(x: width * 0.09, y: ground + 7))
            line.addLine(to: CGPoint(x: width * 0.91, y: ground + 7))
        }, with: .color(Palette.mint.opacity(0.26)), style: StrokeStyle(lineWidth: 1, dash: [3, 7]))

        for (x, y) in [(0.10, 0.30), (0.29, 0.19), (0.63, 0.27), (0.85, 0.39), (0.91, 0.19)] {
            let star = MonsterArt.star(at: CGPoint(x: width * x, y: height * y), radius: x > 0.8 ? 5 : 3)
            context.fill(star, with: .color(Palette.mint.opacity(0.44)))
        }

        let walk = min(1, pace / 0.69)
        let step = sin(walk * 6 * .pi) * min(1, (1 - walk) * 16)
        let windup = min(1, max(0, (pace - 0.72) / 0.19))
        let strike = min(1, max(0, (pace - 0.90) / 0.10))
        let departure = min(1, max(0, ((after ?? 0) - 0.37) / 0.63))
        let x = playback.reduceMotion ? width * 0.42 : width * (0.16 + 0.36 * walk + 0.35 * departure)
        let y = playback.reduceMotion ? ground : ground - abs(step) * 8 - sin(departure * .pi) * 33
        let scale = min(1.06, width / 475)

        var monster = context
        if !playback.reduceMotion { monster.opacity = 1 - departure }
        monster.fill(Path(ellipseIn: CGRect(x: x - 45 * scale, y: ground - 4, width: 115 * scale, height: 13)),
                     with: .color(Palette.ink.opacity(0.61)))

        if after == nil {
            drawTarget(in: context, center: focus, folder: playback.target.isDirectory, moved: false)
        } else if playback.reduceMotion {
            drawTarget(in: context, center: focus, folder: false, moved: true)
        } else if let after {
            drawBurst(in: context, center: focus, progress: after)
        }

        let kick = after.map { max(0, 1 - $0 * 3.8) } ?? strike
        MonsterArt.draw(in: monster, at: CGPoint(x: x, y: y), scale: scale,
                        step: playback.reduceMotion ? 0 : step,
                        kick: playback.reduceMotion ? 0 : kick,
                        lean: playback.reduceMotion ? 0 : -8 * windup * (1 - strike) + 9 * kick)
    }

    private func drawTarget(in context: GraphicsContext, center: CGPoint, folder: Bool, moved: Bool) {
        let rect = CGRect(x: center.x - 29, y: center.y - 32, width: 58, height: 64)
        let target = Path(roundedRect: rect, cornerRadius: 12)
        context.fill(target, with: .color(Palette.ink))
        context.stroke(target, with: .color(Palette.mint.opacity(0.75)), lineWidth: 1.5)
        let symbol = moved ? "checkmark" : (folder ? "folder.fill" : "doc.fill")
        context.draw(Text(Image(systemName: symbol)).font(.system(size: 25, weight: .medium)).foregroundColor(Palette.mint),
                     at: center)
    }

    private func drawBurst(in context: GraphicsContext, center: CGPoint, progress: Double) {
        guard progress < 0.86 else { return }
        let opacity = 1 - progress / 0.86
        let radius = CGFloat(14 + progress * 100)
        context.stroke(Path(ellipseIn: CGRect(x: center.x - radius, y: center.y - radius,
                                             width: radius * 2, height: radius * 2)),
                       with: .color(Palette.amber.opacity(opacity * 0.74)), lineWidth: 2)
        for index in 0..<12 {
            let angle = Double(index) * .pi / 6 + 0.27
            let distance = 11 + progress * Double(72 + 10 * (index % 4))
            let point = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
            let star = MonsterArt.star(at: point, radius: max(1, CGFloat(10 - progress * 10 - Double(index % 3))))
            let color = index.isMultiple(of: 2) ? Palette.amber : Palette.mint
            context.fill(star, with: .color(color.opacity(opacity)))
        }
    }
}
