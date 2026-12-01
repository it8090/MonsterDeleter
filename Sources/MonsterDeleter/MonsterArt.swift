import SwiftUI

enum Palette {
    static let ink = Color(red: 0.045, green: 0.105, blue: 0.133)
    static let deep = Color(red: 0.079, green: 0.173, blue: 0.198)
    static let mint = Color(red: 0.64, green: 0.95, blue: 0.76)
    static let ivory = Color(red: 0.98, green: 0.98, blue: 0.90)
    static let textMuted = Color(red: 0.66, green: 0.77, blue: 0.77)
    static let amber = Color(red: 1.0, green: 0.64, blue: 0.32)
}

struct MonsterMascot: View {
    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 242, size.height / 210)
            MonsterArt.draw(in: context, at: CGPoint(x: size.width / 2, y: size.height * 0.95), scale: scale)
        }
        .accessibilityHidden(true)
    }
}

enum MonsterArt {
    static func draw(in graphics: GraphicsContext, at feet: CGPoint, scale: CGFloat,
                     step: Double = 0, kick: Double = 0, lean: Double = 0) {
        let outline = Palette.ink
        let forest = Color(red: 0.20, green: 0.53, blue: 0.44)
        let jade = Color(red: 0.35, green: 0.73, blue: 0.55)
        let lime = Color(red: 0.68, green: 0.89, blue: 0.60)
        var context = graphics
        context.translateBy(x: feet.x, y: feet.y)
        context.scaleBy(x: scale, y: scale)
        context.rotate(by: .degrees(lean))
        context.translateBy(x: -124, y: -202)

        func paint(_ path: Path, _ color: Color, in layer: GraphicsContext, line: CGFloat = 4) {
            layer.fill(path, with: .color(color))
            if line > 0 {
                layer.stroke(path, with: .color(outline), style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
            }
        }

        func leg(x: CGFloat, tilt: Double, near: Bool) {
            var layer = context
            layer.translateBy(x: x, y: 153)
            layer.rotate(by: .degrees(tilt))
            let thigh = Path(roundedRect: CGRect(x: -12, y: -4, width: 25, height: 41), cornerRadius: 10)
            paint(thigh, near ? jade : forest, in: layer)
            let boot = Path(roundedRect: CGRect(x: -14, y: 29, width: 41, height: 19), cornerRadius: 9)
            paint(boot, near ? Palette.amber : Color(red: 0.71, green: 0.40, blue: 0.25), in: layer)
            paint(Path(roundedRect: CGRect(x: 7, y: 33, width: 11, height: 4), cornerRadius: 2),
                  Palette.ivory.opacity(0.7), in: layer, line: 0)
        }

        leg(x: 114, tilt: 17 * step + 12 * kick, near: false)

        paint(Path { p in
            p.move(to: CGPoint(x: 112, y: 123))
            p.addQuadCurve(to: CGPoint(x: 30, y: 117), control: CGPoint(x: 57, y: 144))
            p.addQuadCurve(to: CGPoint(x: 15, y: 97), control: CGPoint(x: 18, y: 106))
            p.addQuadCurve(to: CGPoint(x: 16, y: 134), control: CGPoint(x: 5, y: 114))
            p.addQuadCurve(to: CGPoint(x: 118, y: 157), control: CGPoint(x: 35, y: 168))
            p.closeSubpath()
        }, forest, in: context)

        for (x, y, width) in [(54.0, 130.0, 14.0), (80.0, 121.0, 19.0), (100.0, 105.0, 24.0)] {
            paint(Path { p in
                p.move(to: CGPoint(x: x - width / 2, y: y))
                p.addQuadCurve(to: CGPoint(x: x, y: y - width), control: CGPoint(x: x - 9, y: y - width + 6))
                p.addQuadCurve(to: CGPoint(x: x + width / 2, y: y + 1), control: CGPoint(x: x + 7, y: y - width + 3))
                p.closeSubpath()
            }, Palette.amber, in: context, line: 3)
        }

        paint(Path(ellipseIn: CGRect(x: 84, y: 94, width: 98, height: 86)), jade, in: context)
        paint(Path(ellipseIn: CGRect(x: 129, y: 116, width: 49, height: 53)), lime, in: context, line: 0)

        leg(x: 151, tilt: -17 * step - 91 * kick, near: true)

        paint(Path { p in
            p.move(to: CGPoint(x: 120, y: 106))
            p.addQuadCurve(to: CGPoint(x: 67, y: 104), control: CGPoint(x: 89, y: 99 - 8 * step))
            p.addQuadCurve(to: CGPoint(x: 49, y: 113 + 6 * step), control: CGPoint(x: 57, y: 102))
            p.addLine(to: CGPoint(x: 67, y: 118 + 7 * step))
            p.addLine(to: CGPoint(x: 54, y: 129 + 8 * step))
            p.addQuadCurve(to: CGPoint(x: 129, y: 119), control: CGPoint(x: 77, y: 132 + 8 * step))
            p.closeSubpath()
        }, Palette.amber, in: context, line: 3)

        paint(Path { p in
            p.move(to: CGPoint(x: 106, y: 52))
            p.addQuadCurve(to: CGPoint(x: 103, y: 26), control: CGPoint(x: 98, y: 37))
            p.addQuadCurve(to: CGPoint(x: 126, y: 47), control: CGPoint(x: 112, y: 24))
            p.move(to: CGPoint(x: 142, y: 46))
            p.addQuadCurve(to: CGPoint(x: 159, y: 22), control: CGPoint(x: 149, y: 26))
            p.addQuadCurve(to: CGPoint(x: 166, y: 52), control: CGPoint(x: 165, y: 24))
        }, Palette.ivory, in: context)

        let head = Path { p in
            p.move(to: CGPoint(x: 94, y: 72))
            p.addCurve(to: CGPoint(x: 185, y: 57), control1: CGPoint(x: 105, y: 37), control2: CGPoint(x: 155, y: 34))
            p.addQuadCurve(to: CGPoint(x: 200, y: 70), control: CGPoint(x: 192, y: 61))
            p.addCurve(to: CGPoint(x: 224, y: 98), control1: CGPoint(x: 219, y: 70), control2: CGPoint(x: 233, y: 82))
            p.addQuadCurve(to: CGPoint(x: 194, y: 115), control: CGPoint(x: 218, y: 110))
            p.addQuadCurve(to: CGPoint(x: 126, y: 119), control: CGPoint(x: 159, y: 126))
            p.addQuadCurve(to: CGPoint(x: 94, y: 72), control: CGPoint(x: 83, y: 108))
            p.closeSubpath()
        }
        paint(head, jade, in: context)

        paint(Path { p in
            p.move(to: CGPoint(x: 125, y: 104))
            p.addQuadCurve(to: CGPoint(x: 193, y: 107), control: CGPoint(x: 158, y: 93))
            p.addQuadCurve(to: CGPoint(x: 221, y: 98), control: CGPoint(x: 208, y: 106))
            p.addQuadCurve(to: CGPoint(x: 191, y: 113), control: CGPoint(x: 211, y: 109))
            p.addQuadCurve(to: CGPoint(x: 125, y: 116), control: CGPoint(x: 150, y: 125))
            p.addQuadCurve(to: CGPoint(x: 125, y: 104), control: CGPoint(x: 114, y: 112))
            p.closeSubpath()
        }, lime, in: context, line: 0)

        for (x, y) in [(118.0, 76.0), (125.0, 67.0), (131.0, 78.0)] {
            paint(Path(ellipseIn: CGRect(x: x, y: y, width: 4, height: 4)), forest, in: context, line: 0)
        }

        paint(Path(roundedRect: CGRect(x: 153, y: 59, width: 25, height: 30), cornerRadius: 12), Palette.ivory, in: context, line: 3)
        paint(Path(ellipseIn: CGRect(x: 164, y: 65, width: 10, height: 17)), outline, in: context, line: 0)
        paint(Path(ellipseIn: CGRect(x: 170, y: 67, width: 3, height: 4)), .white, in: context, line: 0)
        paint(Path(ellipseIn: CGRect(x: 205, y: 79, width: 7, height: 5)), forest, in: context, line: 0)
        paint(Path(ellipseIn: CGRect(x: 163, y: 89, width: 14, height: 6)), Palette.amber.opacity(0.8), in: context, line: 0)
        context.stroke(Path { p in
            p.move(to: CGPoint(x: 184, y: 97))
            p.addQuadCurve(to: CGPoint(x: 206, y: 98), control: CGPoint(x: 192, y: 107))
        }, with: .color(outline), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

        paint(Path { p in
            p.move(to: CGPoint(x: 100, y: 110))
            p.addQuadCurve(to: CGPoint(x: 144, y: 121), control: CGPoint(x: 122, y: 120))
            p.addQuadCurve(to: CGPoint(x: 148, y: 133), control: CGPoint(x: 152, y: 126))
            p.addQuadCurve(to: CGPoint(x: 99, y: 125), control: CGPoint(x: 121, y: 132))
            p.addQuadCurve(to: CGPoint(x: 100, y: 110), control: CGPoint(x: 93, y: 121))
            p.closeSubpath()
        }, Palette.amber, in: context, line: 3)

        paint(Path { p in
            p.move(to: CGPoint(x: 114, y: 135))
            p.addQuadCurve(to: CGPoint(x: 144 + 5 * kick, y: 147 - 9 * kick), control: CGPoint(x: 131, y: 134))
            p.addQuadCurve(to: CGPoint(x: 130 + 5 * kick, y: 156 - 9 * kick), control: CGPoint(x: 149, y: 159 - 9 * kick))
            p.addQuadCurve(to: CGPoint(x: 114, y: 148), control: CGPoint(x: 119, y: 155))
        }, forest, in: context, line: 3)
    }

    static func star(at point: CGPoint, radius r: CGFloat) -> Path {
        Path { path in
            path.move(to: CGPoint(x: point.x, y: point.y - r))
            path.addQuadCurve(to: CGPoint(x: point.x + r, y: point.y), control: point)
            path.addQuadCurve(to: CGPoint(x: point.x, y: point.y + r), control: point)
            path.addQuadCurve(to: CGPoint(x: point.x - r, y: point.y), control: point)
            path.addQuadCurve(to: CGPoint(x: point.x, y: point.y - r), control: point)
            path.closeSubpath()
        }
    }
}
