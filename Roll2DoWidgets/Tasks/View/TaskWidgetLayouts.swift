import AppIntents
import Roll2DoCore
import Roll2DoUI
import SwiftUI
import WidgetKit

struct SmallTaskView: View {
    let data: TaskWidgetData
    /// When its reminder went off, for the widget that follows those.
    var remindedAt: String?

    var body: some View {
        VStack(spacing: 6) {
            RollableDie(data: data)
            TaskLabel(data: data, remindedAt: remindedAt)
        }
    }
}

/// The name and what to roll, for under a die.
struct TaskLabel: View {
    let data: TaskWidgetData
    var remindedAt: String?

    var body: some View {
        VStack(spacing: 0) {
            Text(data.task.name)
                .font(.subheadline.bold())
                .floodedColor(from: .primary)
            // Always one full line, or the die would grow into the space that
            // smaller text leaves.
            Text(verbatim: "0")
                .hidden()
                .frame(maxWidth: .infinity)
                .overlay { StatusText(data: data, isShort: true) }
                .font(.caption2)
            if let remindedAt {
                RemindedText(time: remindedAt)
                    .font(.caption2)
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
    }
}

struct MediumTaskView: View {
    let data: TaskWidgetData
    var remindedAt: String?

    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.taskWidgetKind) private var kind
    @Environment(\.isFlooded) private var isFlooded

    var body: some View {
        HStack(spacing: 18) {
            RollableDie(data: data)
                .aspectRatio(1, contentMode: .fit)
            VStack(alignment: .leading, spacing: 2) {
                Text(data.task.name)
                    .font(.headline)
                    .lineLimit(1)
                    .floodedColor(from: .primary)
                StatusText(data: data, isShort: remindedAt != nil)
                    .font(.subheadline)
                    // The reminder takes the second line's place.
                    .lineLimit(remindedAt == nil ? 2 : 1)
                    .minimumScaleFactor(0.8)
                if let remindedAt {
                    RemindedText(time: remindedAt)
                        .font(.subheadline)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Button(intent: RollForTaskIntent(taskId: data.task.id, widget: kind)) {
                    rollTitle
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(isFlooded ? .white : renderingMode.fill(.appAccent))
                .animation(.easeInOut(duration: 0.3).delay(RollableDie.spinTime), value: isFlooded)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 6)
        }
    }

    /// Only colored on the green, so the button keeps its own label color
    /// everywhere else.
    private var rollTitle: Text {
        let title = Text("Roll")
        return isFlooded ? title.foregroundStyle(RollResult.success.color) : title
    }
}

/// The die in its ring, as a button. It fills the space it gets.
struct RollableDie: View {
    let data: TaskWidgetData

    @Environment(\.widgetRenderingMode) private var renderingMode
    @Environment(\.taskWidgetKind) private var kind
    @Environment(\.isFlooded) private var isFlooded

    var body: some View {
        GeometryReader { space in
            let diameter = min(space.size.width, space.size.height)
            let color = data.result.color
            let config = DiceConfig.widget(size: diameter * 0.62, color: renderingMode.fill(color))
            Button(intent: RollForTaskIntent(taskId: data.task.id, widget: kind)) {
                ZStack {
                    DiceView(
                        number: data.lastRoll?.rollValue,
                        config: isFlooded ? config.inverted() : config,
                        numberAfter: Self.spinTime,
                        colorAfter: Self.spinTime
                    )
                    .natural20Center()
                    TargetRing(
                        position: arrow,
                        dc: ringDC,
                        color: isFlooded ? .white : color,
                        diameter: diameter,
                        recolor: .easeInOut(duration: 0.3).delay(Self.spinTime)
                    )
                    .animation(.slowingDown(duration: Self.spinTime), value: arrow)
                }
                .contentShape(.circle)
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Roll for \(data.task.name)")
        .accessibilityValue(data.lastRoll.map { "Rolled \($0.rollValue)" } ?? "")
    }

    private var ringDC: Int {
        // The whole ring lights up.
        if data.isNatural20 { return 1 }
        return data.lastRoll?.targetDC ?? data.task.currentDC
    }

    /// iOS cuts widget animations off after two seconds.
    static let spinTime = 1.0
    private static let turnsPerRoll = 2

    /// A widget keeps nothing between two drawings, so the turns so far are
    /// worked out from the number of rolls. It only goes up, which keeps the
    /// arrow turning clockwise.
    private var arrow: Double {
        let turns = Double(data.rollCount * Self.turnsPerRoll)
        guard let lastRoll = data.lastRoll else {
            return (turns + 1) * 20 + TargetRing.up
        }
        return turns * 20 + Double(lastRoll.rollValue)
    }
}

private struct RemindedText: View {
    let time: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "bell.fill")
                .imageScale(.small)
            Text(time)
        }
        .floodedColor(from: .secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Reminded \(time)")
    }
}

private struct StatusText: View {
    let data: TaskWidgetData
    let isShort: Bool

    var body: some View {
        Text(text)
            .floodedColor(from: data.result == .none ? .secondary : data.result.color)
            .contentTransition(.opacity)
            // Any sooner would give the result away.
            .animation(.easeInOut(duration: 0.3).delay(RollableDie.spinTime), value: text)
    }

    private var text: String {
        switch data.result {
        case .none: RollText.target(data.task.currentDC)
        case .success where data.isNatural20: RollText.natural20
        case .success: "Time to do it!"
        case .failure where isShort: RollText.shortNextTarget(data.task.currentDC)
        case .failure: RollText.nextTarget(data.task.currentDC, after: data.lastRoll?.targetDC ?? data.task.currentDC)
        }
    }
}

private extension TaskWidgetData {
    var result: RollResult {
        switch lastRoll?.wasSuccess {
        case true?: .success
        case false?: .failure
        case nil: .none
        }
    }
}
