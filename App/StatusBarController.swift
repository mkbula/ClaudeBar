import AppKit
import SwiftUI

@MainActor
final class StatusBarController {
    private let store: EventStore
    private let statusItem: NSStatusItem
    private let panel: StatusPanel
    private var globalMonitor: Any?
    private var resignObserver: NSObjectProtocol?

    var onPreferences: () -> Void = {}
    var onQuit: () -> Void = {}
    var onCheckForUpdates: (() -> Void)?

    init(store: EventStore) {
        self.store = store
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.panel = StatusPanel(contentView: NSView())

        let host = NSHostingView(rootView: PopoverContent(store: store, onLayoutChange: { [weak self] in
            self?.refreshPanelLayout()
        }))
        host.translatesAutoresizingMaskIntoConstraints = false
        host.wantsLayer = true
        host.layer?.cornerRadius = PopoverContent.cornerRadius
        host.layer?.masksToBounds = true
        panel.contentView = host

        configureStatusItem()
    }

    private func refreshPanelLayout() {
        guard panel.isVisible else { return }
        positionPanel()
    }

    // MARK: - Setup

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }

        let host = NSHostingView(rootView: StatusBarLabel(store: store))
        host.translatesAutoresizingMaskIntoConstraints = false
        button.addSubview(host)
        NSLayoutConstraint.activate([
            host.leadingAnchor.constraint(equalTo: button.leadingAnchor),
            host.trailingAnchor.constraint(equalTo: button.trailingAnchor),
            host.topAnchor.constraint(equalTo: button.topAnchor),
            host.bottomAnchor.constraint(equalTo: button.bottomAnchor)
        ])

        button.target = self
        button.action = #selector(handleClick)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        (button.cell as? NSButtonCell)?.highlightsBy = []
    }

    // MARK: - Click routing

    @objc private func handleClick() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            showMenu()
        } else {
            togglePanel()
        }
    }

    private func showMenu() {
        let menu = NSMenu()
        let prefs = menu.addItem(withTitle: "Preferences…", action: #selector(prefsAction), keyEquivalent: ",")
        prefs.target = self
        if onCheckForUpdates != nil {
            let update = menu.addItem(withTitle: "Check for Updates…", action: #selector(updateAction), keyEquivalent: "")
            update.target = self
        }
        menu.addItem(.separator())
        let quit = menu.addItem(withTitle: "Quit ClaudeBar", action: #selector(quitAction), keyEquivalent: "q")
        quit.target = self

        guard let button = statusItem.button, let buttonWindow = button.window else { return }
        let buttonRect = button.convert(button.bounds, to: nil)
        let buttonScreen = buttonWindow.convertToScreen(buttonRect)
        let location = NSPoint(x: buttonScreen.minX, y: buttonScreen.minY)
        menu.popUp(positioning: nil, at: location, in: nil)
    }

    @objc private func prefsAction() { onPreferences() }
    @objc private func quitAction() { onQuit() }
    @objc private func updateAction() { onCheckForUpdates?() }

    // MARK: - Panel show/hide

    func togglePanel() {
        if panel.isVisible { hidePanel() } else { showPanel() }
    }

    private func showPanel() {
        positionPanel()
        panel.alphaValue = 1
        panel.makeKeyAndOrderFront(nil)
        installEventMonitors()
    }

    private func hidePanel() {
        removeEventMonitors()
        panel.orderOut(nil)
    }

    private func positionPanel() {
        guard let host = panel.contentView else { return }
        let size = host.fittingSize
        panel.setContentSize(size)

        guard let button = statusItem.button, let buttonWindow = button.window else { return }
        let buttonRectInWindow = button.convert(button.bounds, to: nil)
        let buttonScreenRect = buttonWindow.convertToScreen(buttonRectInWindow)

        let gap: CGFloat = 6
        let originX = buttonScreenRect.midX - size.width / 2
        let originY = buttonScreenRect.minY - size.height - gap
        panel.setFrameOrigin(NSPoint(x: originX, y: originY))
    }

    // MARK: - Outside-click / focus dismissal

    private func installEventMonitors() {
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.hidePanel() }
        }
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification,
            object: panel, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.hidePanel() }
        }
    }

    private func removeEventMonitors() {
        if let monitor = globalMonitor {
            NSEvent.removeMonitor(monitor)
            globalMonitor = nil
        }
        if let observer = resignObserver {
            NotificationCenter.default.removeObserver(observer)
            resignObserver = nil
        }
    }
}
