import SwiftUI
import TaskPlanCore

extension TaskPriority {
    var accentColor: Color {
        switch self {
        case .high: .red
        case .medium: .orange
        case .low: .blue
        }
    }
}
