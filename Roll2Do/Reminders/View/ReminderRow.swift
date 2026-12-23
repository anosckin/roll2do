import SwiftUI

struct ReminderRow: View {
    @Binding var reminder: Reminder
    let onRemove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                DatePicker("Time", selection: $reminder.time, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                Spacer()
                Button(role: .destructive, action: onRemove) {
                    Image(systemName: "trash")
                        // The destructive role's own red is lighter than the app's.
                        .foregroundStyle(Color.accentColor)
                }
                .buttonStyle(.borderless)
                .accessibilityLabel("Remove Reminder")
            }
            WeekdayPicker(selection: $reminder.weekdays)
        }
        .padding(.vertical, 4)
    }
}
