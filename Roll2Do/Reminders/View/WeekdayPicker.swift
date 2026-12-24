import Roll2DoCore
import SwiftUI

struct WeekdayPicker: View {
    @Binding var selection: Set<Weekday>

    /// The least a letter needs around it.
    @ScaledMetric(relativeTo: .subheadline) private var smallestCircle = 18

    private static let spacing: CGFloat = 6

    var body: some View {
        let days = Weekday.inCalendarOrder

        // A second row when big letters don't fit in one.
        ViewThatFits(in: .horizontal) {
            row(days[...])
            VStack(spacing: Self.spacing) {
                row(days.prefix(4))
                row(days.dropFirst(4), emptySpots: 1)
            }
        }
    }

    private func row(_ days: ArraySlice<Weekday>, emptySpots: Int = 0) -> some View {
        HStack(spacing: Self.spacing) {
            ForEach(days) { day in
                button(for: day)
            }
            ForEach(0 ..< emptySpots, id: \.self) { _ in
                Color.clear
                    .frame(minWidth: smallestCircle, maxWidth: .infinity, maxHeight: 0)
            }
        }
    }

    private func button(for day: Weekday) -> some View {
        let isSelected = selection.contains(day)
        return Button {
            if isSelected {
                selection.remove(day)
            } else {
                selection.insert(day)
            }
        } label: {
            Text(day.initial)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? Color.white : Color.primary)
                .frame(minWidth: smallestCircle, maxWidth: .infinity, minHeight: max(40, smallestCircle))
                .background(isSelected ? Color.accentColor : Color(.tertiarySystemFill), in: .circle)
                .contentShape(.rect)
        }
        // Plain, or tapping anywhere in the row would press every day.
        .buttonStyle(.plain)
        .accessibilityLabel(day.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
