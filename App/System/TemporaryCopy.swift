import AppKit

/// A copy of the app that runs from somewhere it won't stay: the temporary place macOS uses for an
/// app opened straight from Downloads, or a disk image. What is turned on for it goes with it.
enum TemporaryCopy {
    static let isRunning: Bool = {
        let bundle = Bundle.main.bundleURL
        // App Translocation mounts the app read-only under an "AppTranslocation" folder.
        return bundle.path.contains("/AppTranslocation/")
            || (try? bundle.resourceValues(forKeys: [.volumeIsReadOnlyKey]))?.volumeIsReadOnly == true
    }()

    /// For such a copy, says to move the app to Applications before anything is turned on, and
    /// returns `true`.
    static func askToMove() -> Bool {
        guard isRunning else { return false }
        let alert = NSAlert()
        alert.messageText = String(localized: "Move PrettyFolder to Applications first")
        alert.informativeText = String(localized: "macOS is running it from a temporary place, so what you turn on now would stop working once you quit. Move PrettyFolder to the Applications folder, open it from there, and try again.")
        alert.layout()
        AppActivation.bringToFront(alert.window)
        alert.runModal()
        return true
    }
}
