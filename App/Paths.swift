import Foundation

nonisolated enum Paths {
    /// The user's real home directory, bypassing the sandbox container redirect.
    /// `FileManager.homeDirectoryForCurrentUser` and `$HOME` both resolve to the
    /// container under App Sandbox; `NSHomeDirectoryForUser` reads from passwd.
    static let realHome: URL = {
        let path = NSHomeDirectoryForUser(NSUserName()) ?? NSHomeDirectory()
        return URL(fileURLWithPath: path, isDirectory: true)
    }()

    static var claudeDir: URL { realHome.appending(path: ".claude") }
    static var claudeBarDir: URL { claudeDir.appending(path: "claudebar") }
}
