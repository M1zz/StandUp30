import SwiftUI

/// Draws detected joints over the camera preview, matching its aspect-fill crop.
struct SkeletonOverlay: View {
    let pose: PoseFrame
    /// True when the legs are visible enough to count; drawn in green, otherwise yellow.
    let highlight: Bool

    private static let bones: [(BodyJoint, BodyJoint)] = [
        (.nose, .neck),
        (.neck, .leftShoulder), (.neck, .rightShoulder),
        (.leftShoulder, .leftHip), (.rightShoulder, .rightHip),
        (.leftHip, .rightHip),
        (.leftHip, .leftKnee), (.leftKnee, .leftAnkle),
        (.rightHip, .rightKnee), (.rightKnee, .rightAnkle),
    ]

    var body: some View {
        Canvas { context, size in
            let color: Color = highlight ? .green : .yellow
            let points = pose.normalizedPoints.mapValues { map($0, into: size) }

            var path = Path()
            for (a, b) in Self.bones {
                guard let p1 = points[a], let p2 = points[b] else { continue }
                path.move(to: p1)
                path.addLine(to: p2)
            }
            context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: 6, lineCap: .round))

            for point in points.values {
                let rect = CGRect(x: point.x - 8, y: point.y - 8, width: 16, height: 16)
                context.fill(Path(ellipseIn: rect), with: .color(.white))
            }
        }
        .allowsHitTesting(false)
    }

    /// Vision normalized point (origin bottom-left) -> view point under aspect-fill.
    private func map(_ normalized: CGPoint, into viewSize: CGSize) -> CGPoint {
        let image = pose.imageSize
        guard image.width > 0, image.height > 0 else { return .zero }
        let scale = max(viewSize.width / image.width, viewSize.height / image.height)
        let drawn = CGSize(width: image.width * scale, height: image.height * scale)
        let offset = CGPoint(x: (viewSize.width - drawn.width) / 2, y: (viewSize.height - drawn.height) / 2)
        return CGPoint(
            x: offset.x + normalized.x * drawn.width,
            y: offset.y + (1 - normalized.y) * drawn.height
        )
    }
}
