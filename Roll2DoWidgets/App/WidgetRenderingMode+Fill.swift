import SwiftUI
import WidgetKit

extension WidgetRenderingMode {
    /// A tinted or clear Home Screen paints every color white and only keeps how
    /// see-through it is. White text needs a faint color behind it to show there.
    func fill(_ color: Color) -> Color {
        self == .fullColor ? color : color.opacity(0.3)
    }
}
