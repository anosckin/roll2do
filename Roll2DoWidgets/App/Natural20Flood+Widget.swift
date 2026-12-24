import Roll2DoCore
import Roll2DoUI
import SwiftUI
import WidgetKit

extension EnvironmentValues {
    /// Whether the green is behind it, which turns the die and the text white.
    @Entry var isFlooded = false
}

extension View {
    /// Fills the whole widget with green once the die has stopped.
    func natural20Flood(_ isNatural20: Bool, after delay: TimeInterval) -> some View {
        modifier(WidgetFlood(isNatural20: isNatural20, delay: delay))
    }

    /// The same for one task out of several.
    func natural20CellFlood(_ isNatural20: Bool, after delay: TimeInterval) -> some View {
        modifier(CellFlood(isNatural20: isNatural20, delay: delay))
    }

    /// Turns white on the green, at the same moment.
    func floodedColor(from color: Color) -> some View {
        modifier(FloodedColor(color: color))
    }
}

private struct WidgetFlood: ViewModifier {
    let isNatural20: Bool
    let delay: TimeInterval

    @Environment(\.widgetContentMargins) private var margins
    @Environment(\.widgetRenderingMode) private var renderingMode

    func body(content: Content) -> some View {
        let isFlooded = renderingMode.floods(isNatural20)
        content
            .environment(\.isFlooded, isFlooded)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .backgroundPreferenceValue(DieCenterKey.self) { center in
                Natural20Flood(isOn: isFlooded, center: center, delay: delay)
                    // Out to the edges of the widget.
                    .padding(EdgeInsets(
                        top: -margins.top,
                        leading: -margins.leading,
                        bottom: -margins.bottom,
                        trailing: -margins.trailing
                    ))
            }
    }
}

private struct CellFlood: ViewModifier {
    let isNatural20: Bool
    let delay: TimeInterval

    @Environment(\.widgetRenderingMode) private var renderingMode

    func body(content: Content) -> some View {
        let isFlooded = renderingMode.floods(isNatural20)
        content
            .environment(\.isFlooded, isFlooded)
            .backgroundPreferenceValue(DieCenterKey.self) { center in
                Natural20Flood(isOn: isFlooded, center: center, delay: delay)
                    .clipShape(.rect(cornerRadius: 18))
                    // Less than half the space between two tasks, so there is
                    // still a gap when both of them get a 20.
                    .padding(-4)
            }
    }
}

private struct FloodedColor: ViewModifier {
    let color: Color

    @Environment(\.isFlooded) private var isFlooded

    func body(content: Content) -> some View {
        content
            .foregroundStyle(isFlooded ? .white : color)
            .animation(.easeInOut(duration: 0.3).delay(RollableDie.spinTime), value: isFlooded)
    }
}

private extension WidgetRenderingMode {
    /// A tinted or clear Home Screen has no green to show. There the full ring
    /// and the text have to say it.
    func floods(_ isNatural20: Bool) -> Bool {
        isNatural20 && self == .fullColor
    }
}
