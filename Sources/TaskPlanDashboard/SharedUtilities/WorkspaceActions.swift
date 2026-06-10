import AppKit

enum WorkspaceActions {
    static func openInFinder(path: String) {
        NSWorkspace.shared.open(URL(fileURLWithPath: path, isDirectory: true))
    }

    static func openInTerminal(path: String) {
        let url = URL(fileURLWithPath: path, isDirectory: true)
        let terminalURL = URL(fileURLWithPath: "/System/Applications/Utilities/Terminal.app")
        let config = NSWorkspace.OpenConfiguration()
        NSWorkspace.shared.open([url], withApplicationAt: terminalURL, configuration: config)
    }
}
