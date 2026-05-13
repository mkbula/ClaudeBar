import SwiftUI

struct PopoverTaskList: View {
    let tasks: [EventStore.TodoItem]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(tasks) { task in
                    PopoverTaskRow(task: task)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxHeight: 200)
    }
}
