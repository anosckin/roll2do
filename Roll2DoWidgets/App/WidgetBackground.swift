import Roll2DoUI
import SwiftUI

/// Plain white is harsh around the die, so light mode gets a hint of its red.
struct WidgetBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Rectangle()
            .fill(.background)
            .overlay(Color.appAccent.opacity(colorScheme == .light ? 0.1 : 0))
    }
}
