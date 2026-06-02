import SwiftUI
import TaskPlanCore

struct TaskCardView: View {
    let task: BoardTask
    let projectName: String?

    private var timeText: String? {
        guard let plannedAt = task.plannedAt else { return nil }
        if Calendar.current.isDateInToday(plannedAt) {
            return plannedAt.formatted(date: .omitted, time: .shortened)
        }
        return plannedAt.formatted(date: .abbreviated, time: .shortened)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                Text(task.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)

                Spacer(minLength: 8)

                Text(task.kind.displayName)
                    .font(.system(size: 11, weight: .medium))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .foregroundStyle(task.kind == .visit ? Color.blue : Color.secondary)
                    .background(task.kind == .visit ? Color.blue.opacity(0.10) : Color.gray.opacity(0.10))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
            }

            VStack(alignment: .leading, spacing: 4) {
                if let timeText {
                    Label(timeText, systemImage: "clock")
                }

                if task.kind == .visit {
                    if !task.visitPerson.isEmpty {
                        Label(task.visitPerson, systemImage: "person")
                    }

                    if !task.visitLocation.isEmpty {
                        Label(task.visitLocation, systemImage: "mappin.and.ellipse")
                    }
                }

                if let projectName {
                    Label(projectName, systemImage: "folder")
                }
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            .labelStyle(.titleAndIcon)

            if !task.note.isEmpty {
                Text(task.note)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.blue.opacity(0.10))
        )
        .shadow(color: Color.black.opacity(0.04), radius: 5, x: 0, y: 2)
    }
}
