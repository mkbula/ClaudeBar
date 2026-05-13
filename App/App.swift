import AppKit
import SwiftUI

@main
struct ClaudeBarApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = EventStore()
    private let updater = UpdaterModel()
    private var statusBar: StatusBarController?
    private var server: HookServer?
    private var onboardingWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Installer.ensureHookScript()
        startServer()

        let controller = StatusBarController(store: store)
        controller.onPreferences = { [weak self] in self?.showOnboarding() }
        controller.onQuit = { NSApp.terminate(nil) }
        controller.onCheckForUpdates = { [weak self] in
            self?.updater.checkForUpdates()
        }
        statusBar = controller

        if !Installer.hasInstalledHooks() || !Preferences.launchMinimized {
            showOnboarding()
        }

        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification,
            object: nil, queue: .main
        ) { _ in
            HookServer.clearPortFile()
        }
    }

    private func startServer() {
        do {
            server = try HookServer(store: store)
            try server?.start()
        } catch {
            NSLog("ClaudeBar: failed to start server: \(error)")
        }
    }

    private func showOnboarding() {
        if let window = onboardingWindow {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 460),
            styleMask: [.titled, .closable, .fullSizeContentView],
            backing: .buffered, defer: false
        )
        window.title = "ClaudeBar"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.center()
        window.isReleasedWhenClosed = false

        let view = OnboardingView(onClose: { [weak self] in
            self?.onboardingWindow?.close()
            self?.onboardingWindow = nil
        })
        window.contentView = NSHostingView(rootView: view)
        onboardingWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
