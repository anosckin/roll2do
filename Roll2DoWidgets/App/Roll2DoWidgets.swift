import SwiftUI
import WidgetKit

@main
struct Roll2DoWidgets: WidgetBundle {
    var body: some Widget {
        OneTaskWidget()
        FourTasksWidget()
        ReminderWidget()
        RollWidget()
    }
}
