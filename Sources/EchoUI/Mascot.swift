import SwiftUI

/// Chitter's mascot, the same drawing as on the website: a speech bubble wearing headphones.
public struct Mascot: View {
    public init() {}
    public var body: some View {
        Canvas { context, size in
            let scale = min(size.width / 360, size.height / 300)
            context.translateBy(x: (size.width - 360 * scale) / 2, y: (size.height - 300 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            let ink = GraphicsContext.Shading.color(Tokens.ink.color), lime = GraphicsContext.Shading.color(Tokens.lime.color)
            func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
            func dot(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ colour: GraphicsContext.Shading) {
                context.fill(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)), with: colour)
            }
            var body = Path()
            body.move(to: at(70, 150))
            body.addCurve(to: at(182, 44), control1: at(60, 82), control2: at(112, 44))
            body.addCurve(to: at(300, 152), control1: at(252, 44), control2: at(304, 84))
            body.addCurve(to: at(178, 252), control1: at(297, 218), control2: at(244, 252))
            body.addCurve(to: at(133, 246), control1: at(162, 252), control2: at(147, 250))
            body.addCurve(to: at(69, 276), control1: at(119, 264), control2: at(97, 274))
            body.addCurve(to: at(88, 232), control1: at(83, 262), control2: at(89, 248))
            body.addCurve(to: at(70, 150), control1: at(77, 212), control2: at(72, 184))
            body.closeSubpath()
            context.fill(body, with: .color(Color(.sRGB, red: 0.545, green: 0.424, blue: 1)))
            context.stroke(body, with: ink, style: StrokeStyle(lineWidth: 9, lineJoin: .round))

            var shine = Path()
            shine.move(to: at(102, 112)); shine.addCurve(to: at(172, 70), control1: at(116, 86), control2: at(142, 72))
            context.stroke(shine, with: .color(Color(.sRGB, red: 0.8, green: 0.75, blue: 1)), style: StrokeStyle(lineWidth: 13, lineCap: .round))

            var band = Path()
            band.move(to: at(68, 152))
            band.addCurve(to: at(182, 18), control1: at(56, 66), control2: at(112, 18))
            band.addCurve(to: at(300, 152), control1: at(252, 18), control2: at(310, 66))
            context.stroke(band, with: ink, style: StrokeStyle(lineWidth: 30, lineCap: .round))
            context.stroke(band, with: lime, style: StrokeStyle(lineWidth: 14, lineCap: .round))
            for x in [CGFloat(42), 280] {
                let cup = Path(roundedRect: CGRect(x: x, y: 122, width: 46, height: 82), cornerRadius: 22)
                context.fill(cup, with: lime); context.stroke(cup, with: ink, lineWidth: 9)
            }
            for x in [CGFloat(146), 224] {
                dot(x, 138, 13, 18, ink); dot(x + 5, 131, 5, 5, .color(Tokens.cream.color))
            }
            dot(120, 172, 13, 13, .color(Tokens.pink.color)); dot(250, 172, 13, 13, .color(Tokens.pink.color))
            var mouth = Path()
            mouth.move(to: at(146, 184))
            mouth.addQuadCurve(to: at(166, 184), control: at(156, 168))
            mouth.addQuadCurve(to: at(186, 184), control: at(176, 200))
            mouth.addQuadCurve(to: at(206, 184), control: at(196, 168))
            mouth.addQuadCurve(to: at(226, 184), control: at(216, 200))
            context.stroke(mouth, with: ink, style: StrokeStyle(lineWidth: 9, lineCap: .round, lineJoin: .round))
        }
        .aspectRatio(360 / 300, contentMode: .fit)
        .accessibilityHidden(true)
    }
}
