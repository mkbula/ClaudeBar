import Foundation

enum Installer {
    static let managedEvents: [String] = [
        "SessionStart",
        "UserPromptSubmit",
        "PreToolUse",
        "Notification",
        "Stop",
        "SubagentStop",
        "SessionEnd"
    ]

    static var hookScriptURL: URL { Paths.claudeBarDir.appending(path: "hook.sh") }

    static var settingsURL: URL { Paths.claudeDir.appending(path: "settings.json") }

    private static var originalBackupURL: URL {
        Paths.claudeDir.appending(path: "settings.json.claudebar-original")
    }

    private static var prevBackupURL: URL {
        Paths.claudeDir.appending(path: "settings.json.claudebar-prev")
    }

    private static let hookScriptBody = #"""
#!/bin/bash
# Managed by ClaudeBar. Forwards Claude Code hook events to the local app.
PORT_FILE="$HOME/.claude/claudebar/port"
[ -f "$PORT_FILE" ] || exit 0
PORT=$(cat "$PORT_FILE" | tr -d '[:space:]')
[ -n "$PORT" ] || exit 0

INPUT=$(cat)
curl -fsS --max-time 1 \
  -X POST "http://127.0.0.1:$PORT/event" \
  -H "Content-Type: application/json" \
  --data-binary "$INPUT" >/dev/null 2>&1 || true
exit 0
"""#

    static func ensureHookScript() {
        let url = hookScriptURL
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? hookScriptBody.write(to: url, atomically: true, encoding: .utf8)
        try? FileManager.default.setAttributes(
            [.posixPermissions: 0o755],
            ofItemAtPath: url.path
        )
    }

    static func hasInstalledHooks() -> Bool {
        guard let data = try? Data(contentsOf: settingsURL),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let hooks = root["hooks"] as? [String: Any] else { return false }
        let scriptPath = hookScriptURL.path
        for value in hooks.values {
            guard let groups = value as? [[String: Any]] else { continue }
            for group in groups {
                guard let inner = group["hooks"] as? [[String: Any]] else { continue }
                if inner.contains(where: { ($0["command"] as? String) == scriptPath }) {
                    return true
                }
            }
        }
        return false
    }

    /// Reads, strips our prior entries, inserts entries for the given events, writes atomically.
    /// Returns the resulting JSON string for diff preview when `dryRun` is true.
    @discardableResult
    static func applyHooks(events: Set<String>, dryRun: Bool = false) throws -> String {
        let scriptPath = hookScriptURL.path

        var root: [String: Any] = [:]
        if let data = try? Data(contentsOf: settingsURL),
           let parsed = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            root = parsed
        }

        if !dryRun {
            backup(currentBytes: try? Data(contentsOf: settingsURL))
        }

        var hooks = (root["hooks"] as? [String: Any]) ?? [:]

        // Strip prior entries pointing to our script across all events.
        for key in hooks.keys {
            if var groups = hooks[key] as? [[String: Any]] {
                groups = groups.compactMap { stripGroup($0, scriptPath: scriptPath) }
                if groups.isEmpty {
                    hooks.removeValue(forKey: key)
                } else {
                    hooks[key] = groups
                }
            }
        }

        for event in events.sorted() {
            var groups = (hooks[event] as? [[String: Any]]) ?? []
            groups.append([
                "hooks": [[
                    "type": "command",
                    "command": scriptPath
                ] as [String: Any]]
            ])
            hooks[event] = groups
        }

        if hooks.isEmpty {
            root.removeValue(forKey: "hooks")
        } else {
            root["hooks"] = hooks
        }

        let outData = try JSONSerialization.data(
            withJSONObject: root,
            options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        )
        let outString = String(data: outData, encoding: .utf8) ?? "{}"

        if !dryRun {
            try FileManager.default.createDirectory(
                at: settingsURL.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try outData.write(to: settingsURL, options: .atomic)
        }
        return outString
    }

    static func uninstallHooks() throws {
        try applyHooks(events: [])
    }

    private static func stripGroup(_ group: [String: Any], scriptPath: String) -> [String: Any]? {
        var g = group
        if var inner = g["hooks"] as? [[String: Any]] {
            inner.removeAll { entry in
                (entry["command"] as? String) == scriptPath
            }
            if inner.isEmpty { return nil }
            g["hooks"] = inner
        }
        return g
    }

    private static func backup(currentBytes: Data?) {
        guard let bytes = currentBytes else { return }
        let fm = FileManager.default
        if !fm.fileExists(atPath: originalBackupURL.path) {
            try? bytes.write(to: originalBackupURL, options: .atomic)
        }
        try? bytes.write(to: prevBackupURL, options: .atomic)
    }
}
