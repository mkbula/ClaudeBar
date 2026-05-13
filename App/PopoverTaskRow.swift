import SwiftUI

struct PopoverTaskRow: View {
    let task: EventStore.TodoItem

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: iconName)
                .font(.callout)
                .foregroundStyle(iconStyle)
            Text(task.content)
                .font(.callout)
                .strikethrough(task.status == .completed)
                .foregroundStyle(task.status == .completed ? .secondary : .primary)
                .lineLimit(2)
                .truncationMode(.tail)
            Spacer(minLength: 0)
        }
    }

    private var iconName: String {
        switch task.status {
        case .pending: "circle"
        case .inProgress: "circle.dotted"
        case .completed: "checkmark.circle.fill"
        }
    }

    private var iconStyle: Color {
        switch task.status {
        case .pending: .secondary
        case .inProgress, .completed: .accentColor
        }
    }
}
