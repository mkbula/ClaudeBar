import SwiftUI

struct OnboardingEventList: View {
    @Binding var enabled: Set<String>
    let labels: [(String, String)]
    let isVisible: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(labels, id: \.0) { event, label in
                    EventToggle(
                        event: event,
                        label: label,
                        isOn: enabled.contains(event),
                        onChange: { on in
                            MainActor.assumeIsolated {
                                if on { enabled.insert(event) } else { enabled.remove(event) }
                            }
                        }
                    )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 2)
        }
        .frame(maxWidth: .infinity, maxHeight: 240)
        .opacity(isVisible ? 1 : 0)
        .offset(y: isVisible ? 0 : 6)
    }
}
