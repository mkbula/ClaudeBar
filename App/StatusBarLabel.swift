import AppKit
import SwiftUI

struct StatusBarLabel: View {
    @Bindable var store: EventStore
    private let icon = NSImage(named: "MenuBarIcon").map {
        $0.isTemplate = true
        return $0
    }

    var body: some View {
        HStack(spacing: 7) {
            if let icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 18, height: 18)
            }

            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .leading) {
                    Text(store.actionText)
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .id(store.actionText)
                        .transition(.asymmetric(
                            insertion: .move(edge: .top).combined(with: .opacity),
                            removal: .move(edge: .bottom).combined(with: .opacity)
                        ))
                }
                .clipped()
                .animation(.smooth(duration: 0.30), value: store.actionText)

                if let detail = store.detailText {
                    Text(detail)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                        .transition(.opacity)
                }
            }
            .animation(.smooth(duration: 0.30), value: store.detailText)
        }
        .padding(.horizontal, 6)
        .frame(maxHeight: .infinity)
        .fixedSize(horizontal: true, vertical: false)
    }
}
