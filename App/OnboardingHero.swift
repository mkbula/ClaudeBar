import SwiftUI

struct OnboardingHero: View {
    let isVisible: Bool

    var body: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                Text("ClaudeBar")
                    .font(.title.weight(.semibold))
                    .tracking(-0.4)
                Text("Choose which events surface in the menu bar.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .opacity(isVisible ? 1 : 0)
        .offset(y: isVisible ? 0 : 8)
    }
}
