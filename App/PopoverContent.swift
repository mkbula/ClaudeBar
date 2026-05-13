import SwiftUI

struct PopoverContent: View {
    static let cornerRadius: CGFloat = 14

    @Bindable var store: EventStore
    var onLayoutChange: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            PopoverHeader(actionText: store.actionText, detailText: store.detailText)
            Divider()
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 6) {
                PopoverMetaRow(label: "Session", value: store.sessionId.map { String($0.prefix(8)) } ?? "—")
                PopoverMetaRow(label: "Model", value: store.modelDisplay ?? "—")
                PopoverMetaRow(label: "Context", value: store.contextTokens.map { "~\(Self.formatTokens($0))" } ?? "—")
            }
            if !store.tasks.isEmpty {
                Divider()
                PopoverTaskList(tasks: store.tasks)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(width: 280, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .glassEffect(.regular, in: .rect(cornerRadius: Self.cornerRadius))
        .onChange(of: store.tasks) { _, _ in onLayoutChange() }
    }

    private static func formatTokens(_ count: Int) -> String {
        if count >= 1_000_000 { return String(format: "%.1fM", Double(count) / 1_000_000) }
        if count >= 1_000 { return "\(count / 1000)K" }
        return "\(count)"
    }
}
