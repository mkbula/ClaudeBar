import SwiftUI

struct OnboardingView: View {
    let onClose: () -> Void

    @State private var enabled: Set<String> = Set(Installer.managedEvents)
    @State private var status: String = ""
    @State private var isError: Bool = false
    @State private var heroIn = false
    @State private var rowsIn = false

    private let labels: [(String, String)] = [
        ("SessionStart", "Session start"),
        ("UserPromptSubmit", "Thinking (prompt submitted)"),
        ("PreToolUse", "Tool actions (read, edit, run, search)"),
        ("Notification", "Waiting for input"),
        ("Stop", "Done"),
        ("SubagentStop", "Subagent done"),
        ("SessionEnd", "Idle / hide")
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            OnboardingHero(isVisible: heroIn)
            OnboardingEventList(enabled: $enabled, labels: labels, isVisible: rowsIn)

            Divider()

            OnboardingPreferences(onError: { message in
                withAnimation(.smooth(duration: 0.2)) {
                    isError = true
                    status = message
                }
            })

            if !status.isEmpty {
                Text(status)
                    .font(.caption)
                    .foregroundStyle(isError ? .red : .green)
                    .transition(.opacity)
            }

            Spacer(minLength: 0)

            HStack(spacing: 10) {
                Button("Uninstall", action: uninstall)
                    .buttonStyle(.glass)
                    .help("Remove all ClaudeBar hooks from settings.json")

                Spacer()

                Button("Close", action: onClose)
                    .buttonStyle(.glass)

                Button("Apply", action: apply)
                    .buttonStyle(.glassProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(enabled.isEmpty)
            }
            .controlSize(.large)
        }
        .padding(28)
        .frame(width: 520, height: 460)
        .background(AmbientBackdrop())
        .background(WindowGlassConfigurator())
        .onAppear {
            withAnimation(.smooth(duration: 0.5)) { heroIn = true }
            withAnimation(.smooth(duration: 0.5).delay(0.15)) { rowsIn = true }
        }
    }

    // MARK: - Actions

    private func apply() {
        do {
            _ = try Installer.applyHooks(events: enabled)
            withAnimation(.smooth(duration: 0.2)) {
                isError = false
                status = "Applied. ClaudeBar will start receiving events on your next Claude Code action."
            }
        } catch {
            withAnimation(.smooth(duration: 0.2)) {
                isError = true
                status = "Failed: \(error.localizedDescription)"
            }
        }
    }

    private func uninstall() {
        do {
            try Installer.uninstallHooks()
            withAnimation(.smooth(duration: 0.2)) {
                isError = false
                status = "Removed all ClaudeBar hooks from settings.json."
            }
        } catch {
            withAnimation(.smooth(duration: 0.2)) {
                isError = true
                status = "Failed: \(error.localizedDescription)"
            }
        }
    }
}
