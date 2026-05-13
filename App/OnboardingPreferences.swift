import SwiftUI

struct OnboardingPreferences: View {
    let onError: (String) -> Void

    @AppStorage(Preferences.launchMinimizedKey) private var launchMinimized: Bool = true
    @State private var launchAtLogin: Bool = LoginItem.isEnabled

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle(isOn: $launchAtLogin) {
                Text("Launch at login").font(.callout)
            }
            .toggleStyle(.checkbox)
            .onChange(of: launchAtLogin) { _, newValue in
                do {
                    try LoginItem.setEnabled(newValue)
                } catch {
                    launchAtLogin = !newValue
                    onError("Failed to update login item: \(error.localizedDescription)")
                }
            }

            Toggle(isOn: $launchMinimized) {
                Text("Launch minimized").font(.callout)
            }
            .toggleStyle(.checkbox)
        }
    }
}
