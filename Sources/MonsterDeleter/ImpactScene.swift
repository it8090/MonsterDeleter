import SwiftUI

struct SceneTiming {
    static let frameRate = 8.0
    let reducedMotion: Bool

    var fadeIn: Double { reducedMotion ? 0 : 0.8 }
    var fadeOut: Double { reducedMotion ? 0 : 0.5 }
    var walk: Double { reducedMotion ? 0 : 4.5 }
    var point: Double { reducedMotion ? 0.14 : 4 / Self.frameRate }
    var enter: Double { fadeOut + walk + point }
    var kick: Double { reducedMotion ? 0.33 : 15 / Self.frameRate }
    var impact: Double { reducedMotion ? 0.16 : 5 / Self.frameRate }
    var board: Double { reducedMotion ? 0.18 : 15 / Self.frameRate }
    var fly: Double { reducedMotion ? 0 : 2 }
    var exit: Double { kick + board + fly }
}

struct Playback {
    enum Origin { case finder, dashboard }
    enum Phase {
        case aiming(Double)
        case entering(Double)
        case confirming
        case attacking(Double)
    }

    let target: TrashTarget
    let origin: Origin
    let timing: SceneTiming
    var phase: Phase
    var anchor: CGPoint?
    var impactAt: Double?
    var didMove = false

    var canCancel: Bool { impactAt == nil }
}

struct SceneGeometry {
    static let actorHeight: CGFloat = 250

    let viewport: CGSize
    let anchor: CGPoint
    let actorWidth: CGFloat

    var mirrored: Bool { anchor.x < actorWidth + 30 && anchor.x < viewport.width / 2 }

    private var restingX: CGFloat {
        mirrored ? anchor.x + 30 : anchor.x - actorWidth - 30
    }

    private var actorY: CGFloat {
        // Keep confirmation controls on screen if the file is near the menu bar or Dock.
        let maximumY = max(54, viewport.height - Self.actorHeight - 56)
        return min(max(anchor.y - Self.actorHeight / 2 + 50, 54), maximumY)
    }

    var actor: CGRect {
        CGRect(x: restingX, y: actorY, width: actorWidth, height: Self.actorHeight)
    }

    var bubble: CGPoint {
        CGPoint(x: boundedCenter(actor.midX, margin: 110), y: actor.minY - 35)
    }

    var choices: CGPoint {
        CGPoint(x: boundedCenter(actor.midX, margin: 144), y: min(viewport.height - 26, actor.maxY + 4))
    }

    func walking(progress: Double) -> CGRect {
        let start = mirrored ? viewport.width : -actorWidth
        return actor.offsetBy(dx: (start - restingX) * pow(1 - progress, 2), dy: 0)
    }

    func flying(progress: Double) -> CGRect {
        let end = mirrored ? -actorWidth - 200 : viewport.width + 200
        return actor.offsetBy(dx: (end - restingX) * pow(progress, 2), dy: 0)
    }

    private func boundedCenter(_ x: CGFloat, margin: CGFloat) -> CGFloat {
        min(max(x, margin), max(margin, viewport.width - margin))
    }
}

struct ImpactScene: View {
    let session: Session
    let media: SceneMedia
    let confirm: () -> Void

    var body: some View {
        if let playback = session.playback {
            GeometryReader { proxy in
                let size = proxy.size
                let geometry = playback.anchor.map { anchor in
                    SceneGeometry(viewport: size, anchor: anchor,
                                  actorWidth: SceneGeometry.actorHeight * media.walk.aspect)
                }
                ZStack {
                    TimelineView(.animation(minimumInterval: 1.0 / 60)) { _ in
                        let now = ProcessInfo.processInfo.systemUptime
                        let opacity = targetingOpacity(playback, now: now)
                        ZStack {
                            Canvas { context, surface in
                                if opacity > 0 {
                                    drawTargeting(in: context, size: surface, opacity: opacity)
                                }
                                if let geometry {
                                    drawPerformance(in: context, geometry: geometry, playback: playback, now: now)
                                }
                            }
                            .accessibilityHidden(true)
                            if opacity > 0 {
                                Text("请选择你要摧毁的文件")
                                    .font(.system(size: 40, weight: .bold))
                                    .foregroundStyle(.white)
                                    .opacity(min(1, opacity / 0.35))
                            }
                        }
                    }
                    .allowsHitTesting(false)

                    if let geometry, case .confirming = playback.phase {
                        bubble
                            .accessibilityLabel("喂，是这个吗？\(playback.target.name)")
                            .position(geometry.bubble)
                        HStack(spacing: 15) {
                            ConfirmationChoice(title: "是的", action: confirm)
                            ConfirmationChoice(title: "嘤嘤嘤就是这个", action: confirm)
                        }
                        .position(geometry.choices)
                    }
                }
                .frame(width: size.width, height: size.height)
            }
            .ignoresSafeArea()
        }
    }

