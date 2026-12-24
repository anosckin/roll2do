import Roll2DoUI
import SwiftUI
import WidgetKit

/// A widget that can't roll yet, and what it's waiting for.
struct NotReadyView: View {
    let title: String
    let message: String

    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemMedium:
            HStack(spacing: 18) {
                FittedUnknownDie()
                    .aspectRatio(1, contentMode: .fit)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        case .systemLarge:
            VStack(spacing: 14) {
                ForEach(0 ..< 2, id: \.self) { _ in
                    HStack(spacing: 12) {
                        FittedUnknownDie()
                        FittedUnknownDie()
                    }
                }
                VStack(spacing: 2) {
                    Text(title)
                        .font(.headline)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        default:
            VStack(spacing: 6) {
                FittedUnknownDie()
                VStack(spacing: 0) {
                    Text(title)
                        .font(.subheadline.bold())
                    Text(message)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            }
        }
    }
}

private struct FittedUnknownDie: View {
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        GeometryReader { space in
            UnknownDie(
                diameter: min(space.size.width, space.size.height),
                color: renderingMode.fill(Color(.systemGray3))
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
