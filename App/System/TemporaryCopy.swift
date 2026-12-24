import AppKit

/// A copy of the app that runs from somewhere it won't stay: a disk image, or the temporary place
/// macOS uses for an app that was downloaded and not moved with Finder since. What is turned on for
/// it goes with it.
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
        alert.informativeText = String(localized: "macOS is running it from a temporary place, so what you turn on now would stop working once you quit. In Finder, move PrettyFolder to the Applications folder, open it from there, and try again. If it's there already, move it out and back in.")
        alert.layout()
        AppActivation.bringToFront(alert.window)
        alert.runModal()
        return true
    }
}
