import SwiftUI

/// For when there is no die to show.
struct WidgetMessageView: View {
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.subheadline.bold())
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
