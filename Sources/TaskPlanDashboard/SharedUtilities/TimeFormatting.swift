import Foundation
import TaskPlanCore

extension BoardTask {
    var formattedPlannedTime: String? {
        guard let plannedAt else { return nil }
        if Calendar.current.isDateInToday(plannedAt) {
            return plannedAt.formatted(date: .omitted, time: .shortened)
        }
        return plannedAt.formatted(date: .abbreviated, time: .shortened)
    }

    var formattedPlannedTimeLocalized: String? {
        guard let plannedAt else { return nil }
        if Calendar.current.isDateInToday(plannedAt) {
            return "今天 " + plannedAt.formatted(date: .omitted, time: .shortened)
        }
        if Calendar.current.isDateInTomorrow(plannedAt) {
            return "明天 " + plannedAt.formatted(date: .omitted, time: .shortened)
        }
        return plannedAt.formatted(.dateTime.month().day().hour().minute())
    }
}
