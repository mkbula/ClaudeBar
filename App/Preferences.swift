import Foundation

enum Preferences {
    static let launchMinimizedKey = "launchMinimized"

    static var launchMinimized: Bool {
        UserDefaults.standard.object(forKey: launchMinimizedKey) as? Bool ?? true
    }
}
