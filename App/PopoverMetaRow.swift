import SwiftUI

struct PopoverMetaRow: View {
    let label: String
    let value: String

    var body: some View {
        GridRow {
            Text(label)
                .foregroundStyle(.secondary)
            Text(value)
                .monospaced()
        }
        .font(.callout)
    }
}
