import SwiftUI

struct PopoverHeader: View {
    let actionText: String
    let detailText: String?

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                ZStack(alignment: .leading) {
                    Text(actionText)
                        .font(.headline)
                        .lineLimit(1)
                        .id(actionText)
                        .transition(.asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .move(edge: .bottom).combined(with: .opacity)
                        ))
                }
                .clipped()
                .animation(.smooth(duration: 0.30), value: actionText)
                if let detailText {
                    Text(detailText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .transition(.opacity)
                }
            }
            Spacer(minLength: 0)
        }
    }
}
