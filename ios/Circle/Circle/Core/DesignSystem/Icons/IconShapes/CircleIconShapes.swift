import SwiftUI

struct CircleIconDrawing {
    static func draw(_ name: CircleIconName, in rect: CGRect, context: inout GraphicsContext, selected: Bool, color: Color) {
        let stroke = StrokeStyle(lineWidth: selected ? 2.8 : 2.4, lineCap: .round, lineJoin: .round)
        context.stroke(path(for: name, in: rect), with: .color(color), style: stroke)

        if selected, let fillPath = fillPath(for: name, in: rect) {
            context.fill(fillPath, with: .color(color.opacity(0.16)))
        }
    }

    private static func path(for name: CircleIconName, in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        let x = rect.minX
        let y = rect.minY
        var path = Path()

        switch name {
        case .home:
            path.move(to: CGPoint(x: x + w * 0.16, y: y + h * 0.50))
            path.addLine(to: CGPoint(x: x + w * 0.50, y: y + h * 0.20))
            path.addLine(to: CGPoint(x: x + w * 0.84, y: y + h * 0.50))
            path.move(to: CGPoint(x: x + w * 0.26, y: y + h * 0.46))
            path.addLine(to: CGPoint(x: x + w * 0.26, y: y + h * 0.82))
            path.addLine(to: CGPoint(x: x + w * 0.74, y: y + h * 0.82))
            path.addLine(to: CGPoint(x: x + w * 0.74, y: y + h * 0.46))
        case .health:
            path.move(to: CGPoint(x: x + w * 0.50, y: y + h * 0.82))
            path.addCurve(to: CGPoint(x: x + w * 0.17, y: y + h * 0.38), control1: CGPoint(x: x + w * 0.24, y: y + h * 0.62), control2: CGPoint(x: x + w * 0.11, y: y + h * 0.48))
            path.addCurve(to: CGPoint(x: x + w * 0.50, y: y + h * 0.28), control1: CGPoint(x: x + w * 0.23, y: y + h * 0.19), control2: CGPoint(x: x + w * 0.43, y: y + h * 0.21))
            path.addCurve(to: CGPoint(x: x + w * 0.83, y: y + h * 0.38), control1: CGPoint(x: x + w * 0.57, y: y + h * 0.21), control2: CGPoint(x: x + w * 0.77, y: y + h * 0.19))
            path.addCurve(to: CGPoint(x: x + w * 0.50, y: y + h * 0.82), control1: CGPoint(x: x + w * 0.89, y: y + h * 0.49), control2: CGPoint(x: x + w * 0.76, y: y + h * 0.62))
        case .add:
            path.addEllipse(in: rect.insetBy(dx: w * 0.14, dy: h * 0.14))
            path.move(to: CGPoint(x: x + w * 0.50, y: y + h * 0.30))
            path.addLine(to: CGPoint(x: x + w * 0.50, y: y + h * 0.70))
            path.move(to: CGPoint(x: x + w * 0.30, y: y + h * 0.50))
            path.addLine(to: CGPoint(x: x + w * 0.70, y: y + h * 0.50))
        case .profile:
            path.addEllipse(in: CGRect(x: x + w * 0.34, y: y + h * 0.18, width: w * 0.32, height: h * 0.32))
            path.move(to: CGPoint(x: x + w * 0.20, y: y + h * 0.84))
            path.addCurve(to: CGPoint(x: x + w * 0.80, y: y + h * 0.84), control1: CGPoint(x: x + w * 0.28, y: y + h * 0.60), control2: CGPoint(x: x + w * 0.72, y: y + h * 0.60))
        case .sleep:
            path.addRoundedRect(in: CGRect(x: x + w * 0.16, y: y + h * 0.48, width: w * 0.68, height: h * 0.25), cornerSize: CGSize(width: 6, height: 6))
            path.move(to: CGPoint(x: x + w * 0.18, y: y + h * 0.48))
            path.addLine(to: CGPoint(x: x + w * 0.18, y: y + h * 0.34))
            path.addLine(to: CGPoint(x: x + w * 0.58, y: y + h * 0.34))
            path.addLine(to: CGPoint(x: x + w * 0.58, y: y + h * 0.48))
            path.move(to: CGPoint(x: x + w * 0.24, y: y + h * 0.76))
            path.addLine(to: CGPoint(x: x + w * 0.24, y: y + h * 0.84))
            path.move(to: CGPoint(x: x + w * 0.76, y: y + h * 0.76))
            path.addLine(to: CGPoint(x: x + w * 0.76, y: y + h * 0.84))
        case .activity:
            path.move(to: CGPoint(x: x + w * 0.18, y: y + h * 0.66))
            path.addLine(to: CGPoint(x: x + w * 0.34, y: y + h * 0.50))
            path.addLine(to: CGPoint(x: x + w * 0.47, y: y + h * 0.60))
            path.addLine(to: CGPoint(x: x + w * 0.66, y: y + h * 0.30))
            path.addLine(to: CGPoint(x: x + w * 0.82, y: y + h * 0.38))
        case .recovery:
            path.addEllipse(in: rect.insetBy(dx: w * 0.18, dy: h * 0.18))
            path.move(to: CGPoint(x: x + w * 0.34, y: y + h * 0.54))
            path.addLine(to: CGPoint(x: x + w * 0.46, y: y + h * 0.66))
            path.addLine(to: CGPoint(x: x + w * 0.68, y: y + h * 0.38))
        case .medication:
            path.addRoundedRect(in: CGRect(x: x + w * 0.24, y: y + h * 0.18, width: w * 0.52, height: h * 0.64), cornerSize: CGSize(width: w * 0.26, height: w * 0.26))
            path.move(to: CGPoint(x: x + w * 0.32, y: y + h * 0.62))
            path.addLine(to: CGPoint(x: x + w * 0.68, y: y + h * 0.38))
        case .symptom:
            path.move(to: CGPoint(x: x + w * 0.16, y: y + h * 0.56))
            path.addLine(to: CGPoint(x: x + w * 0.30, y: y + h * 0.56))
            path.addLine(to: CGPoint(x: x + w * 0.40, y: y + h * 0.34))
            path.addLine(to: CGPoint(x: x + w * 0.52, y: y + h * 0.76))
            path.addLine(to: CGPoint(x: x + w * 0.64, y: y + h * 0.48))
            path.addLine(to: CGPoint(x: x + w * 0.84, y: y + h * 0.48))
        case .records:
            path.addRoundedRect(in: CGRect(x: x + w * 0.22, y: y + h * 0.16, width: w * 0.56, height: h * 0.68), cornerSize: CGSize(width: 6, height: 6))
            path.move(to: CGPoint(x: x + w * 0.34, y: y + h * 0.38))
            path.addLine(to: CGPoint(x: x + w * 0.66, y: y + h * 0.38))
            path.move(to: CGPoint(x: x + w * 0.34, y: y + h * 0.54))
            path.addLine(to: CGPoint(x: x + w * 0.62, y: y + h * 0.54))
        case .appleHealth:
            path.addRoundedRect(in: rect.insetBy(dx: w * 0.18, dy: h * 0.18), cornerSize: CGSize(width: 8, height: 8))
            path.move(to: CGPoint(x: x + w * 0.50, y: y + h * 0.66))
            path.addCurve(to: CGPoint(x: x + w * 0.33, y: y + h * 0.44), control1: CGPoint(x: x + w * 0.37, y: y + h * 0.56), control2: CGPoint(x: x + w * 0.30, y: y + h * 0.50))
            path.addCurve(to: CGPoint(x: x + w * 0.50, y: y + h * 0.40), control1: CGPoint(x: x + w * 0.36, y: y + h * 0.34), control2: CGPoint(x: x + w * 0.46, y: y + h * 0.36))
            path.addCurve(to: CGPoint(x: x + w * 0.67, y: y + h * 0.44), control1: CGPoint(x: x + w * 0.54, y: y + h * 0.36), control2: CGPoint(x: x + w * 0.64, y: y + h * 0.34))
            path.addCurve(to: CGPoint(x: x + w * 0.50, y: y + h * 0.66), control1: CGPoint(x: x + w * 0.70, y: y + h * 0.50), control2: CGPoint(x: x + w * 0.63, y: y + h * 0.56))
        case .familySummary:
            path.addEllipse(in: CGRect(x: x + w * 0.20, y: y + h * 0.22, width: w * 0.22, height: h * 0.22))
            path.addEllipse(in: CGRect(x: x + w * 0.58, y: y + h * 0.22, width: w * 0.22, height: h * 0.22))
            path.addEllipse(in: CGRect(x: x + w * 0.39, y: y + h * 0.16, width: w * 0.22, height: h * 0.22))
            path.move(to: CGPoint(x: x + w * 0.18, y: y + h * 0.78))
            path.addCurve(to: CGPoint(x: x + w * 0.82, y: y + h * 0.78), control1: CGPoint(x: x + w * 0.24, y: y + h * 0.52), control2: CGPoint(x: x + w * 0.76, y: y + h * 0.52))
        case .circleAI:
            path.addEllipse(in: rect.insetBy(dx: w * 0.18, dy: h * 0.18))
            path.move(to: CGPoint(x: x + w * 0.38, y: y + h * 0.50))
            path.addLine(to: CGPoint(x: x + w * 0.62, y: y + h * 0.50))
            path.move(to: CGPoint(x: x + w * 0.50, y: y + h * 0.38))
            path.addLine(to: CGPoint(x: x + w * 0.50, y: y + h * 0.62))
        }

        return path
    }

    private static func fillPath(for name: CircleIconName, in rect: CGRect) -> Path? {
        switch name {
        case .home, .add, .recovery, .appleHealth, .circleAI:
            var path = Path()
            path.addEllipse(in: rect.insetBy(dx: rect.width * 0.18, dy: rect.height * 0.18))
            return path
        default:
            return nil
        }
    }
}
