import SwiftUI
import WidgetKit

/// The faces of a d20 seen from the front, like on the app icon. They go on a
/// die nobody has rolled yet, so a number always means a roll.
struct D20Faces: View {
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        ZStack {
            ForEach(D20Face.all) { face in
                face.fill(shade(of: face))
            }
        }
    }

    private func shade(of face: D20Face) -> Color {
        guard renderingMode == .fullColor else {
            // A tinted or clear Home Screen paints black white too, so there the
            // light can only come from how see-through a face is.
            return .white.opacity((face.light - D20Face.darkest) * 0.6)
        }
        return face.light > 0 ? .white.opacity(face.light) : .black.opacity(-face.light)
    }
}

private struct D20Face: Shape, Identifiable {
    /// Counted clockwise from the top: six on the outline of the die, and three
    /// around the face in the middle.
    enum Corner {
        case outer(Int)
        case inner(Int)
    }

    let id: Int
    let corners: [Corner]
    /// Above 0 it catches the light, below 0 it's in the shade.
    let light: Double

    static let darkest = -0.36

    /// Lit from the top left.
    static let all = [
        D20Face(id: 0, corners: [.inner(0), .inner(1), .inner(2)], light: 0),
        D20Face(id: 1, corners: [.outer(5), .outer(0), .inner(0)], light: 0.26),
        D20Face(id: 2, corners: [.outer(0), .outer(1), .inner(0)], light: 0.13),
        D20Face(id: 3, corners: [.outer(5), .inner(0), .inner(2)], light: 0.13),
        D20Face(id: 4, corners: [.outer(1), .inner(0), .inner(1)], light: -0.07),
        D20Face(id: 5, corners: [.outer(5), .inner(2), .outer(4)], light: -0.06),
        D20Face(id: 6, corners: [.outer(1), .inner(1), .outer(2)], light: -0.2),
        D20Face(id: 7, corners: [.outer(4), .inner(2), .outer(3)], light: -0.24),
        D20Face(id: 8, corners: [.outer(2), .inner(1), .outer(3)], light: darkest),
        D20Face(id: 9, corners: [.outer(3), .inner(1), .inner(2)], light: -0.15),
    ]

    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.addLines(corners.map { point($0, in: rect) })
        path.closeSubpath()
        return path
    }

    private func point(_ corner: Corner, in rect: CGRect) -> CGPoint {
        let radius = min(rect.width, rect.height) / 2
        let (angle, distance) = switch corner {
        case let .outer(index): (Angle.degrees(Double(index) * 60 - 90), radius)
        case let .inner(index): (Angle.degrees(Double(index) * 120 - 90), radius * 0.6)
        }
        return CGPoint(
            x: rect.midX + distance * cos(angle.radians),
            y: rect.midY + distance * sin(angle.radians)
        )
    }
}
