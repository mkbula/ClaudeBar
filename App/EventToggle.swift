import SwiftUI

struct EventToggle: View {
    let event: String
    let label: String
    let isOn: Bool
    let onChange: @Sendable (Bool) -> Void

    var body: some View {
        Toggle(isOn: Binding(get: { isOn }, set: onChange)) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.callout)
                Text(event)
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
            }
        }
        .toggleStyle(.checkbox)
    }
}
