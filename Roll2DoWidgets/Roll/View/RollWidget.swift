import AppIntents
import Roll2DoCore
import Roll2DoUI
import SwiftUI
import WidgetKit

struct RollWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "RollWidget", provider: RollWidgetProvider()) { entry in
            RollWidgetView(entry: entry)
                .containerBackground(for: .widget) { WidgetBackground() }
                .widgetURL(DeepLink.roll.url)
        }
        .configurationDisplayName("Roll")
        .description("Tap the die to roll it.")
        .supportedFamilies([.systemSmall])
    }
}

struct RollWidgetView: View {
    let entry: RollWidgetEntry

    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        GeometryReader { space in
            Button(intent: RollDiceIntent()) {
                DiceView(
                    number: entry.number,
                    config: .widget(
                        size: min(space.size.width, space.size.height) * 0.94,
                        color: renderingMode.fill(.appAccent)
                    ),
                    spins: entry.rollCount
                )
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Roll the dice")
        .accessibilityValue(entry.rollCount == 0 ? "" : "Rolled \(entry.number)")
    }
}