    private var bubble: some View {
        Text("喂，是这个吗？")
            .font(.system(size: 23, weight: .semibold))
            .foregroundStyle(Color(red: 0.11, green: 0.11, blue: 0.12))
            .padding(.horizontal, 30)
            .padding(.vertical, 16)
            .background {
                RoundedRectangle(cornerRadius: 20)
                    .fill(.white.opacity(0.94))
                    .overlay(alignment: .bottom) {
                        Path { path in
                            path.move(to: .zero)
                            path.addLine(to: CGPoint(x: 30, y: 0))
                            path.addLine(to: CGPoint(x: 15, y: 15))
                            path.closeSubpath()
                        }
                        .fill(.white.opacity(0.94))
                        .frame(width: 30, height: 15)
                        .offset(y: 14)
                    }
                    .shadow(color: .black.opacity(0.16), radius: 10, y: 5)
            }
    }

    private func targetingOpacity(_ playback: Playback, now: Double) -> Double {
        switch playback.phase {
        case .aiming(let started):
            return 0.35 * (playback.timing.fadeIn == 0 ? 1 : min(1, (now - started) / playback.timing.fadeIn))
        case .entering(let started):
            guard playback.timing.fadeOut > 0 else { return 0 }
            return 0.35 * max(0, 1 - (now - started) / playback.timing.fadeOut)
        case .confirming, .attacking:
            return 0
        }
    }

    private func drawTargeting(in context: GraphicsContext, size: CGSize, opacity: Double) {
        let art = media.targeting
        let scale = max(size.width / CGFloat(art.width), size.height / CGFloat(art.height))
        let width = CGFloat(art.width) * scale
        let height = CGFloat(art.height) * scale
        var layer = context
        layer.opacity = opacity
        layer.draw(Image(decorative: art, scale: 1, orientation: .up),
                   in: CGRect(x: (size.width - width) / 2, y: (size.height - height) / 2,
                              width: width, height: height))
    }

    private func drawPerformance(in context: GraphicsContext, geometry: SceneGeometry,
                                 playback: Playback, now: Double) {
        let timing = playback.timing
        switch playback.phase {
        case .aiming:
            return
        case .entering(let started):
            let elapsed = now - started - timing.fadeOut
            guard elapsed >= 0 else { return }
            if elapsed < timing.walk {
                let rect = geometry.walking(progress: elapsed / timing.walk)
                draw(media.walk, elapsed: elapsed, loop: true, at: rect, in: context, mirrored: geometry.mirrored)
            } else {
                draw(media.point, elapsed: elapsed - timing.walk, at: geometry.actor,
                     in: context, mirrored: geometry.mirrored)
            }
        case .confirming:
            draw(media.point, elapsed: 4 / SceneTiming.frameRate, at: geometry.actor,
                 in: context, mirrored: geometry.mirrored)
        case .attacking(let started):
            let elapsed = max(0, now - started)
            let kickElapsed = timing.reducedMotion ? 5 / SceneTiming.frameRate : elapsed
            if elapsed < timing.kick || !playback.didMove {
                draw(media.kick, elapsed: kickElapsed, at: geometry.actor, in: context, mirrored: geometry.mirrored)
            } else if elapsed < timing.kick + timing.board || timing.fly == 0 {
                draw(media.board, elapsed: elapsed - timing.kick, at: geometry.actor,
                     in: context, mirrored: geometry.mirrored)
            } else {
                let flying = elapsed - timing.kick - timing.board
                let rect = geometry.flying(progress: min(1, flying / timing.fly))
                draw(media.fly, elapsed: flying, loop: true, at: rect, in: context, mirrored: geometry.mirrored)
            }
            if let impactAt = playback.impactAt, now - impactAt < 15 / SceneTiming.frameRate {
                let height: CGFloat = 150
                let width = height * media.explosion.aspect
                let rect = CGRect(x: geometry.anchor.x - width / 2, y: geometry.anchor.y - height / 2 - 40,
                                  width: width, height: height)
                draw(media.explosion, elapsed: now - impactAt, at: rect, in: context)
            }
        }
    }

    private func draw(_ sheet: SpriteSheet, elapsed: Double, loop: Bool = false, at rect: CGRect,
                      in context: GraphicsContext, mirrored: Bool = false) {
        var layer = context
        if mirrored {
            layer.translateBy(x: rect.midX, y: 0)
            layer.scaleBy(x: -1, y: 1)
            layer.translateBy(x: -rect.midX, y: 0)
        }
        layer.draw(sheet.image(elapsed: elapsed, loop: loop).interpolation(.high), in: rect)
    }
}

private struct ConfirmationChoice: View {
    let title: String
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(title, action: action)
            .buttonStyle(ChoiceStyle(hovering: hovering))
            .onHover { hovering = $0 }
    }
}

private struct ChoiceStyle: ButtonStyle {
    let hovering: Bool
    private let blue = Color(red: 0, green: 0.48, blue: 1)

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(hovering || configuration.isPressed ? .white : Color(red: 0.11, green: 0.11, blue: 0.12))
            .padding(.horizontal, 25)
            .padding(.vertical, 12)
            .background(configuration.isPressed ? blue.opacity(0.85) : (hovering ? blue : .white.opacity(0.94)),
                        in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.white.opacity(0.36)))
            .shadow(color: .black.opacity(0.16), radius: 8, y: 4)
    }
}
