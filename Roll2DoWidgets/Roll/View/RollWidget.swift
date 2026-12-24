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

    var body: some View {
        PlainDie(entry: entry)
            // Never seen. The simulator only animates a widget that has some text
            // that fades, and the number on the die doesn't count.
            .background {
                Text(verbatim: "0")
                    .foregroundStyle(.clear)
                    .contentTransition(.opacity)
                    .accessibilityHidden(true)
            }
            .natural20Flood(entry.lastRoll?.isNatural20 == true, after: PlainDie.spinTime)
    }
}

/// The die without a ring, as a button. It fills the space it gets.
private struct PlainDie: View {
    let entry: RollWidgetEntry

    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.isFlooded) private var isFlooded

    /// As long as the die takes to turn once.
    static let spinTime = 0.8

    var body: some View {
        GeometryReader { space in
            let config = DiceConfig.widget(
                size: min(space.size.width, space.size.height) * 0.94,
                color: renderingMode.fill(.appAccent)
            )
            Button(intent: RollDiceIntent()) {
                DiceView(
                    number: entry.lastRoll?.rollValue,
                    config: isFlooded ? config.inverted() : config,
                    spins: entry.rollCount,
                    // The number changes while it turns. Only the green waits.
                    colorAfter: Self.spinTime
                )
                .natural20Center()
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Roll the dice")
        .accessibilityValue(entry.lastRoll.map { "Rolled \($0.rollValue)" } ?? "")
    }
}
